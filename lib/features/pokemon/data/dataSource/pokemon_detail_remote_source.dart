import 'dart:convert';

import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/Pokemon.dart';
import 'package:http/http.dart' as http;

class PokemonDetailRemoteSource {
  PokemonDetailRemoteSource({http.Client? client}) {
    if (client == null) {
      _client = http.Client();
    } else {
      _client = client;
    }
  }

  late final http.Client _client;
  static const _baseUrl = 'https://pokeapi.co/api/v2';

  Future<PokemonDetailData> fetch(Pokemon pokemon) async {
    final id = pokemon.id;
    final pokemonJson = await _get('pokemon/$id');
    final speciesReference = _map(pokemonJson['species']);
    final speciesUrl = _string(speciesReference['url']);
    Map<String, dynamic> speciesJson;
    if (speciesUrl.isEmpty) {
      speciesJson = await _get('pokemon-species/$id');
    } else {
      speciesJson = await _getUrl(speciesUrl);
    }

    final typeNames = <String>[];
    for (final item in _list(pokemonJson['types'])) {
      if (item is! Map) {
        continue;
      }
      final type = _map(item['type']);
      final name = _string(type['name']);
      if (name.isNotEmpty) {
        typeNames.add(name);
      }
    }

    final stats = <String, int>{};
    for (final item in _list(pokemonJson['stats'])) {
      if (item is! Map) {
        continue;
      }
      final stat = _map(item['stat']);
      final name = _string(stat['name']);
      if (name.isNotEmpty) {
        stats[name] = _int(item['base_stat']);
      }
    }

    final relations = await Future.wait(
      typeNames.map((type) async {
        final typeJson = await _get('type/$type');
        return _typeMultipliers(typeJson['damage_relations'] as Map?);
      }),
    );

    final multipliers = <String, double>{};
    for (final relation in relations) {
      for (final entry in relation.entries) {
        var currentValue = multipliers[entry.key];
        if (currentValue == null) {
          currentValue = 1;
        }
        multipliers[entry.key] = currentValue * entry.value;
      }
    }

    final rawMoves = <DetailMove>[];
    for (final move in _list(pokemonJson['moves'])) {
      if (move is! Map) {
        continue;
      }
      final moveInfo = _map(move['move']);
      final name = _string(moveInfo['name']);
      final moveUrl = _string(moveInfo['url']);
      final versionDetails = _list(move['version_group_details']);

      for (final detail in versionDetails) {
        if (detail is! Map) {
          continue;
        }
        final learnMethod = _map(detail['move_learn_method']);
        final versionGroup = _map(detail['version_group']);
        final versionName = _string(versionGroup['name']);
        rawMoves.add(
          DetailMove(
            name: name,
            url: moveUrl,
            method: _string(learnMethod['name']),
            level: _int(detail['level_learned_at']),
            versionGroup: versionName,
            generation: _generationFromVersion(versionName),
          ),
        );
      }
    }

    final moveDetails = await _loadMoveDetails(rawMoves);
    final moves = <DetailMove>[];
    final seenMoves = <String>{};
    for (final move in moveDetails) {
      final key = '${move.name}|${move.method}|${move.generation}';
      if (seenMoves.add(key)) {
        moves.add(move);
      }
    }

    return PokemonDetailData(
      pokemon: pokemon,
      stats: stats,
      abilities: _readAbilities(pokemonJson['abilities']),
      types: typeNames,
      height: _int(pokemonJson['height']),
      weight: _int(pokemonJson['weight']),
      eggGroups: _readEggGroups(speciesJson['egg_groups']),
      evolutions: await _fetchEvolutions(_map(speciesJson['evolution_chain'])),
      alternativeForms: _alternativeForms(speciesJson, id),
      multipliers: multipliers,
      moves: moves,
      generations: _generations(moves),
    );
  }

  List<DetailAbility> _readAbilities(dynamic value) {
    final result = <DetailAbility>[];
    for (final item in _list(value)) {
      if (item is! Map) {
        continue;
      }
      final ability = _map(item['ability']);
      result.add(
        DetailAbility(
          name: _string(ability['name']),
          hidden: item['is_hidden'] == true,
        ),
      );
    }
    return result;
  }

  List<String> _readEggGroups(dynamic value) {
    final result = <String>[];
    for (final item in _list(value)) {
      if (item is! Map) {
        continue;
      }
      final name = _string(item['name']);
      if (name.isNotEmpty) {
        result.add(name);
      }
    }
    return result;
  }

  List<int> _generations(List<DetailMove> moves) {
    final values = <int>{};
    for (final move in moves) {
      values.add(move.generation);
    }
    final result = values.toList();
    result.sort();
    return result;
  }

  static List<DetailEvolution> _alternativeForms(
    Map<String, dynamic> species,
    String currentId,
  ) {
    final varieties = species['varieties'];
    if (varieties is! List) {
      return const [];
    }

    final forms = <DetailEvolution>[];
    final seenIds = <String>{currentId};
    for (final variety in varieties.whereType<Map>()) {
      if (variety['is_default'] == true) {
        continue;
      }
      final pokemon = _map(variety['pokemon']);
      final url = _string(pokemon['url']);
      final match = RegExp(r'/(\d+)/?$').firstMatch(url);
      if (match == null) {
        continue;
      }
      final formId = match.group(1);
      if (formId == null) {
        continue;
      }
      if (!seenIds.add(formId)) {
        continue;
      }

      final name = _string(pokemon['name']);
      forms.add(
        DetailEvolution(id: formId, name: name, condition: _formLabel(name)),
      );
    }
    return forms;
  }

  static String _formLabel(String name) {
    final normalized = name.toLowerCase();
    for (final region in ['alola', 'galar', 'hisui', 'paldea']) {
      if (normalized.endsWith('-$region')) {
        return 'Forma ${region[0].toUpperCase()}${region.substring(1)}';
      }
    }
    if (normalized.contains('-mega')) {
      return 'Megaforma';
    }
    if (normalized.contains('-gigantamax')) {
      return 'Gigamax';
    }
    return 'Forma alternativa';
  }

  Future<List<DetailMove>> _loadMoveDetails(List<DetailMove> moves) async {
    final uniqueUrls = moves
        .map((move) => move.url)
        .where((url) => url.isNotEmpty)
        .toSet();
    final urls = uniqueUrls.toList();
    final details = <String, Map<String, dynamic>>{};
    const batchSize = 10;
    for (var start = 0; start < urls.length; start += batchSize) {
      var end = start + batchSize;
      if (end > urls.length) {
        end = urls.length;
      }

      final batch = urls.sublist(start, end);
      await Future.wait(
        batch.map((url) async {
          details[url] = await _getUrl(url);
        }),
      );
    }

    final result = <DetailMove>[];
    for (final move in moves) {
      final detail = details[move.url];
      var type = 'normal';
      var category = 'status';
      if (detail != null) {
        final typeData = _map(detail['type']);
        final categoryData = _map(detail['damage_class']);
        final loadedType = _string(typeData['name']);
        final loadedCategory = _string(categoryData['name']);
        if (loadedType.isNotEmpty) {
          type = loadedType;
        }
        if (loadedCategory.isNotEmpty) {
          category = loadedCategory;
        }
      }
      result.add(
        DetailMove(
          name: move.name,
          url: move.url,
          method: move.method,
          level: move.level,
          versionGroup: move.versionGroup,
          generation: move.generation,
          type: type,
          category: category,
        ),
      );
    }
    return result;
  }

  Future<List<DetailEvolution>> _fetchEvolutions(Map? chainReference) async {
    var url = '';
    if (chainReference != null) {
      url = _string(chainReference['url']);
    }
    if (url.isEmpty) {
      return const [];
    }
    final chain = await _getUrl(url);
    final result = <DetailEvolution>[];

    void addNode(Map node) {
      final species = _map(node['species']);
      final speciesUrl = _string(species['url']);
      final match = RegExp(r'/(\d+)/?$').firstMatch(speciesUrl);
      if (match != null) {
        final id = match.group(1);
        if (id != null) {
          final details = _list(node['evolution_details']);
          result.add(
            DetailEvolution(
              id: id,
              name: _string(species['name']),
              condition: _evolutionCondition(details),
            ),
          );
        }
      }

      for (final next in _list(node['evolves_to'])) {
        if (next is Map) {
          addNode(next);
        }
      }
    }

    final root = chain['chain'];
    if (root is Map) {
      addNode(root);
    }
    return result;
  }

  static String _evolutionCondition(List? details) {
    Map? detail;
    if (details != null) {
      for (final item in details) {
        if (item is Map) {
          detail = item;
          break;
        }
      }
    }
    if (detail == null) {
      return 'Evolución';
    }
    final level = detail['min_level'];
    if (level != null) {
      return 'Nivel $level';
    }
    final item = detail['item'] as Map?;
    if (item != null) {
      return 'Usa ${item['name']}';
    }
    final trigger = detail['trigger'] as Map?;
    if (trigger == null) {
      return 'Evolución';
    }
    return 'Por ${trigger['name']}';
  }

  Future<Map<String, dynamic>> _get(String path) => _getUrl('$_baseUrl/$path');

  Future<Map<String, dynamic>> _getUrl(String url) async {
    final response = await _client
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('No se pudo cargar el detalle del Pokémon.');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) throw const FormatException('Respuesta inválida.');
    return Map<String, dynamic>.from(decoded);
  }

  static Map<String, double> _typeMultipliers(Map? relations) {
    final result = <String, double>{};
    if (relations == null) {
      return result;
    }
    for (final item in _list(relations['double_damage_from'])) {
      if (item is Map) {
        result['${item['name']}'] = 2;
      }
    }
    for (final item in _list(relations['half_damage_from'])) {
      if (item is Map) {
        result['${item['name']}'] = 0.5;
      }
    }
    for (final item in _list(relations['no_damage_from'])) {
      if (item is Map) {
        result['${item['name']}'] = 0;
      }
    }
    return result;
  }

  static int _int(dynamic value) {
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      final parsedValue = int.tryParse(value);
      if (parsedValue != null) {
        return parsedValue;
      }
    }
    return 0;
  }

  static List<dynamic> _list(dynamic value) {
    if (value is List) {
      return value;
    }
    return const [];
  }

  static Map<String, dynamic> _map(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return <String, dynamic>{};
  }

  static String _string(dynamic value) {
    if (value == null) {
      return '';
    }
    return value.toString();
  }

  static int _generationFromVersion(String version) {
    final match = RegExp(
      r'^(red-blue|yellow|gold-silver|crystal|ruby-sapphire|emerald|firered-leafgreen|diamond-pearl|platinum|heartgold-soulsilver|black-white|colosseum|xd|black-2-white-2|x-y|omega-ruby-alpha-sapphire|sun-moon|ultra-sun-ultra-moon|lets-go-pikachu-lets-go-eevee|sword-shield|the-isle-of-armor|the-crown-tundra|scarlet-violet)',
    ).firstMatch(version);
    if (match == null) {
      return 9;
    }
    const starts = <String>[
      'red-blue',
      'yellow',
      'gold-silver',
      'crystal',
      'ruby-sapphire',
      'emerald',
      'firered-leafgreen',
      'diamond-pearl',
      'platinum',
      'heartgold-soulsilver',
      'black-white',
      'colosseum',
      'xd',
      'black-2-white-2',
      'x-y',
      'omega-ruby-alpha-sapphire',
      'sun-moon',
      'ultra-sun-ultra-moon',
      'lets-go-pikachu-lets-go-eevee',
      'sword-shield',
      'the-isle-of-armor',
      'the-crown-tundra',
      'scarlet-violet',
    ];
    final matchedVersion = match.group(1);
    if (matchedVersion == null) {
      return 9;
    }

    final index = starts.indexOf(matchedVersion);
    if (index <= 1) return 1;
    if (index <= 3) return 2;
    if (index <= 6) return 3;
    if (index <= 9) return 4;
    if (index <= 13) return 5;
    if (index <= 14) return 6;
    if (index <= 16) return 7;
    if (index <= 19) return 8;
    return 9;
  }
}

class PokemonDetailData {
  const PokemonDetailData({
    required this.pokemon,
    required this.stats,
    required this.abilities,
    required this.types,
    required this.height,
    required this.weight,
    required this.eggGroups,
    required this.evolutions,
    required this.alternativeForms,
    required this.multipliers,
    required this.moves,
    required this.generations,
  });

  final Pokemon pokemon;
  final Map<String, int> stats;
  final List<DetailAbility> abilities;
  final List<String> types;
  final int height;
  final int weight;
  final List<String> eggGroups;
  final List<DetailEvolution> evolutions;
  final List<DetailEvolution> alternativeForms;
  final Map<String, double> multipliers;
  final List<DetailMove> moves;
  final List<int> generations;

  Map<String, dynamic> toJson() {
    final abilitiesJson = <Map<String, dynamic>>[];
    for (final ability in abilities) {
      abilitiesJson.add({'name': ability.name, 'hidden': ability.hidden});
    }

    final evolutionsJson = _evolutionsToJson(evolutions);
    final formsJson = _evolutionsToJson(alternativeForms);
    final movesJson = <Map<String, dynamic>>[];
    for (final move in moves) {
      movesJson.add({
        'name': move.name,
        'url': move.url,
        'method': move.method,
        'level': move.level,
        'versionGroup': move.versionGroup,
        'generation': move.generation,
        'type': move.type,
        'category': move.category,
      });
    }

    return {
      'stats': stats,
      'abilities': abilitiesJson,
      'types': types,
      'height': height,
      'weight': weight,
      'eggGroups': eggGroups,
      'evolutions': evolutionsJson,
      'alternativeForms': formsJson,
      'multipliers': multipliers,
      'moves': movesJson,
      'generations': generations,
    };
  }

  factory PokemonDetailData.fromJson(
    Pokemon pokemon,
    Map<String, dynamic> json,
  ) {
    final stats = <String, int>{};
    final rawStats = json['stats'];
    if (rawStats is Map) {
      for (final entry in rawStats.entries) {
        stats[entry.key.toString()] = _readInt(entry.value);
      }
    }

    final abilities = <DetailAbility>[];
    for (final item in _readList(json['abilities'])) {
      if (item is Map) {
        abilities.add(
          DetailAbility(
            name: _readString(item['name']),
            hidden: item['hidden'] == true,
          ),
        );
      }
    }

    final multipliers = <String, double>{};
    final rawMultipliers = json['multipliers'];
    if (rawMultipliers is Map) {
      for (final entry in rawMultipliers.entries) {
        multipliers[entry.key.toString()] = _readDouble(entry.value);
      }
    }

    final moves = <DetailMove>[];
    for (final item in _readList(json['moves'])) {
      if (item is Map) {
        moves.add(
          DetailMove(
            name: _readString(item['name']),
            url: _readString(item['url']),
            method: _readString(item['method']),
            level: _readInt(item['level']),
            versionGroup: _readString(item['versionGroup']),
            generation: _readInt(item['generation']),
            type: _readString(item['type']),
            category: _readString(item['category']),
          ),
        );
      }
    }

    final types = <String>[];
    for (final item in _readList(json['types'])) {
      types.add(_readString(item));
    }

    final eggGroups = <String>[];
    for (final item in _readList(json['eggGroups'])) {
      eggGroups.add(_readString(item));
    }

    final generations = <int>[];
    for (final item in _readList(json['generations'])) {
      generations.add(_readInt(item));
    }

    return PokemonDetailData(
      pokemon: pokemon,
      stats: stats,
      abilities: abilities,
      types: types,
      height: _readInt(json['height']),
      weight: _readInt(json['weight']),
      eggGroups: eggGroups,
      evolutions: _readEvolutions(json['evolutions']),
      alternativeForms: _readEvolutions(json['alternativeForms']),
      multipliers: multipliers,
      moves: moves,
      generations: generations,
    );
  }

  static List<Map<String, dynamic>> _evolutionsToJson(
    List<DetailEvolution> values,
  ) {
    final result = <Map<String, dynamic>>[];
    for (final value in values) {
      result.add({
        'id': value.id,
        'name': value.name,
        'condition': value.condition,
      });
    }
    return result;
  }

  static List<DetailEvolution> _readEvolutions(dynamic value) {
    final result = <DetailEvolution>[];
    for (final item in _readList(value)) {
      if (item is Map) {
        result.add(
          DetailEvolution(
            id: _readString(item['id']),
            name: _readString(item['name']),
            condition: _readString(item['condition']),
          ),
        );
      }
    }
    return result;
  }

  static List<dynamic> _readList(dynamic value) {
    if (value is List) {
      return value;
    }
    return [];
  }

  static String _readString(dynamic value) {
    if (value == null) {
      return '';
    }
    return value.toString();
  }

  static int _readInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      final parsedValue = int.tryParse(value);
      if (parsedValue != null) {
        return parsedValue;
      }
    }
    return 0;
  }

  static double _readDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      final parsedValue = double.tryParse(value);
      if (parsedValue != null) {
        return parsedValue;
      }
    }
    return 0;
  }
}

class DetailAbility {
  const DetailAbility({required this.name, required this.hidden});
  final String name;
  final bool hidden;
}

class DetailEvolution {
  const DetailEvolution({
    required this.id,
    required this.name,
    required this.condition,
  });
  final String id;
  final String name;
  final String condition;
}

class DetailMove {
  const DetailMove({
    required this.name,
    required this.url,
    required this.method,
    required this.level,
    required this.versionGroup,
    required this.generation,
    this.type = 'normal',
    this.category = 'status',
  });
  final String name;
  final String url;
  final String method;
  final int level;
  final String versionGroup;
  final int generation;
  final String type;
  final String category;
}

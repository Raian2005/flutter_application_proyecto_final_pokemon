import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/database/databaseHelper.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonLocalDataSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/pokemon_colors.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemon_detail_remote_source.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/Pokemon.dart';

class PokemonDetailPage extends StatefulWidget {
  const PokemonDetailPage({super.key, required this.pokemon});
  final Pokemon pokemon;

  @override
  State<PokemonDetailPage> createState() => _PokemonDetailPageState();
}

class _PokemonDetailPageState extends State<PokemonDetailPage> {
  final _source = PokemonDetailRemoteSource();
  final _localSource = PokemonLocalDataSource(DatabaseHelper.instance);
  PokemonDetailData? _data;
  Object? _error;
  _ImageView _imageView = _ImageView.art;
  int? _generation;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final cachedData = await _localSource.getPokemonDetail(
        widget.pokemon.id,
        widget.pokemon,
      );
      PokemonDetailData data;
      if (cachedData == null) {
        data = await _source.fetch(widget.pokemon);
        await _localSource.savePokemonDetail(data);
      } else {
        data = cachedData;
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _data = data;
        if (data.generations.isEmpty) {
          _generation = null;
        } else {
          _generation = data.generations.last;
        }
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
      });
    }
  }

  String _title(String value) {
    final parts = value.split('-');
    final titleParts = <String>[];

    for (final part in parts) {
      if (part.isEmpty) {
        continue;
      }
      final firstLetter = part[0].toUpperCase();
      final remainingLetters = part.substring(1);
      titleParts.add('$firstLetter$remainingLetters');
    }

    return titleParts.join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final pokemon = widget.pokemon;
    return Scaffold(
      appBar: AppBar(title: Text(_title(pokemon.name))),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return _ErrorState(
        onRetry: () {
          setState(() {
            _error = null;
          });
          _load();
        },
      );
    }

    if (_data == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return _DetailBody(
      data: _data!,
      imageView: _imageView,
      onImageChanged: (value) {
        setState(() {
          _imageView = value;
        });
      },
      title: _title,
      generation: _generation,
      onGenerationChanged: (value) {
        setState(() {
          _generation = value;
        });
      },
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({
    required this.data,
    required this.imageView,
    required this.onImageChanged,
    required this.title,
    required this.generation,
    required this.onGenerationChanged,
  });

  final PokemonDetailData data;
  final _ImageView imageView;
  final ValueChanged<_ImageView> onImageChanged;
  final String Function(String) title;
  final int? generation;
  final ValueChanged<int?> onGenerationChanged;

  @override
  Widget build(BuildContext context) {
    final pokemon = data.pokemon;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        _HeroPanel(
          pokemon: pokemon,
          types: data.types,
          imageView: imageView,
          onImageChanged: onImageChanged,
          title: title,
        ),
        const SizedBox(height: 18),
        _Section(
          title: 'Información básica',
          child: _BasicInfo(data: data, title: title),
        ),
        const SizedBox(height: 14),
        _Section(
          title: 'Habilidades',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _abilityChips(data.abilities),
          ),
        ),
        const SizedBox(height: 14),
        _Section(
          title: 'Evoluciones',
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: data.evolutions
                .map(
                  (evolution) => ActionChip(
                    avatar: CachedNetworkImage(
                      imageUrl:
                          'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/${evolution.id}.png',
                      width: 34,
                      height: 34,
                    ),
                    label: Text(
                      '${title(evolution.name)} · ${evolution.condition}',
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PokemonDetailPage(
                          pokemon: _evolutionPokemon(data.pokemon, evolution),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        if (data.alternativeForms.isNotEmpty) ...[
          const SizedBox(height: 14),
          _Section(
            title: 'Formas alternativas',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: data.alternativeForms
                  .map(
                    (form) => ActionChip(
                      avatar: CachedNetworkImage(
                        imageUrl:
                            'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/${form.id}.png',
                        width: 34,
                        height: 34,
                      ),
                      label: Text(title(form.name)),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PokemonDetailPage(
                            pokemon: _evolutionPokemon(data.pokemon, form),
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
        const SizedBox(height: 14),
        _Section(
          title: 'Debilidades, resistencias e inmunidades',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RelationRow(
                label: 'Débil a',
                values: _relations(data, (value) => value > 1),
                title: title,
              ),
              _RelationRow(
                label: 'Resiste',
                values: _relations(data, (value) => value > 0 && value < 1),
                title: title,
              ),
              _RelationRow(
                label: 'Inmune a',
                values: _relations(data, (value) => value == 0),
                title: title,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _Section(
          title: 'Estadísticas',
          child: _StatsPanel(data: data),
        ),
        const SizedBox(height: 14),
        _Section(
          title: 'Movimientos',
          child: _MovesTable(
            data: data,
            title: title,
            generation: generation,
            onGenerationChanged: onGenerationChanged,
          ),
        ),
      ],
    );
  }

  static List<String> _relations(
    PokemonDetailData data,
    bool Function(double) test,
  ) {
    final result = <String>[];
    for (final entry in data.multipliers.entries) {
      if (test(entry.value)) {
        result.add(entry.key);
      }
    }
    return result;
  }

  List<Widget> _abilityChips(List<DetailAbility> abilities) {
    final chips = <Widget>[];
    for (final ability in abilities) {
      var label = title(ability.name);
      if (ability.hidden) {
        label = '$label (oculta)';
      }
      chips.add(Chip(label: Text(label)));
    }
    return chips;
  }

  static Pokemon _evolutionPokemon(Pokemon source, DetailEvolution evolution) {
    var nationalDex = 0;
    final parsedId = int.tryParse(evolution.id);
    if (parsedId != null) {
      nationalDex = parsedId;
    }

    return Pokemon(
      id: evolution.id,
      name: evolution.name,
      nationalDex: nationalDex,
      arte:
          'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/${evolution.id}.png',
      sprite:
          'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/${evolution.id}.png',
      shinySprite:
          'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/shiny/${evolution.id}.png',
      shinyArte:
          'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/shiny/${evolution.id}.png',
      peso: '0',
      altura: '0',
      tipos: const [],
      habilidades: const [],
      gruposHuevos: const [],
      evoId: const [],
      regionId: source.regionId,
      isFavorito: false,
      stats: source.stats,
      isForma: false,
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({
    required this.pokemon,
    required this.types,
    required this.imageView,
    required this.onImageChanged,
    required this.title,
  });
  final Pokemon pokemon;
  final List<String> types;
  final _ImageView imageView;
  final ValueChanged<_ImageView> onImageChanged;
  final String Function(String) title;

  @override
  Widget build(BuildContext context) {
    var primaryType = 'normal';
    if (types.isNotEmpty) {
      primaryType = types.first;
    }
    final color = PokemonColors.getTypeColor(primaryType);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Text(
            '#${pokemon.id.padLeft(4, '0')}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            title(pokemon.name),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          SizedBox(
            height: 210,
            child: CachedNetworkImage(
              imageUrl: switch (imageView) {
                _ImageView.art => pokemon.arte,
                _ImageView.sprite => pokemon.sprite,
                _ImageView.shinyArt => pokemon.shinyArte,
                _ImageView.shinySprite => pokemon.shinySprite,
              },
              fit: BoxFit.contain,
              errorWidget: (_, _, _) =>
                  const Icon(Icons.catching_pokemon, size: 90),
            ),
          ),
          SegmentedButton<_ImageView>(
            segments: const [
              ButtonSegment(value: _ImageView.art, label: Text('Arte')),
              ButtonSegment(value: _ImageView.sprite, label: Text('Sprite')),
              ButtonSegment(
                value: _ImageView.shinyArt,
                label: Text('Arte shiny'),
              ),
              ButtonSegment(
                value: _ImageView.shinySprite,
                label: Text('Sprite shiny'),
              ),
            ],
            selected: {imageView},
            onSelectionChanged: (selection) => onImageChanged(selection.first),
          ),
          Wrap(
            spacing: 8,
            children: types
                .map(
                  (type) => Chip(
                    label: Text(title(type)),
                    backgroundColor: PokemonColors.getTypeColor(type),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _BasicInfo extends StatelessWidget {
  const _BasicInfo({required this.data, required this.title});
  final PokemonDetailData data;
  final String Function(String) title;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _InfoTile(
          label: 'Peso',
          value: '${(data.weight / 10).toStringAsFixed(1)} kg',
        ),
        _InfoTile(
          label: 'Altura',
          value: '${(data.height / 10).toStringAsFixed(1)} m',
        ),
        _InfoTile(
          label: 'Grupos huevo',
          value: data.eggGroups.map(title).join(', '),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 145,
    child: Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    ),
  );
}

class _RelationRow extends StatelessWidget {
  const _RelationRow({
    required this.label,
    required this.values,
    required this.title,
  });
  final String label;
  final List<String> values;
  final String Function(String) title;
  @override
  Widget build(BuildContext context) {
    var valueText = 'Ninguna';
    if (values.isNotEmpty) {
      final titledValues = <String>[];
      for (final value in values) {
        titledValues.add(title(value));
      }
      valueText = titledValues.join(' · ');
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(valueText)),
        ],
      ),
    );
  }
}

class _StatsPanel extends StatelessWidget {
  const _StatsPanel({required this.data});

  final PokemonDetailData data;

  @override
  Widget build(BuildContext context) {
    const labels = <String, String>{
      'hp': 'PS',
      'attack': 'Ataque',
      'defense': 'Defensa',
      'special-attack': 'Ataque especial',
      'special-defense': 'Defensa especial',
      'speed': 'Velocidad',
    };
    var total = 0;
    for (final key in labels.keys) {
      final value = data.stats[key];
      if (value != null) {
        total += value;
      }
    }
    final statRows = <Widget>[];
    for (final entry in labels.entries) {
      var value = 0;
      final cachedValue = data.stats[entry.key];
      if (cachedValue != null) {
        value = cachedValue;
      }
      statRows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Row(
            children: [
              Expanded(child: Text(entry.value)),
              SizedBox(
                width: 38,
                child: Text(
                  '$value',
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Total',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(
              '$total',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...statRows,
      ],
    );
  }
}

class _MovesTable extends StatelessWidget {
  const _MovesTable({
    required this.data,
    required this.title,
    required this.generation,
    required this.onGenerationChanged,
  });
  final PokemonDetailData data;
  final String Function(String) title;
  final int? generation;
  final ValueChanged<int?> onGenerationChanged;

  @override
  Widget build(BuildContext context) {
    final moves = <DetailMove>[];
    for (final move in data.moves) {
      if (generation == null || move.generation == generation) {
        moves.add(move);
      }
    }
    moves.sort((first, second) {
      final firstCategory = _methodOrder(first.method);
      final secondCategory = _methodOrder(second.method);
      final categoryComparison = firstCategory.compareTo(secondCategory);
      if (categoryComparison != 0) {
        return categoryComparison;
      }
      return first.level.compareTo(second.level);
    });

    final generationItems = <DropdownMenuItem<int>>[];
    for (final value in data.generations) {
      generationItems.add(
        DropdownMenuItem(value: value, child: Text('Generación $value')),
      );
    }

    final moveRows = <DataRow>[];
    for (final move in moves) {
      var level = '-';
      if (move.method == 'level-up') {
        level = move.level.toString();
      }
      moveRows.add(
        DataRow(
          cells: [
            DataCell(Text(title(move.name))),
            DataCell(Text(_method(move.method))),
            DataCell(Text(level)),
            DataCell(
              Chip(
                label: Text(title(move.type)),
                backgroundColor: PokemonColors.getTypeColor(move.type),
              ),
            ),
            DataCell(Text(_category(move.category))),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<int>(
          initialValue: generation,
          decoration: const InputDecoration(labelText: 'Generación'),
          items: generationItems,
          onChanged: onGenerationChanged,
        ),
        const SizedBox(height: 12),
        if (moves.isEmpty)
          const Text('No hay movimientos para esta generación.'),
        if (moves.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Movimiento')),
                DataColumn(label: Text('Cómo lo aprende')),
                DataColumn(label: Text('Nivel')),
                DataColumn(label: Text('Tipo')),
                DataColumn(label: Text('Clase')),
              ],
              rows: moveRows,
            ),
          ),
      ],
    );
  }

  int _methodOrder(String method) {
    if (method == 'level-up') {
      return 0;
    }
    if (method == 'machine') {
      return 1;
    }
    return 2;
  }

  String _method(String method) {
    if (method == 'level-up') return 'Nivel';
    if (method == 'machine') return 'MT';
    if (method == 'egg') return 'Huevo';
    return title(method);
  }

  String _category(String category) {
    if (category == 'physical') return 'Físico';
    if (category == 'special') return 'Especial';
    return 'Estado';
  }
}

enum _ImageView { art, sprite, shinyArt, shinySprite }

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    TextStyle style;
    if (titleStyle == null) {
      style = const TextStyle(fontWeight: FontWeight.bold);
    } else {
      style = titleStyle.copyWith(fontWeight: FontWeight.bold);
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: style),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('No se pudo cargar el detalle.'),
        const SizedBox(height: 8),
        FilledButton(onPressed: onRetry, child: const Text('Reintentar')),
      ],
    ),
  );
}

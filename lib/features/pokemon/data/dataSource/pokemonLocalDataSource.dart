import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/database/databaseHelper.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/models/pokemonDto.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemon_detail_remote_source.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/Pokemon.dart';

class PokemonLocalDataSource {
  PokemonLocalDataSource(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<void> insertPokemon(List<PokemonDto> pokemons) async {
    if (pokemons.isEmpty) {
      return;
    }

    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      for (final pokemon in pokemons) {
        final domain = pokemon.toDomain();

        await txn.insert('pokemons', {
          'id': pokemon.value['id'].toString(),
          'name': pokemon.value['name'] ?? '',
          'height': pokemon.value['height'] ?? 0,
          'weight': pokemon.value['weight'] ?? 0,
          'hp': domain.stats.hp,
          'attack': domain.stats.ataque,
          'defense': domain.stats.defensa,
          'special_attack': domain.stats.ataqueEspecial,
          'special_defense': domain.stats.defensaEspecial,
          'speed': domain.stats.velocidad,
          'raw_json': jsonEncode(pokemon.value),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
    _dbHelper.notifyChanged();
    cachePokemonImages(pokemons);
  }

  Stream<({List<PokemonDto> pokemons, int totalCount})> watchCachePokemons({
    required int limit,
  }) {
    return Stream.multi((controller) {
      var revision = 0;
      var isActive = true;

      Future<void> refresh() async {
        final currentRevision = ++revision;
        try {
          final pokemons = await getCachePokemons(limit: limit);
          final totalCount = await getCachedCount();
          if (isActive && currentRevision == revision) {
            controller.add((pokemons: pokemons, totalCount: totalCount));
          }
        } catch (error, stackTrace) {
          if (isActive) {
            controller.addError(error, stackTrace);
          }
        }
      }

      final subscription = _dbHelper.changes.listen((_) {
        refresh();
      });
      refresh();

      controller.onCancel = () async {
        isActive = false;
        await subscription.cancel();
      };
    });
  }

  Future<List<PokemonDto>> getCachePokemons({int? limit, int? offset}) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'pokemons',
      orderBy: 'CAST(id AS INTEGER) ASC',
      limit: limit,
      offset: offset,
    );

    if (maps.isEmpty) return [];

    final favoritesIds = await getFavoriteIds();

    return maps.map((map) {
      final jsonString = map['raw_json'] as String;
      final Map<String, dynamic> jsonMap = Map<String, dynamic>.from(
        jsonDecode(jsonString),
      );

      final pokemonId = jsonMap['id'].toString();
      jsonMap['isFavorito'] = favoritesIds.contains(pokemonId);

      return PokemonDto.fromGraphql(jsonMap);
    }).toList();
  }

  Future<int> getCachedCount() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM pokemons');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<PokemonDetailData?> getPokemonDetail(
    String pokemonId,
    Pokemon pokemon,
  ) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'pokemon_details',
      columns: ['detail_json'],
      where: 'pokemon_id = ?',
      whereArgs: [pokemonId],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    final jsonText = rows.first['detail_json'] as String;
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map) {
      throw const FormatException('El detalle guardado no es válido.');
    }

    return PokemonDetailData.fromJson(
      pokemon,
      Map<String, dynamic>.from(decoded),
    );
  }

  Future<void> savePokemonDetail(PokemonDetailData detail) async {
    final db = await _dbHelper.database;
    await db.insert('pokemon_details', {
      'pokemon_id': detail.pokemon.id,
      'detail_json': jsonEncode(detail.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Set<String>> getFavoriteIds() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('favorites');
    return maps.map((m) => m['pokemon_id'].toString()).toSet();
  }

  Future<bool> isFavorite(String pokemonId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'favorites',
      where: 'pokemon_id = ?',
      whereArgs: [pokemonId],
    );
    return maps.isNotEmpty;
  }

  Future<bool> toggleFavorite(String pokemonId) async {
    final db = await _dbHelper.database;
    final isFav = await isFavorite(pokemonId);

    if (isFav) {
      await db.delete(
        'favorites',
        where: 'pokemon_id = ?',
        whereArgs: [pokemonId],
      );
      _dbHelper.notifyChanged();
      return false;
    } else {
      await db.insert('favorites', {
        'pokemon_id': pokemonId,
        'created_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      _dbHelper.notifyChanged();
      return true;
    }
  }

  Future<void> cachePokemonImages(List<PokemonDto> pokemons) async {
    for (final dto in pokemons) {
      final domain = dto.toDomain();

      if (domain.arte.isNotEmpty) {
        _cacheImage(domain.arte);
      }

      if (domain.sprite.isNotEmpty) {
        _cacheImage(domain.sprite);
      }
    }
  }

  void _cacheImage(String url) {
    DefaultCacheManager()
        .downloadFile(url)
        .then<void>(
          (file) {},
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('No se pudo guardar la imagen en caché: $error');
          },
        );
  }
}

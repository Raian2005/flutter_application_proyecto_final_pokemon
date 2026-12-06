import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonRemoteSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/models/pokemonDto.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/Pokemon.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/repositories/pokemonRepository.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonLocalDataSource.dart';

class PokemonImpRepository implements PokemonRepository {
  PokemonImpRepository({required this.remote, required this.local});

  final PokemonRemoteSource remote;
  final PokemonLocalDataSource local;

  @override
  Future<List<Pokemon>> loadAll({int limit = 50, int offset = 0}) async {
    List<PokemonDto> remotePokemon;

    try {
      remotePokemon = await remote.fetchPokemons(limit: limit, offset: offset);
    } catch (e) {
      final cached = await local.getCachePokemons(limit: limit, offset: offset);
      if (cached.isEmpty) {
        throw StateError('Error al cargar Pokémon: $e');
      }

      return cached.map((item) => item.toDomain()).toList();
    }

    if (remotePokemon.isNotEmpty) {
      await local.insertPokemon(remotePokemon);
    }

    final favoriteIds = await local.getFavoriteIds();
    return remotePokemon.map((pokemon) {
      final value = Map<String, dynamic>.from(pokemon.value);
      value['isFavorito'] = favoriteIds.contains(value['id'].toString());
      return PokemonDto(value).toDomain();
    }).toList();
  }

  @override
  Future<List<Pokemon>> loadPage({required int offset}) {
    return loadAll(limit: 50, offset: offset);
  }

  @override
  Future<int> getTotalCachedCount() {
    return local.getCachedCount();
  }

  @override
  Future<bool> toggleFavorite(String pokemonId) async {
    return await local.toggleFavorite(pokemonId);
  }

  @override
  Future<List<Pokemon>> getFavorites() async {
    final allCached = await local.getCachePokemons();
    final domainList = allCached.map((item) => item.toDomain()).toList();
    return domainList.where((p) => p.isFavorito).toList();
  }
}

import 'package:flutter_application_proyecto_final_pokemon/core/network/sync_connectivity_service.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonRemoteSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/Pokemon.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/repositories/pokemonRepository.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonLocalDataSource.dart';

class PokemonImpRepository implements PokemonRepository {
  PokemonImpRepository({required this.remote, required this.local});

  final PokemonRemoteSource remote;
  final PokemonLocalDataSource local;

  @override
  Future<List<Pokemon>> loadPage({required int offset}) async {
    const tamanopagina = 50;

    try {
      SyncConnectivityService.instance.notifySyncing();

      final remotePokemon = await remote.fetchPokemons(
        limit: tamanopagina,
        offset: offset,
      );

      if (remotePokemon.isNotEmpty) {
        await local.insertPokemon(remotePokemon);
      }

      SyncConnectivityService.instance.notifySyncSuccess();
    } catch (e) {
      SyncConnectivityService.instance.notifySyncError("PokeAPI sin respuesta");
    }

    final localPokemon = await local.getCachePokemons(
      limit: tamanopagina,
      offset: offset,
    );
    if (localPokemon.isEmpty) {
      throw StateError(
        'No hay datos de Pokémon disponibles ni en remoto ni en local.',
      );
    }

    return localPokemon.map((item) => item.toDomain()).toList();
  }

  @override
  Future<int> getTotalCachedCount() async {
    return await local.getCachedCount();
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

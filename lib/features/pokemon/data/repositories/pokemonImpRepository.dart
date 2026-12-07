import 'package:flutter_application_proyecto_final_pokemon/core/network/sync_connectivity_service.dart';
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
  Future<void> syncCatalog({void Function(int count)? onProgress}) async {
    const pageSize = 50;
    var offset = 0;
    var totalDownloaded = 0;

    try {
      SyncConnectivityService.instance.notifySyncing();

      while (true) {
        final batch = await remote.fetchPokemons(limit: pageSize, offset: offset);
        if (batch.isEmpty) break;

        await local.insertPokemon(batch);
        totalDownloaded += batch.length;

        // Notifica el avance en tiempo real lote a lote a la UI de Ajustes
        onProgress?.call(totalDownloaded);

        if (batch.length < pageSize) break;
        offset += pageSize;
      }

      SyncConnectivityService.instance.notifySyncSuccess();
    } catch (e) {
      if (totalDownloaded > 0) {
        SyncConnectivityService.instance.notifySyncSuccess();
      } else {
        SyncConnectivityService.instance.notifySyncError('Error de sincronización');
      }
    }
  }

  @override
  Future<List<Pokemon>> loadPage({required int offset}) {
    return loadAll(limit: 50, offset: offset);
  }

  @override
  Stream<({List<Pokemon> pokemons, int totalCount})> watchCachedPokemons({
    required int limit,
  }) {
    return local
        .watchCachePokemons(limit: limit)
        .map(
          (snapshot) => (
            pokemons: snapshot.pokemons.map((item) => item.toDomain()).toList(),
            totalCount: snapshot.totalCount,
          ),
        );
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

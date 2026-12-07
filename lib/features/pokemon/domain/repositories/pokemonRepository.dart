import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/Pokemon.dart';

abstract interface class PokemonRepository {
  Future<List<Pokemon>> loadAll({int limit = 50, int offset = 0});
  Future<List<Pokemon>> loadPage({required int offset});
  Stream<({List<Pokemon> pokemons, int totalCount})> watchCachedPokemons({
    required int limit,
  });
  Future<void> syncCatalog({void Function(int count)? onProgress});
  Future<int> getTotalCachedCount();
  Future<bool> toggleFavorite(String pokemonId);
  Future<List<Pokemon>> getFavorites();
}

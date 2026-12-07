import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/Pokemon.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/catalog_filters.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/repositories/pokemonRepository.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/presentation/cubit/catalog_state.dart';

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(this._repository) : super(const CatalogInitial());

  final PokemonRepository _repository;

  List<Pokemon> _allPokemons = [];
  CatalogFilters _filters = const CatalogFilters();

  Future<void> loadCatalog() async {
    emit(const CatalogLoading());
    try {
      final pokemons = await _repository.loadAll();
      final totalInDb = await _repository.getTotalCachedCount();
      _allPokemons = pokemons;
      _emitSuccess(totalInDb);
    } catch (e) {
      emit(CatalogError(e.toString()));
    }
  }

  void updateFilters(CatalogFilters newFilters) async {
    _filters = newFilters;
    final totalInDb = await _repository.getTotalCachedCount();
    _emitSuccess(totalInDb);
  }

  void toggleFavorite(String pokemonId) async {
    final isFavorite = await _repository.toggleFavorite(pokemonId);
    final index = _allPokemons.indexWhere((p) => p.id == pokemonId);
    if (index != -1) {
      final p = _allPokemons[index];
      _allPokemons[index] = Pokemon(
        id: p.id,
        name: p.name,
        nationalDex: p.nationalDex,
        arte: p.arte,
        sprite: p.sprite,
        shinySprite: p.shinySprite,
        shinyArte: p.shinyArte,
        peso: p.peso,
        altura: p.altura,
        tipos: p.tipos,
        habilidades: p.habilidades,
        gruposHuevos: p.gruposHuevos,
        evoId: p.evoId,
        regionId: p.regionId,
        isFavorito: isFavorite,
        stats: p.stats,
        isForma: p.isForma,
        forma: p.forma,
      );
    }
    final totalInDb = await _repository.getTotalCachedCount();
    _emitSuccess(totalInDb);
  }

  void _emitSuccess(int totalInDb) {
    emit(
      CatalogSuccess(
        pokemons: _allPokemons,
        filters: _filters,
        totalCountInDb: totalInDb,
      ),
    );
  }
}

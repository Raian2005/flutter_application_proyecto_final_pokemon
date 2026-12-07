import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/Pokemon.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/catalog_filters.dart';

abstract class CatalogState {
  const CatalogState();
}

class CatalogInitial extends CatalogState {
  const CatalogInitial();
}

class CatalogLoading extends CatalogState {
  const CatalogLoading();
}

class CatalogSuccess extends CatalogState {
  final List<Pokemon> pokemons;
  final CatalogFilters filters;
  final int totalCountInDb;

  const CatalogSuccess({
    required this.pokemons,
    required this.filters,
    required this.totalCountInDb,
  });
}

class CatalogError extends CatalogState {
  final String message;

  const CatalogError(this.message);
}

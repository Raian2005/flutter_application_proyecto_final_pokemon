import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/database/databaseHelper.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/network/graphqlClient.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_language_service.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_localizations.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/favorite_service.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonLocalDataSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonRemoteSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/repositories/pokemonImpRepository.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/Pokemon.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/catalog_filters.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/presentation/pages/pokemon_detail_page.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/presentation/widgets/filter_sheet.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/presentation/widgets/pokemon_card.dart';

class PokemonCatalogPage extends StatefulWidget {
  const PokemonCatalogPage({super.key});

  @override
  State<PokemonCatalogPage> createState() => _PokemonCatalogPageState();
}

class _PokemonCatalogPageState extends State<PokemonCatalogPage> {
  static const int _pageSize = 50;

  late final PokemonImpRepository _repository;
  final ScrollController _scrollController = ScrollController();
  final List<Pokemon> _pokemons = [];
  StreamSubscription<({List<Pokemon> pokemons, int totalCount})>?
  _cacheSubscription;

  CatalogFilters _filters = const CatalogFilters();
  bool _isLoading = true;
  bool _isLoadingNextPage = false;
  bool _hasMorePages = true;
  int _totalCachedInDb = 0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repository = PokemonImpRepository(
      remote: PokemonRemoteSource(GraphqlClient()),
      local: PokemonLocalDataSource(DatabaseHelper.instance),
    );
    _scrollController.addListener(_loadNextPageWhenNeeded);
    _watchCachedPokemons();
    _loadNextPage();
  }

  @override
  void dispose() {
    _cacheSubscription?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _watchCachedPokemons() {
    _cacheSubscription?.cancel();
    final limit = _pokemons.length < _pageSize ? _pageSize : _pokemons.length;
    _cacheSubscription = _repository
        .watchCachedPokemons(limit: limit)
        .listen(
          (snapshot) {
            if (!mounted) {
              return;
            }
            setState(() {
              _pokemons
                ..clear()
                ..addAll(snapshot.pokemons);
              _totalCachedInDb = snapshot.totalCount;
              if (_pokemons.isNotEmpty) {
                _isLoading = false;
              }
            });
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!mounted) {
              return;
            }
            setState(() {
              _errorMessage = error.toString();
              _isLoading = false;
            });
          },
        );
  }

  void _loadNextPageWhenNeeded() {
    if (!_scrollController.hasClients) {
      return;
    }

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      _loadNextPage();
    }
  }

  Future<void> _loadNextPage() async {
    if (_isLoadingNextPage || !_hasMorePages) {
      return;
    }

    setState(() {
      _isLoadingNextPage = true;
      _errorMessage = null;
    });

    try {
      final nextPage = await _repository.loadPage(offset: _pokemons.length);
      final totalInDb = await _repository.getTotalCachedCount();

      if (!mounted) {
        return;
      }

      setState(() {
        final existingIds = _pokemons.map((pokemon) => pokemon.id).toSet();
        _pokemons.addAll(
          nextPage.where((pokemon) => existingIds.add(pokemon.id)),
        );
        _totalCachedInDb = totalInDb;
        _hasMorePages = nextPage.length == _pageSize;
        _isLoading = false;
        _isLoadingNextPage = false;
      });
      _watchCachedPokemons();
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
        _isLoadingNextPage = false;
      });
    }
  }

  List<Pokemon> get _filteredPokemons {
    final filtered = <Pokemon>[];
    final query = _filters.query.toLowerCase();

    for (final pokemon in _pokemons) {
      if (query.isNotEmpty) {
        final nameMatches = pokemon.name.toLowerCase().contains(query);
        final idMatches = pokemon.id.contains(query);
        if (!nameMatches && !idMatches) {
          continue;
        }
      }

      if (_filters.types.isNotEmpty) {
        var matchesAllTypes = true;
        for (final filterType in _filters.types) {
          var hasType = false;
          for (final type in pokemon.tipos) {
            if (type.nombre.toLowerCase() == filterType.toLowerCase()) {
              hasType = true;
              break;
            }
          }
          if (!hasType) {
            matchesAllTypes = false;
            break;
          }
        }
        if (!matchesAllTypes) {
          continue;
        }
      }

      if (_filters.generation != null &&
          pokemon.regionId != _filters.generation.toString()) {
        continue;
      }

      filtered.add(pokemon);
    }

    filtered.sort(_comparePokemon);
    return filtered;
  }

  int _comparePokemon(Pokemon first, Pokemon second) {
    int comparison;

    if (_filters.sort == CatalogSort.name) {
      comparison = first.name.compareTo(second.name);
    } else if (_filters.sort == CatalogSort.totalBase) {
      final firstTotal = _totalBaseStats(first);
      final secondTotal = _totalBaseStats(second);
      comparison = firstTotal.compareTo(secondTotal);
    } else {
      final firstId = int.tryParse(first.id);
      final secondId = int.tryParse(second.id);
      var firstNumber = 0;
      var secondNumber = 0;

      if (firstId != null) {
        firstNumber = firstId;
      }
      if (secondId != null) {
        secondNumber = secondId;
      }
      comparison = firstNumber.compareTo(secondNumber);
    }

    if (!_filters.ascending) {
      return -comparison;
    }
    return comparison;
  }

  int _totalBaseStats(Pokemon pokemon) {
    return pokemon.stats.hp +
        pokemon.stats.ataque +
        pokemon.stats.defensa +
        pokemon.stats.ataqueEspecial +
        pokemon.stats.defensaEspecial +
        pokemon.stats.velocidad;
  }

  Future<void> _openFilters() async {
    final result = await showFilterSheet(context, initial: _filters);
    if (result == null || !mounted) {
      return;
    }

    setState(() {
      _filters = result;
    });
  }

  void _openPokemonDetails(Pokemon pokemon) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PokemonDetailPage(pokemon: pokemon),
      ),
    );
  }

  Future<void> _toggleFavorite(Pokemon pokemon) async {
    final isFavorite = await _repository.toggleFavorite(pokemon.id);
    FavoriteService.notifyChanged(); // Notifica a Favoritos para sincronizar en tiempo real
    if (!mounted) {
      return;
    }

    final index = _pokemons.indexWhere((item) => item.id == pokemon.id);
    if (index == -1) {
      return;
    }

    setState(() {
      _pokemons[index] = Pokemon(
        id: pokemon.id,
        name: pokemon.name,
        nationalDex: pokemon.nationalDex,
        arte: pokemon.arte,
        sprite: pokemon.sprite,
        shinySprite: pokemon.shinySprite,
        shinyArte: pokemon.shinyArte,
        peso: pokemon.peso,
        altura: pokemon.altura,
        tipos: pokemon.tipos,
        habilidades: pokemon.habilidades,
        gruposHuevos: pokemon.gruposHuevos,
        evoId: pokemon.evoId,
        regionId: pokemon.regionId,
        isFavorito: isFavorite,
        stats: pokemon.stats,
        isForma: pokemon.isForma,
        forma: pokemon.forma,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLanguageService.instance.languageNotifier,
      builder: (context, lang, _) {
        final visiblePokemons = _filteredPokemons;
        final showLoadStatus = _isLoadingNextPage || _errorMessage != null;
        final itemCount = visiblePokemons.length + (showLoadStatus ? 1 : 0);
        final realTotalInDb = _totalCachedInDb > 0 ? _totalCachedInDb : _pokemons.length;

        return Scaffold(
          backgroundColor: const Color(0xFFF7F7F7),
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppTr.catalogTitle,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppTr.catalogSavedCount(realTotalInDb),
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    onChanged: (value) {
                      setState(() {
                        _filters = _filters.copyWith(query: value);
                      });
                    },
                    decoration: InputDecoration(
                      hintText: AppTr.searchHint,
                      hintStyle: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Colors.grey,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ActionChip(
                    elevation: 0,
                    side: BorderSide(
                      color: _filters.hasActiveFilters
                          ? const Color(0xFFE53935)
                          : Colors.grey.shade300,
                    ),
                    backgroundColor: _filters.hasActiveFilters
                        ? const Color(0xFFE53935)
                        : Colors.white,
                    avatar: Icon(
                      Icons.tune_rounded,
                      size: 18,
                      color: _filters.hasActiveFilters
                          ? Colors.white
                          : Colors.black87,
                    ),
                    label: Text(
                      _filters.hasActiveFilters
                          ? '${AppTr.filtersButton} •'
                          : AppTr.filtersButton,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _filters.hasActiveFilters
                            ? Colors.white
                            : Colors.black87,
                      ),
                    ),
                    onPressed: _openFilters,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(child: _buildPokemonGrid(visiblePokemons, itemCount)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPokemonGrid(List<Pokemon> visiblePokemons, int itemCount) {
    if (_isLoading && visiblePokemons.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (visiblePokemons.isEmpty && _errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('No se pudieron cargar los Pokémon.'),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadNextPage,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (visiblePokemons.isEmpty) {
      return Center(child: Text(AppTr.noResults));
    }

    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.35,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index >= visiblePokemons.length) {
          if (_errorMessage != null) {
            return Center(
              child: TextButton(
                onPressed: _loadNextPage,
                child: const Text('Error al cargar. Reintentar'),
              ),
            );
          }
          return const Center(child: CircularProgressIndicator());
        }

        final pokemon = visiblePokemons[index];
        return PokemonCard(
          pokemon: pokemon,
          onTap: () => _openPokemonDetails(pokemon),
          onFavoriteToggle: () => _toggleFavorite(pokemon),
        );
      },
    );
  }
}

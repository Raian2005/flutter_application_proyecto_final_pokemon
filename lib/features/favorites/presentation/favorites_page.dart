import 'package:flutter/material.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/database/databaseHelper.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/network/graphqlClient.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_text.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_language_service.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_localizations.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/favorite_service.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonLocalDataSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonRemoteSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/repositories/pokemonImpRepository.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/Pokemon.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/presentation/pages/pokemon_detail_page.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/presentation/widgets/pokemon_card.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  late final PokemonImpRepository _repository;
  List<Pokemon> _favoritePokemons = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repository = PokemonImpRepository(
      remote: PokemonRemoteSource(GraphqlClient()),
      local: PokemonLocalDataSource(DatabaseHelper.instance),
    );

    // Escucha cambios globales en favoritos para recargar en tiempo real al cambiar de pestaña o pantalla
    FavoriteService.favoriteChangeNotifier.addListener(_loadFavorites);
    _loadFavorites();
  }

  @override
  void dispose() {
    FavoriteService.favoriteChangeNotifier.removeListener(_loadFavorites);
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final favorites = await _repository.getFavorites();
      if (mounted) {
        setState(() {
          _favoritePokemons = favorites;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _toggleFavorite(Pokemon pokemon) async {
    await _repository.toggleFavorite(pokemon.id);
    FavoriteService.notifyChanged(); // Notifica el cambio a todas las pantallas
  }

  void _openPokemonDetails(Pokemon pokemon) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PokemonDetailPage(pokemon: pokemon),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLanguageService.instance.languageNotifier,
      builder: (context, lang, _) {
        final countStr = _favoritePokemons.length.toString().padLeft(2, '0');

        return Scaffold(
          backgroundColor: const Color(0xFFF7F7F7),
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cabecera: Título "Favoritos" + Subtítulo + Contador Rojo "03"
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppTr.favoritesTitle,
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppLanguageService.instance.isSpanish
                                  ? 'Disponibles también sin conexión'
                                  : 'Available offline as well',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_favoritePokemons.isNotEmpty)
                        Text(
                          countStr,
                          style: AppText.mono(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFFE53935), // Rojo Figma
                          ),
                        ),
                    ],
                  ),
                ),

                // Lista / Grilla de Favoritos
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _favoritePokemons.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.favorite_border_rounded,
                                      size: 64,
                                      color: Color(0xFFE53935),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      AppTr.favoritesEmptyTitle,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      AppTr.favoritesEmptySubtitle,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: Colors.grey.shade600),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                childAspectRatio: 1.35,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              itemCount: _favoritePokemons.length,
                              itemBuilder: (context, index) {
                                final pokemon = _favoritePokemons[index];
                                return PokemonCard(
                                  pokemon: pokemon,
                                  onTap: () => _openPokemonDetails(pokemon),
                                  onFavoriteToggle: () => _toggleFavorite(pokemon),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

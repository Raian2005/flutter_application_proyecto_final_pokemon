import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_language_service.dart';

class AppTr {
  static bool get _es => AppLanguageService.instance.isSpanish;

  // 1. Barra de Navegación Inferior
  static String get navPokedex => _es ? 'Pokédex' : 'Pokédex';
  static String get navFavorites => _es ? 'Favoritos' : 'Favorites';
  static String get navTrivia => _es ? 'Trivia' : 'Trivia';
  static String get navSettings => _es ? 'Ajustes' : 'Settings';

  // 2. Catálogo
  static String get catalogTitle => 'Pokédex';
  static String catalogSavedCount(int count) =>
      _es ? '$count Pokémon guardados en tu dispositivo' : '$count Pokémon saved on your device';
  static String get searchHint => _es ? 'Buscar por nombre o número...' : 'Search by name or number...';
  static String get filtersButton => _es ? 'Filtros' : 'Filters';
  static String get noResults => _es ? 'No se encontraron Pokémon' : 'No Pokémon found';

  // 3. Modal de Filtros
  static String get filterTitle => _es ? 'Filtros' : 'Filters';
  static String get filterType => _es ? 'Tipo' : 'Type';
  static String filterSelectedCount(int count) => _es ? '$count seleccionados' : '$count selected';
  static String get filterGeneration => _es ? 'Generación' : 'Generation';
  static String get filterGenAll => _es ? 'Todas' : 'All';
  static String get filterSortBy => _es ? 'Ordenar por' : 'Sort by';
  static String get filterSortNumber => _es ? 'Número' : 'Number';
  static String get filterSortName => _es ? 'Nombre' : 'Name';
  static String get filterSortBaseTotal => _es ? 'Total base' : 'Base total';
  static String get filterAscending => _es ? 'Orden ascendente' : 'Ascending order';
  static String get filterAscSubtitle => _es ? 'De menor a mayor' : 'From lowest to highest';
  static String get filterDescSubtitle => _es ? 'De mayor a menor' : 'From highest to lowest';
  static String get filterClear => _es ? 'Limpiar' : 'Clear';
  static String get filterApply => _es ? 'Aplicar filtros' : 'Apply filters';

  // 4. Favoritos
  static String get favoritesTitle => _es ? 'Favoritos' : 'Favorites';
  static String get favoritesEmptyTitle => _es ? 'Sin favoritos aún' : 'No favorites yet';
  static String get favoritesEmptySubtitle =>
      _es ? 'Toca el corazón en cualquier tarjeta para guardarlo aquí.' : 'Tap the heart on any card to save it here.';

  // 5. Trivia
  static String get triviaTitle => 'Trivia';
  static String get triviaHeroTitle => _es ? '¿Quién es este Pokémon?' : "Who's that Pokémon?";
  static String get triviaHeroSubtitle =>
      _es ? 'Adivina por la silueta antes de que se acabe el tiempo.' : 'Guess from the silhouette before time runs out.';
  static String get triviaPlay => _es ? 'Jugar' : 'Play';
  static String get triviaGameConfig => _es ? 'Configuración de la Partida' : 'Game Settings';
  static String triviaChallengesCount(int count) => _es ? 'Cantidad de Retos: $count preguntas' : 'Challenges: $count questions';
  static String triviaTimePerPokemon(int sec) => _es ? 'Tiempo por Pokémon: $sec segundos' : 'Time per Pokémon: $sec seconds';
  static String get triviaBestScore => _es ? 'Mejor puntuación' : 'Best score';
  static String get triviaGamesPlayed => _es ? 'Partidas' : 'Games played';
  static String get triviaLocalRanking => _es ? 'Ranking local' : 'Local ranking';
  static String get triviaNoRanking => _es ? 'Juega tu primera partida para aparecer aquí.' : 'Play your first game to show up here.';
  static String triviaRoundProgress(int current, int total) => _es ? 'Reto $current de $total' : 'Challenge $current of $total';
  static String triviaHitsCount(int hits) => _es ? 'Aciertos: $hits' : 'Hits: $hits';
  static String triviaPlayedCount(int total) => _es ? 'Jugadas: $total' : 'Played: $total';

  // 6. Ajustes
  static String get settingsTitle => _es ? 'Ajustes' : 'Settings';
  static String get settingsAppearance => _es ? 'Apariencia' : 'Appearance';
  static String get settingsTheme => _es ? 'Tema' : 'Theme';
  static String get settingsThemeLight => _es ? 'Claro' : 'Light';
  static String get settingsThemeDark => _es ? 'Oscuro' : 'Dark';
  static String get settingsLanguage => _es ? 'Idioma' : 'Language';
  static String get settingsOfflineData => _es ? 'Datos sin conexión' : 'Offline data';
  static String get settingsLastSync => _es ? 'Última sincronización' : 'Last sync';
  static String get settingsNever => _es ? 'Nunca' : 'Never';
  static String get settingsSavedPokemons => _es ? 'Pokémon guardados' : 'Saved Pokémon';
  static String get settingsSyncNow => _es ? 'Sincronizar ahora' : 'Sync now';
}

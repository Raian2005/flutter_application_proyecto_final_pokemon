import 'package:flutter/widgets.dart';

class TriviaStrings {
  const TriviaStrings._(this._es);

  factory TriviaStrings.of(BuildContext context) =>
      TriviaStrings._(Localizations.localeOf(context).languageCode != 'en');

  final bool _es;

  String get tab => _es ? 'Trivia' : 'Trivia';
  String get title => _es ? '¿Quién es este Pokémon?' : "Who's that Pokémon?";
  String get subtitle => _es
      ? 'Adivina por la silueta antes de que se acabe el tiempo.'
      : 'Guess from the silhouette before time runs out.';
  String get play => _es ? 'Jugar' : 'Play';
  String get playAgain => _es ? 'Jugar de nuevo' : 'Play again';
  String get back => _es ? 'Volver' : 'Back';
  String get next => _es ? 'Siguiente' : 'Next';
  String get quit => _es ? 'Salir de la partida' : 'Quit game';
  String get bestScore => _es ? 'Mejor puntuación' : 'Best score';
  String get gamesPlayed => _es ? 'Partidas' : 'Games';
  String get achievements => _es ? 'Logros' : 'Achievements';
  String get ranking => _es ? 'Ranking local' : 'Local ranking';
  String get score => _es ? 'Puntos' : 'Score';
  String get streak => _es ? 'Racha' : 'Streak';
  String get correct => _es ? '¡Correcto!' : 'Correct!';
  String get wrong => _es ? 'Incorrecto' : 'Wrong';
  String get timeUp => _es ? 'Se acabó el tiempo' : "Time's up";
  String get itWas => _es ? 'Era' : 'It was';
  String get results => _es ? 'Resultado' : 'Results';
  String get newRecord => _es ? '¡Nuevo récord!' : 'New record!';
  String get unlocked => _es ? 'Logro desbloqueado' : 'Achievement unlocked';
  String get locked => _es ? 'Bloqueado' : 'Locked';
  String get noRanking => _es
      ? 'Juega tu primera partida para aparecer aquí.'
      : 'Play your first game to show up here.';
  String get notEnoughTitle =>
      _es ? 'Faltan Pokémon para jugar' : 'Not enough Pokémon to play';
  String notEnoughMessage(int have, int need) => _es
      ? 'Tienes $have Pokémon guardados y la trivia necesita al menos $need. '
          'Conéctate o explora el catálogo para descargar más.'
      : 'You have $have Pokémon saved and trivia needs at least $need. '
          'Go online or browse the catalog to download more.';
  String round(int r, int total) => _es ? 'Ronda $r de $total' : 'Round $r of $total';
  String secondsLeft(int s) => _es ? '$s segundos restantes' : '$s seconds left';
  String correctOf(int c, int t) => _es ? '$c de $t aciertos' : '$c of $t correct';
}

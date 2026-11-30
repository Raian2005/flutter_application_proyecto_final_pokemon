import 'package:flutter_application_proyecto_final_pokemon/features/trivia/domain/entities/TriviaQuestion.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/domain/entities/TriviaScore.dart';

abstract interface class TriviaRepository {
  Future<TriviaQuestion> generateQuestion();
  Future<void> saveScore(TriviaScore score);
  Future<List<TriviaScore>> getTopScores();
}

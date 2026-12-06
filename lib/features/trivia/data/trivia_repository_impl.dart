import 'dart:math';
import 'package:sqflite/sqflite.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/database/databaseHelper.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonLocalDataSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/domain/entities/TriviaQuestion.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/domain/entities/TriviaScore.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/domain/trivia_repository.dart';

class TriviaRepositoryImpl implements TriviaRepository {
  TriviaRepositoryImpl({
    required this.localDataSource,
    required this.dbHelper,
  });

  final PokemonLocalDataSource localDataSource;
  final DatabaseHelper dbHelper;
  final Random _random = Random();

  @override
  Future<TriviaQuestion> generateQuestion() async {
    final allDtos = await localDataSource.getCachePokemons();
    if (allDtos.length < 4) {
      throw StateError('Necesitas al menos 4 Pokémon en la base de datos local para jugar a la Trivia.');
    }

    // Convertimos DTOs a Entidades de Dominio que tengan imagen
    final allPokemons = allDtos
        .map((d) => d.toDomain())
        .where((p) => p.arte.isNotEmpty || p.sprite.isNotEmpty)
        .toList();

    if (allPokemons.length < 4) {
      throw StateError('No hay suficientes imágenes de Pokémon guardadas para la Trivia.');
    }

    // 1. Elegimos 1 Pokémon correcto al azar
    final correctIndex = _random.nextInt(allPokemons.length);
    final correctPokemon = allPokemons[correctIndex];

    // 2. Elegimos 3 opciones falsas distintas al azar
    final optionsSet = <String>{correctPokemon.name};
    while (optionsSet.length < 4) {
      final randomIndex = _random.nextInt(allPokemons.length);
      optionsSet.add(allPokemons[randomIndex].name);
    }

    // 3. Mezclamos las 4 opciones aleatoriamente
    final optionsList = optionsSet.toList()..shuffle(_random);

    return TriviaQuestion(
      pokemonId: correctPokemon.id,
      pokemonName: correctPokemon.name,
      imageUrl: correctPokemon.arte.isNotEmpty ? correctPokemon.arte : correctPokemon.sprite,
      options: optionsList,
      correctAnswer: correctPokemon.name,
    );
  }

  @override
  Future<void> saveScore(TriviaScore score) async {
    final db = await dbHelper.database;
    await db.insert(
      'trivia_score',
      {
        'score': score.score,
        'total_question': score.totalQuestions,
        'date': score.date.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<TriviaScore>> getTopScores() async {
    final db = await dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'trivia_score',
      orderBy: 'score DESC, date DESC',
      limit: 10,
    );

    return maps.map((map) {
      return TriviaScore(
        id: map['id'] as int? ?? 0,
        score: map['score'] as int? ?? 0,
        totalQuestions: map['total_question'] as int? ?? 0,
        date: DateTime.tryParse(map['date'].toString()) ?? DateTime.now(),
      );
    }).toList();
  }
}

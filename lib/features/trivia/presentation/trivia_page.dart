import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/database/databaseHelper.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_dimens.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_text.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_theme.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_language_service.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_localizations.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonLocalDataSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/data/trivia_repository_impl.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/domain/entities/TriviaQuestion.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/domain/entities/TriviaScore.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/domain/trivia_repository.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/presentation/models/trivia_view_data.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/presentation/widgets/ranking_tile.dart';

class TriviaPage extends StatefulWidget {
  const TriviaPage({super.key});

  @override
  State<TriviaPage> createState() => _TriviaPageState();
}

class _TriviaPageState extends State<TriviaPage> {
  late final TriviaRepository _triviaRepository;

  bool _isPlaying = false; // false = Lobby View | true = Game View
  int _bestScore = 0;
  int _gamesPlayed = 0;
  List<RankingEntryData> _ranking = [];
  String? _teaserImageUrl;

  // ⚙️ Opciones personalizables por el usuario
  int _selectedTimeSeconds = 15;   // Opciones: 5s, 10s, 15s, 20s, 30s
  int _selectedTotalQuestions = 10; // Opciones: 10, 15, 20, 25, 30

  static const List<int> _timeOptions = [5, 10, 15, 20, 30];
  static const List<int> _questionOptions = [10, 15, 20, 25, 30];

  // Estado de la partida
  TriviaQuestion? _currentQuestion;
  bool _isLoadingQuestion = true;
  bool _isRevealed = false;
  String? _selectedOption;

  int _roundScore = 0;
  int _currentQuestionNumber = 0; // 1 a _selectedTotalQuestions
  int _secondsLeft = 15;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final dbHelper = DatabaseHelper.instance;
    _triviaRepository = TriviaRepositoryImpl(
      localDataSource: PokemonLocalDataSource(dbHelper),
      dbHelper: dbHelper,
    );
    _loadLobbyData();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadLobbyData() async {
    final localDs = PokemonLocalDataSource(DatabaseHelper.instance);
    final cachedPokemons = await localDs.getCachePokemons();

    if (cachedPokemons.isNotEmpty) {
      final sample = cachedPokemons
          .map((dto) => dto.toDomain())
          .where((p) => p.arte.isNotEmpty)
          .toList();
      if (sample.isNotEmpty) {
        _teaserImageUrl = sample.first.arte;
      }
    }

    final topScores = await _triviaRepository.getTopScores();
    _ranking = topScores.map((s) {
      return RankingEntryData(
        score: s.score,
        total: s.totalQuestions,
        date: s.date,
      );
    }).toList();

    _gamesPlayed = topScores.length;
    _bestScore = topScores.isNotEmpty
        ? topScores.map((s) => s.score * 100).reduce((a, b) => a > b ? a : b)
        : 0;

    if (mounted) {
      setState(() {});
    }
  }

  void _startNewGame() {
    setState(() {
      _isPlaying = true;
      _roundScore = 0;
      _currentQuestionNumber = 0;
    });
    _loadNextQuestion();
  }

  void _quitGame() async {
    _timer?.cancel();
    if (_currentQuestionNumber > 0) {
      await _triviaRepository.saveScore(
        TriviaScore(
          score: _roundScore,
          totalQuestions: _currentQuestionNumber,
          date: DateTime.now(),
        ),
      );
    }
    setState(() {
      _isPlaying = false;
    });
    await _loadLobbyData();
  }

  Future<void> _loadNextQuestion() async {
    _timer?.cancel();

    if (_currentQuestionNumber >= _selectedTotalQuestions) {
      await _finishRound();
      return;
    }

    setState(() {
      _currentQuestionNumber++;
      _isLoadingQuestion = true;
      _isRevealed = false;
      _selectedOption = null;
      _secondsLeft = _selectedTimeSeconds;
    });

    try {
      final question = await _triviaRepository.generateQuestion();
      setState(() {
        _currentQuestion = question;
        _isLoadingQuestion = false;
      });
      _startTimer();
    } catch (e) {
      setState(() {
        _isLoadingQuestion = false;
      });
    }
  }

  Future<void> _finishRound() async {
    _timer?.cancel();
    await _triviaRepository.saveScore(
      TriviaScore(
        score: _roundScore,
        totalQuestions: _selectedTotalQuestions,
        date: DateTime.now(),
      ),
    );

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final pts = _roundScore * 100;
        final isNewRecord = pts > _bestScore;

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Icon(
                isNewRecord ? Icons.emoji_events_rounded : Icons.check_circle_rounded,
                color: isNewRecord ? const Color(0xFFFFB300) : const Color(0xFF4CAF50),
                size: 28,
              ),
              const SizedBox(width: 8),
              Text(isNewRecord ? (AppLanguageService.instance.isSpanish ? '¡Nuevo Récord!' : 'New Record!') : (AppLanguageService.instance.isSpanish ? 'Partida Finalizada' : 'Game Finished')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$_roundScore / $_selectedTotalQuestions',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Score: $pts pts',
                style: const TextStyle(fontSize: 16, color: Color(0xFFE53935), fontWeight: FontWeight.bold),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                _quitGame();
              },
              child: Text(AppLanguageService.instance.isSpanish ? 'Volver al Lobby' : 'Back to Lobby', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft > 1) {
        setState(() {
          _secondsLeft--;
        });
      } else {
        timer.cancel();
        _onTimeOut();
      }
    });
  }

  void _onTimeOut() {
    if (_isRevealed) return;
    setState(() {
      _secondsLeft = 0;
      _isRevealed = true;
    });
  }

  void _onOptionSelected(String option) {
    if (_isRevealed || _currentQuestion == null) return;
    _timer?.cancel();

    final isRight = option.toLowerCase() == _currentQuestion!.correctAnswer.toLowerCase();

    setState(() {
      _selectedOption = option;
      _isRevealed = true;
      if (isRight) {
        _roundScore++;
      }
    });
  }

  String _formatName(String name) {
    if (name.isEmpty) return '';
    return name[0].toUpperCase() + name.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLanguageService.instance.languageNotifier,
      builder: (context, lang, _) {
        if (!_isPlaying) {
          return _buildLobbyView(context);
        } else {
          return _buildGameView(context);
        }
      },
    );
  }

  // 🏛️ VISTA LOBBY
  Widget _buildLobbyView(BuildContext context) {
    final theme = Theme.of(context);
    final t = PokedexTheme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Gap.page, Gap.l, Gap.page, Gap.xxl),
          children: [
            Text(AppTr.triviaTitle, style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: Gap.l),

            _HeroPlayCard(
              teaserImageUrl: _teaserImageUrl,
              onPlay: _startNewGame,
            ),
            const SizedBox(height: Gap.m),

            // ⚙️ PANEL DE CONFIGURACIÓN
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.tune_rounded, size: 20, color: Colors.black87),
                      const SizedBox(width: 8),
                      Text(AppTr.triviaGameConfig, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 1. Selector de Cantidad de Retos
                  Text(AppTr.triviaChallengesCount(_selectedTotalQuestions), style: TextStyle(fontSize: 13, color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _questionOptions.map((q) {
                      final selected = q == _selectedTotalQuestions;
                      return ChoiceChip(
                        label: Text('$q'),
                        selected: selected,
                        selectedColor: const Color(0xFFE53935),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (_) => setState(() => _selectedTotalQuestions = q),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),

                  // 2. Selector de Tiempo por Pregunta
                  Text(AppTr.triviaTimePerPokemon(_selectedTimeSeconds), style: TextStyle(fontSize: 13, color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _timeOptions.map((sec) {
                      final selected = sec == _selectedTimeSeconds;
                      return ChoiceChip(
                        label: Text('${sec}s'),
                        selected: selected,
                        selectedColor: const Color(0xFF15151A),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (_) => setState(() => _selectedTimeSeconds = sec),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: Gap.m),

            Row(
              children: [
                Expanded(child: _StatTile(label: AppTr.triviaBestScore, value: '$_bestScore')),
                const SizedBox(width: Gap.s),
                Expanded(child: _StatTile(label: AppTr.triviaGamesPlayed, value: '$_gamesPlayed')),
              ],
            ),
            const SizedBox(height: Gap.xl),

            Text(AppTr.triviaLocalRanking, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: Gap.s),
            _ranking.isEmpty
                ? Text(
                    AppTr.triviaNoRanking,
                    style: theme.textTheme.bodyMedium?.copyWith(color: t.inkMuted),
                  )
                : Column(
                    children: [
                      for (final (i, e) in _ranking.take(5).indexed)
                        RankingTile(position: i + 1, entry: e),
                    ],
                  ),
          ],
        ),
      ),
    );
  }

  // 🎮 VISTA DE JUEGO
  Widget _buildGameView(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      appBar: AppBar(
        title: Text(AppTr.triviaRoundProgress(_currentQuestionNumber, _selectedTotalQuestions), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.black87),
          onPressed: _quitGame,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.timer_outlined, size: 20, color: Colors.black87),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _secondsLeft / _selectedTimeSeconds,
                        backgroundColor: Colors.grey.shade300,
                        color: _secondsLeft > 3 ? const Color(0xFF15151A) : Colors.red,
                        minHeight: 8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('${_secondsLeft}s', style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),

              const SizedBox(height: 16),

              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Center(
                    child: _isLoadingQuestion
                        ? const CircularProgressIndicator()
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ColorFiltered(
                                colorFilter: ColorFilter.mode(
                                  _isRevealed ? Colors.transparent : Colors.black,
                                  _isRevealed ? BlendMode.dst : BlendMode.srcIn,
                                ),
                                child: CachedNetworkImage(
                                  imageUrl: _currentQuestion!.imageUrl,
                                  height: 190,
                                  fit: BoxFit.contain,
                                  placeholder: (context, url) => const SizedBox(
                                    height: 190,
                                    child: Center(child: CircularProgressIndicator()),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                AppTr.triviaHeroTitle,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              if (!_isLoadingQuestion && _currentQuestion != null)
                Column(
                  children: [
                    for (final option in _currentQuestion!.options) ...[
                      _GameOptionButton(
                        label: _formatName(option),
                        isRevealed: _isRevealed,
                        isSelected: _selectedOption == option,
                        isCorrectAnswer: option.toLowerCase() == _currentQuestion!.correctAnswer.toLowerCase(),
                        onPressed: () => _onOptionSelected(option),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),

              const SizedBox(height: 8),

              if (_isRevealed)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                    onPressed: _loadNextQuestion,
                    child: Text(
                      _currentQuestionNumber >= _selectedTotalQuestions
                          ? (AppLanguageService.instance.isSpanish ? 'Ver Resultado Final ➔' : 'See Final Result ➔')
                          : (AppLanguageService.instance.isSpanish ? 'Siguiente Pokémon ➔' : 'Next Pokémon ➔'),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPlayCard extends StatelessWidget {
  const _HeroPlayCard({required this.onPlay, this.teaserImageUrl});

  final VoidCallback onPlay;
  final String? teaserImageUrl;

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF15151A);
    const fg = Color(0xFFF3F2EF);

    return Container(
      padding: const EdgeInsets.all(Gap.xl),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppTr.triviaHeroTitle,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: fg),
                ),
                const SizedBox(height: Gap.s),
                Text(
                  AppTr.triviaHeroSubtitle,
                  style: TextStyle(fontSize: 13, color: fg.withValues(alpha: 0.7)),
                ),
                const SizedBox(height: Gap.l),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE53935),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: onPlay,
                  icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                  label: Text(AppTr.triviaPlay, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          if (teaserImageUrl != null)
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red.withValues(alpha: 0.22),
              ),
              child: Center(
                child: ColorFiltered(
                  colorFilter: const ColorFilter.mode(Colors.black, BlendMode.srcIn),
                  child: CachedNetworkImage(
                    imageUrl: teaserImageUrl!,
                    height: 80,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = PokedexTheme.of(context);

    return Container(
      padding: const EdgeInsets.all(Gap.l),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelSmall?.copyWith(color: t.inkMuted)),
          const SizedBox(height: Gap.xs),
          Text(value, style: AppText.mono(fontSize: 26, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface)),
        ],
      ),
    );
  }
}

class _GameOptionButton extends StatelessWidget {
  const _GameOptionButton({
    required this.label,
    required this.isRevealed,
    required this.isSelected,
    required this.isCorrectAnswer,
    required this.onPressed,
  });

  final String label;
  final bool isRevealed;
  final bool isSelected;
  final bool isCorrectAnswer;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    Color bgColor = Colors.white;
    Color borderColor = Colors.grey.shade300;
    Color textColor = Colors.black87;

    if (isRevealed) {
      if (isCorrectAnswer) {
        bgColor = const Color(0xFFE8F5E9);
        borderColor = const Color(0xFF4CAF50);
        textColor = const Color(0xFF2E7D32);
      } else if (isSelected) {
        bgColor = const Color(0xFFFFEBEE);
        borderColor = const Color(0xFFEF5350);
        textColor = const Color(0xFFC62828);
      }
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor,
          width: isRevealed && (isCorrectAnswer || isSelected) ? 2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isRevealed ? null : onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Text(
              label,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:math';

import 'package:material_ui/material_ui.dart';

enum BlindfoldDifficulty {
  easy('Easy', 6),
  medium('Medium', 10),
  hard('Hard', 14);

  const BlindfoldDifficulty(this.label, this.length);

  final String label;
  final int length;
}

class BlindfoldScreen extends StatefulWidget {
  const BlindfoldScreen({super.key});

  @override
  State<BlindfoldScreen> createState() => _BlindfoldScreenState();
}

class _BlindfoldScreenState extends State<BlindfoldScreen> {
  static const _background = Color(0xFF10141D);
  static const _surface = Color(0xFF1A2130);
  static const _accent = Color(0xFFBBFB58);
  static const _ice = Color(0xFFE4F2FF);
  static const _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWX';

  final _random = Random();
  final _answer = TextEditingController();

  BlindfoldDifficulty _difficulty = BlindfoldDifficulty.easy;
  late String _letters = _generate(_difficulty);
  bool _revealed = true;
  String? _result;

  String _generate(BlindfoldDifficulty difficulty) {
    final letters = _alphabet.split('')..shuffle(_random);
    return letters.take(difficulty.length).join();
  }

  void _newExercise(BlindfoldDifficulty difficulty) {
    setState(() {
      _difficulty = difficulty;
      _letters = _generate(difficulty);
      _answer.clear();
      _revealed = true;
      _result = null;
    });
  }

  void _checkAnswer() {
    final answer = _answer.text.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (answer.isEmpty) return;

    setState(() {
      _result = answer == _letters
          ? 'Correct! You recalled all ${_difficulty.length} letters.'
          : 'The sequence was ${_letters.split('').join(' ')}.';
    });
  }

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inherited = Theme.of(context);
    final dark = inherited.brightness == Brightness.dark
        ? inherited
        : ThemeData.dark(useMaterial3: true);
    final screen = Theme(
      data: dark.copyWith(
        scaffoldBackgroundColor: _background,
        colorScheme: dark.colorScheme.copyWith(
          primary: _accent,
          onPrimary: _background,
          surface: _surface,
          onSurface: _ice,
        ),
      ),
      child: Builder(builder: _buildScreen),
    );

    if (Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) !=
        null) {
      return screen;
    }

    return Localizations(
      locale: const Locale('en'),
      delegates: const [
        DefaultWidgetsLocalizations.delegate,
        DefaultMaterialLocalizations.delegate,
      ],
      child: screen,
    );
  }

  Widget _buildScreen(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _ice,
        title: const Text('Blindfold Mode'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            color: _surface,
            child: Stack(
              alignment: AlignmentDirectional.centerEnd,
              children: [
                const PositionedDirectional(
                  end: 14,
                  child: Icon(
                    Icons.visibility_off_outlined,
                    size: 52,
                    color: Color(0x557AB6FF),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 78, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Memory drill', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text('Memorize ${_difficulty.length} letters in order.'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final level in BlindfoldDifficulty.values)
                ChoiceChip(
                  label: Text(level.label),
                  selected: level == _difficulty,
                  selectedColor: _accent,
                  checkmarkColor: _background,
                  labelStyle: TextStyle(
                    color: level == _difficulty ? _background : _ice,
                  ),
                  onSelected: (selected) {
                    if (selected) _newExercise(level);
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_revealed) ...[
            Card(
              color: _surface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _letters.split('').join(' '),
                  key: const ValueKey('blindfold-sequence'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => setState(() => _revealed = false),
              child: const Text('Hide letters'),
            ),
          ] else ...[
            TextField(
              controller: _answer,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Enter the sequence',
                filled: true,
                fillColor: _surface,
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _checkAnswer(),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _checkAnswer,
              child: const Text('Check answer'),
            ),
          ],
          if (_result case final result?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(result),
            ),
          TextButton(
            onPressed: () => _newExercise(_difficulty),
            child: const Text('New exercise'),
          ),
        ],
      ),
    );
  }
}
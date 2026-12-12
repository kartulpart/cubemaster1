import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cuber/cuber.dart' deferred as solver;
import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const CubeMasterApp());

class CubeMasterApp extends StatelessWidget {
  const CubeMasterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CubeMaster',
      debugShowCheckedModeBanner: false,
      theme: CubeTheme.dark,
      home: const HomeScreen(),
    );
  }
}

enum CubeFeature {
  timer(
    'Timer',
    'Time your solves',
    Icons.timer_outlined,
    'Measure a solve and save the result to your history.',
  ),
  battle(
    'Battle Royale',
    'Race another solver',
    Icons.emoji_events_outlined,
    'Solve the same scramble in a local or online race.',
  ),
  scramble(
    'Scramble Generator',
    'Mix up your next solve',
    Icons.shuffle,
    'Generate practice scrambles at three difficulty levels.',
  ),
  statistics(
    'Statistics',
    'See your progress',
    Icons.show_chart,
    'Track your personal best, Ao5, Ao12, and progress over time.',
  ),
  learning(
    'Learning Mode',
    'Learn to solve',
    Icons.school_outlined,
    'Learn the beginner method and work your way up to CFOP.',
  ),
  blindfold(
    'Blindfold Mode',
    'Practice memorization',
    Icons.visibility_off_outlined,
    'Practice memorization and learn blindfold solving.',
  ),
  finder(
    'Cube Finder',
    'Find your next cube',
    Icons.search,
    'Get recommendations based on your solve history, budget, and preferences.',
  );

  const CubeFeature(this.title, this.subtitle, this.icon, this.description);

  final String title;
  final String subtitle;
  final IconData icon;
  final String description;
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, CubeFeature feature) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => switch (feature) {
          CubeFeature.timer => const TimerScreen(),
          CubeFeature.scramble => const ScrambleScreen(),
          CubeFeature.statistics => const StatisticsScreen(),
          CubeFeature.finder => const CubeFinderScreen(),
          CubeFeature.learning => const LearningScreen(),
          CubeFeature.battle => const BattleRoyaleScreen(),
          CubeFeature.blindfold => const BlindfoldScreen(),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      CubeLogo(size: 36),
                      SizedBox(width: 10),
                      Expanded(child: ArcadeTitle('CubeMaster', size: 36)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _PracticePanel(
                    onStart: () => _open(context, CubeFeature.timer),
                  ),
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const gap = 12.0;
                      final scale =
                          MediaQuery.textScalerOf(context).scale(14) / 14;
                      final columns = constraints.maxWidth >= 530 * scale
                          ? 2
                          : 1;
                      final width =
                          (constraints.maxWidth - gap * (columns - 1)) /
                          columns;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final feature in CubeFeature.values)
                            SizedBox(
                              width: width,
                              child: ArcadeCard(
                                title: feature.title,
                                subtitle: feature.subtitle,
                                icon: feature.icon,
                                color: _featureColor(feature),
                                onTap: () => _open(context, feature),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PracticePanel extends StatelessWidget {
  const _PracticePanel({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(21),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFF293F66), CubeTheme.surface],
      ),
      border: Border.all(color: CubeTheme.border),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Expanded(child: ArcadeTitle('Learn. Solve. Improve.', size: 33)),
            SizedBox(width: 10),
            CubeLogo(size: 54),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: onStart, child: const Text('Open timer')),
      ],
    ),
  );
}

Color _featureColor(CubeFeature feature) => switch (feature) {
  CubeFeature.timer => CubeTheme.blue,
  CubeFeature.battle => CubeTheme.accent,
  CubeFeature.scramble => CubeTheme.lavender,
  CubeFeature.statistics => CubeTheme.mint,
  CubeFeature.learning => CubeTheme.blue,
  _ => CubeTheme.lavender,
};

abstract final class CubeTheme {
  static const background = Color(0xFF10141D);
  static const surface = Color(0xFF1A2130);
  static const border = Color(0xFF303B4C);
  static const ink = Color(0xFF102044);
  static const ice = Color(0xFFE4F2FF);
  static const accent = Color(0xFFBBFB58);
  static const blue = Color(0xFF7AB6FF);
  static const mint = Color(0xFF80E4C0);
  static const lavender = Color(0xFFC5AEFF);
  static const text = Color(0xFFF4F6FC);
  static const muted = Color(0xFFB5C0D4);

  static ThemeData get dark {
    final colors =
        ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
        ).copyWith(
          primary: accent,
          onPrimary: background,
          secondary: blue,
          surface: surface,
          onSurface: text,
          onSurfaceVariant: muted,
          outline: border,
        );

    return ThemeData(
      colorScheme: colors,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        margin: const EdgeInsets.only(bottom: 9),
        color: surface,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: border),
          borderRadius: BorderRadius.circular(17),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: const TextStyle(
            fontFamily: 'Lilita One',
            fontSize: 16,
            letterSpacing: .25,
          ),
          side: const BorderSide(color: blue, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 58),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: 'Lilita One',
            fontSize: 17,
            letterSpacing: .25,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

class ArcadeTitle extends StatelessWidget {
  const ArcadeTitle(
    this.label, {
    super.key,
    this.size = 27,
    this.color = CubeTheme.ice,
  });

  final String label;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'Lilita One',
      fontSize: size,
      fontWeight: FontWeight.w700,
      height: 1.02,
      letterSpacing: .45,
    );
    return Stack(
      children: [
        ExcludeSemantics(
          child: RichText(
            textScaler: MediaQuery.textScalerOf(context),
            text: TextSpan(
              text: label,
              style: style.copyWith(
                foreground: Paint()
                  ..color = CubeTheme.ink
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = size >= 48 ? 6 : 3.6
                  ..strokeJoin = StrokeJoin.round,
              ),
            ),
          ),
        ),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color, Color.lerp(color, CubeTheme.ink, .31)!],
          ).createShader(bounds),
          child: Text(label, style: style.copyWith(color: Colors.white)),
        ),
      ],
    );
  }
}

class FadedIcon extends StatelessWidget {
  const FadedIcon(this.icon, {super.key, required this.color, this.size = 88});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xEFFFFFFF), Color(0x26FFFFFF)],
      ).createShader(rect),
      child: Icon(icon, size: size, color: color.withValues(alpha: .44)),
    ),
  );
}

class ArcadeCard extends StatelessWidget {
  const ArcadeCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: CubeTheme.surface,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: color.withValues(alpha: .34), width: 1.4),
    ),
    child: Ink(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            CubeTheme.surface,
            Color.alphaBlend(color.withValues(alpha: .14), CubeTheme.surface),
          ],
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            PositionedDirectional(
              end: 9,
              bottom: -7,
              child: FadedIcon(icon, color: color),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 15, 70, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ArcadeTitle(title, size: 25),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(color: CubeTheme.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class CubeLogo extends StatelessWidget {
  const CubeLogo({
    super.key,
    required this.size,
    this.lessonStickers,
    this.topView = false,
  });

  final double size;
  final List<Color>? lessonStickers;
  final bool topView;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _CubePainter(lessonStickers, topView),
      ),
    );
  }
}

class _CubePainter extends CustomPainter {
  const _CubePainter(this.lessonStickers, this.topView);

  final List<Color>? lessonStickers;
  final bool topView;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);

    final stickers = lessonStickers;
    if (stickers != null) {
      final quiet = List.filled(9, const Color(0xFF58677E));
      _face(
        canvas,
        origin: const Offset(50, 5),
        across: const Offset(42, 22),
        down: const Offset(-42, 22),
        colors: topView ? stickers : quiet,
        grid: 3,
      );
      _face(
        canvas,
        origin: const Offset(8, 27),
        across: const Offset(42, 22),
        down: const Offset(0, 46),
        colors: topView ? quiet : stickers,
        grid: 3,
      );
      _face(
        canvas,
        origin: const Offset(50, 49),
        across: const Offset(42, -22),
        down: const Offset(0, 46),
        colors: List.filled(9, const Color(0xFF354255)),
        grid: 3,
      );
      canvas.restore();
      return;
    }

    _face(
      canvas,
      origin: const Offset(50, 5),
      across: const Offset(42, 22),
      down: const Offset(-42, 22),
      colors: const [
        Color(0xFFFFF3A0),
        Color(0xFFFFD34D),
        Color(0xFFFFE479),
        Color(0xFFF6F6DE),
      ],
    );
    _face(
      canvas,
      origin: const Offset(8, 27),
      across: const Offset(42, 22),
      down: const Offset(0, 46),
      colors: const [
        Color(0xFFFF8B4E),
        Color(0xFFFA5C53),
        Color(0xFFED4A4D),
        Color(0xFFFFA752),
      ],
    );
    _face(
      canvas,
      origin: const Offset(50, 49),
      across: const Offset(42, -22),
      down: const Offset(0, 46),
      colors: const [
        Color(0xFF71E77C),
        Color(0xFF55D9CF),
        Color(0xFF48BD6F),
        Color(0xFF56A4FB),
      ],
    );

    canvas.restore();
  }

  void _face(
    Canvas canvas, {
    required Offset origin,
    required Offset across,
    required Offset down,
    required List<Color> colors,
    int grid = 2,
  }) {
    final paint = Paint();

    // Each face is a parallelogram. Inset each sticker to leave a dark gap.
    final cell = 1 / grid;
    final inset = cell * .07;
    for (var row = 0; row < grid; row++) {
      for (var column = 0; column < grid; column++) {
        final corner =
            origin +
            across * (column * cell + inset) +
            down * (row * cell + inset);
        final width = across * (cell - 2 * inset);
        final height = down * (cell - 2 * inset);
        final sticker = Path()
          ..addPolygon([
            corner,
            corner + width,
            corner + width + height,
            corner + height,
          ], true);
        canvas.drawPath(sticker, paint..color = colors[row * grid + column]);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CubePainter oldDelegate) =>
      oldDelegate.lessonStickers != lessonStickers ||
      oldDelegate.topView != topView;
}

enum _BattleStage { mode, lobby, scramble, inspection, clocks, result }

class BattleRoyaleScreen extends StatefulWidget {
  const BattleRoyaleScreen({super.key, this.clock});

  final int Function()? clock;

  @override
  State<BattleRoyaleScreen> createState() => _BattleRoyaleScreenState();
}

class _BattleRoyaleScreenState extends State<BattleRoyaleScreen> {
  final _input = TextEditingController();
  _BattleStage _stage = _BattleStage.mode;
  BattleLink? _link;
  CubeScramble? _scramble;
  Timer? _ticker;
  Timer? _judge;
  bool _host = true;
  bool _busy = false;
  bool _connected = false;
  bool _localReady = false;
  bool _remoteReady = false;
  int _inspection = 0;
  int _round = 0;
  int _inspectAt = 0;
  int _startAt = 0;
  int _clockOffset = 0;
  int? _mine;
  int? _theirs;
  int? _winner;
  int? _winningTime;
  String? _outgoing;
  String? _status;

  bool get _online => _link != null;
  int get _now => widget.clock?.call() ?? DateTime.now().millisecondsSinceEpoch;
  int get _clock => _now + _clockOffset;
  int get _goIn => _startAt - _clock;

  void _newScramble() {
    _ticker?.cancel();
    _judge?.cancel();
    setState(() {
      ++_round;
      _scramble = CubeScramble.random();
      _stage = _BattleStage.scramble;
      _localReady = _remoteReady = false;
      _mine = _theirs = _winner = _winningTime = null;
    });
    _link?.send({
      'kind': 'scramble',
      'round': _round,
      'moves': _scramble!.moves,
    });
  }

  void _exit() {
    _ticker?.cancel();
    _judge?.cancel();
    _link?.close();
    _input.clear();
    setState(() {
      _link = null;
      _host = true;
      _connected = _busy = false;
      _clockOffset = _round = 0;
      _outgoing = _status = null;
      _stage = _BattleStage.mode;
    });
  }

  void _connectionLost() {
    if (!mounted || !_online) return;
    _exit();
    setState(() => _status = 'Connection lost. Open a new room to try again.');
  }

  void _onOpen() {
    if (!mounted || !_online) return;
    setState(() {
      _connected = true;
      _status = 'Connected. Synchronizing the round…';
    });
    if (!_host) _link!.send({'kind': 'ping', 'sent': _now});
  }

  Future<void> _setup(String action) async {
    final previous = _link;
    final link = action == 'connect'
        ? previous
        : BattleLink(_onOpen, _connectionLost, _receive);
    if (link == null) return;
    if (action != 'connect') previous?.close();

    setState(() {
      _link = link;
      _busy = true;
      _status = action == 'connect'
          ? 'Connecting…'
          : 'Generating the connection code…';
      if (action != 'connect') {
        _host = action == 'host';
        _outgoing = null;
      }
    });

    try {
      String? code;
      switch (action) {
        case 'host':
          code = await link.host();
        case 'join':
          code = await link.join(_input.text);
        default:
          await link.connect(_input.text);
      }
      if (!mounted || _link != link) return;
      setState(() {
        if (code != null) _outgoing = code;
        if (_stage == _BattleStage.lobby) {
          _status = switch (action) {
            'host' =>
              'Send the invitation to Player 2. Paste their reply below.',
            'join' => 'Send your reply to Player 1.',
            _ => 'Connecting to Player 2…',
          };
        }
      });
    } catch (_) {
      if (mounted && _link == link) {
        setState(
          () => _status =
              'Could not connect. Check the code or create a new room.',
        );
      }
    } finally {
      if (mounted && _link == link) setState(() => _busy = false);
    }
  }

  void _receive(Map<String, dynamic> data) {
    if (!mounted || !_online) return;
    final kind = data['kind'];
    if (_host && kind == 'ping' && data['sent'] is int) {
      _link!.send({
        'kind': 'pong',
        'sent': data['sent'] as int,
        'hostNow': _now,
      });
      if (_stage == _BattleStage.lobby) _newScramble();
      return;
    }
    if (!_host &&
        kind == 'pong' &&
        data['sent'] is int &&
        data['hostNow'] is int) {
      _clockOffset =
          (data['hostNow'] as int) - ((data['sent'] as int) + _now) ~/ 2;
      return;
    }

    final round = data['round'];
    if (round is! int) return;
    if (!_host && kind == 'scramble' && round > _round) {
      final moves = data['moves'];
      if (moves is! List ||
          moves.length != 20 ||
          moves.any((move) => move is! String))
        return;
      final CubeScramble scramble;
      try {
        scramble = CubeScramble.fromMoves(moves.cast<String>());
      } on FormatException {
        return;
      }
      _ticker?.cancel();
      setState(() {
        _round = round;
        _scramble = scramble;
        _stage = _BattleStage.scramble;
        _localReady = false;
        _mine = _theirs = _winner = _winningTime = null;
      });
      return;
    }
    if (round != _round) return;

    if (_host && kind == 'ready' && _stage == _BattleStage.scramble) {
      setState(() {
        _remoteReady = true;
        if (_localReady) _stage = _BattleStage.inspection;
      });
    } else if (!_host &&
        kind == 'start' &&
        _stage == _BattleStage.scramble &&
        data['inspectionAt'] is int &&
        data['startAt'] is int) {
      _runClocks(data['inspectionAt'] as int, data['startAt'] as int);
    } else if (_host &&
        kind == 'finish' &&
        _stage == _BattleStage.clocks &&
        data['time'] is int &&
        (data['time'] as int) >= 0 &&
        _theirs == null) {
      _theirs = data['time'] as int;
      _queueDecision();
    } else if (!_host &&
        kind == 'result' &&
        _stage == _BattleStage.clocks &&
        (data['winner'] == 1 || data['winner'] == 2) &&
        data['time'] is int) {
      _finish(data['winner'] as int, data['time'] as int);
    }
  }

  void _scrambled() {
    if (!_online) {
      setState(() => _stage = _BattleStage.inspection);
      return;
    }
    setState(() {
      _localReady = true;
      if (_host && _remoteReady) _stage = _BattleStage.inspection;
    });
    if (!_host) _link!.send({'kind': 'ready', 'round': _round});
  }

  void _start() {
    final inspectionAt = _clock + (_online ? 1200 : 0);
    final startAt = inspectionAt + (_inspection + 3) * 1000;
    _link?.send({
      'kind': 'start',
      'round': _round,
      'inspectionAt': inspectionAt,
      'startAt': startAt,
    });
    _runClocks(inspectionAt, startAt);
  }

  void _runClocks(int inspectionAt, int startAt) {
    _ticker?.cancel();
    setState(() {
      _inspectAt = inspectionAt;
      _startAt = startAt;
      _stage = _BattleStage.clocks;
    });
    _ticker = Timer.periodic(
      const Duration(milliseconds: 32),
      (_) => setState(() {}),
    );
  }

  void _pressed(int player) {
    if (_stage != _BattleStage.clocks || _goIn > 0) return;
    final time = -_goIn;
    if (!_online) {
      _finish(player, time);
      return;
    }
    if (player != (_host ? 1 : 2) || _mine != null) return;
    setState(() => _mine = time);
    if (_host) {
      _queueDecision();
    } else {
      _link!.send({'kind': 'finish', 'round': _round, 'time': time});
    }
  }

  void _queueDecision() {
    _judge ??= Timer(const Duration(milliseconds: 600), () {
      _judge = null;
      final mine = _mine;
      final theirs = _theirs;
      if (mine == null && theirs == null) return;
      final winner = mine != null && (theirs == null || mine <= theirs) ? 1 : 2;
      final time = winner == 1 ? mine! : theirs!;
      _link?.send({
        'kind': 'result',
        'round': _round,
        'winner': winner,
        'time': time,
      });
      _finish(winner, time);
    });
  }

  void _finish(int player, int time) {
    _ticker?.cancel();
    setState(() {
      _winner = player;
      _winningTime = time;
      _stage = _BattleStage.result;
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _judge?.cancel();
    _link?.close();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const ArcadeTitle('Battle Royale', size: 29),
      actions: [
        if (_stage != _BattleStage.mode)
          IconButton(
            onPressed: _exit,
            icon: const Icon(Icons.exit_to_app),
            tooltip: 'Leave mode',
          ),
      ],
    ),
    body: SafeArea(
      child: _stage == _BattleStage.clocks
          ? _clocks()
          : ListView(
              padding: const EdgeInsets.all(20),
              children: switch (_stage) {
                _BattleStage.mode => [
                  if (_status != null) Text(_status!),
                  ArcadeCard(
                    icon: Icons.people_outline,
                    title: 'Local',
                    subtitle: 'Two players on this device',
                    color: CubeTheme.accent,
                    onTap: _newScramble,
                  ),
                  const SizedBox(height: 12),
                  ArcadeCard(
                    icon: Icons.public,
                    title: 'Online',
                    subtitle: 'Connect two devices with an invitation code',
                    color: CubeTheme.blue,
                    onTap: () => setState(() => _stage = _BattleStage.lobby),
                  ),
                ],
                _BattleStage.lobby => _lobby(),
                _BattleStage.scramble => [
                  if (_online)
                    Text(_host ? 'You are Player 1' : 'You are Player 2'),
                  const SizedBox(height: 8),
                  const Text('Both players use this same scramble.'),
                  const SizedBox(height: 12),
                  ScrambleCard(scramble: _scramble!),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _localReady ? null : _scrambled,
                    child: const Text('SCRAMBLED'),
                  ),
                  if (_localReady)
                    const Text('Waiting for the other player or the host.'),
                ],
                _BattleStage.inspection => [
                  Text(
                    'Inspection time',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final duration in [0, 5, 10, 15])
                        ChoiceChip(
                          label: Text(duration == 0 ? 'None' : '${duration}s'),
                          selected: _inspection == duration,
                          onSelected: (selected) {
                            if (selected)
                              setState(() => _inspection = duration);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _start,
                    child: const Text('Start battle'),
                  ),
                ],
                _BattleStage.result => [
                  _WinnerCard(
                    player: _winner!,
                    time: formatSolveTime(_winningTime!),
                  ),
                  const SizedBox(height: 16),
                  if (!_online || _host)
                    FilledButton(
                      onPressed: _newScramble,
                      child: const Text('New round'),
                    ),
                  if (_online && !_host)
                    const Text('Waiting for the host to start a new round.'),
                ],
                _BattleStage.clocks => [],
              },
            ),
    ),
  );

  List<Widget> _lobby() {
    final blocked = _busy || _connected;
    return [
      const Text(
        'Player 1 creates an invitation. Player 2 pastes it, creates a reply and sends it back. Player 1 pastes that reply and taps Connect.',
      ),
      const SizedBox(height: 8),
      if (_outgoing case final code?)
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: code));
            if (mounted)
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Code copied')));
          },
          icon: const Icon(Icons.copy),
          label: Text(_host ? 'Copy invitation' : 'Copy reply'),
        ),
      const SizedBox(height: 10),
      TextField(
        controller: _input,
        minLines: 2,
        maxLines: 3,
        decoration: const InputDecoration(
          labelText: 'Paste invitation or reply',
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: blocked ? null : () => _setup('host'),
            child: const Text('Create invitation'),
          ),
          OutlinedButton(
            onPressed: blocked ? null : () => _setup('join'),
            child: const Text('Join and create reply'),
          ),
          if (_host && _outgoing != null)
            FilledButton(
              onPressed: blocked ? null : () => _setup('connect'),
              child: const Text('Connect'),
            ),
        ],
      ),
      if (_status != null)
        Padding(padding: const EdgeInsets.only(top: 12), child: Text(_status!)),
    ];
  }

  Widget _clocks() {
    final now = _clock;
    final remaining = _startAt - now;
    final inspection = remaining > 3000 && now >= _inspectAt;
    final time = now < _inspectAt
        ? 'Ready'
        : inspection
        ? '${((remaining - 3000) / 1000).ceil()}'
        : remaining > 0
        ? '${(remaining / 1000).ceil()}'
        : formatSolveTime(_mine ?? -remaining);
    return LayoutBuilder(
      builder: (context, constraints) => Flex(
        direction: constraints.maxWidth > 620 ? Axis.horizontal : Axis.vertical,
        children: [
          for (final player in [1, 2])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Material(
                  color: player == 1
                      ? const Color(0xFF1E2B36)
                      : const Color(0xFF222A4C),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(
                      color: player == 1 ? CubeTheme.mint : CubeTheme.blue,
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTapDown: (_) => _pressed(player),
                    onTap: () => _pressed(player),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ArcadeTitle('Player $player', size: 24),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                time,
                                style: const TextStyle(
                                  fontSize: 64,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              inspection
                                  ? 'Inspection'
                                  : remaining > 0
                                  ? 'Get ready'
                                  : _online && player != (_host ? 1 : 2)
                                  ? 'Opponent'
                                  : _mine != null
                                  ? 'Finish sent'
                                  : 'Tap to finish',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WinnerCard extends StatelessWidget {
  const _WinnerCard({required this.player, required this.time});

  final int player;
  final String time;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF273957), Color(0xFF243E37)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(
        color: CubeTheme.accent.withValues(alpha: .64),
        width: 1.6,
      ),
    ),
    child: Stack(
      children: [
        const PositionedDirectional(
          end: 0,
          bottom: -10,
          child: FadedIcon(
            Icons.emoji_events_outlined,
            color: CubeTheme.accent,
            size: 145,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: ArcadeTitle('WINNER', size: 62, color: CubeTheme.accent),
              ),
              const SizedBox(height: 10),
              Text(
                'Player $player wins!',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                time,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 24,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class BattleLink {
  BattleLink(this.onOpen, this.onClosed, this.onMessage);

  final VoidCallback onOpen;
  final VoidCallback onClosed;
  final void Function(Map<String, dynamic>) onMessage;
  RTCPeerConnection? _peer;
  RTCDataChannel? _channel;
  bool _closed = false;
  bool _ready = false;

  Future<RTCPeerConnection> _create() async {
    final peer = await createPeerConnection({
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
      ],
    });
    if (_closed) {
      await peer.close();
      throw StateError('The room was closed.');
    }
    _peer = peer;
    peer.onDataChannel = _attach;
    peer.onConnectionState = (state) {
      if (_closed) return;
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
          state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
        onClosed();
      }
    };
    return peer;
  }

  void _attach(RTCDataChannel channel) {
    if (_closed) {
      unawaited(channel.close());
      return;
    }
    _channel = channel;
    channel.onMessage = (message) {
      if (_closed || message.isBinary || message.text.length > 4096) return;
      try {
        final data = jsonDecode(message.text);
        if (data is Map<String, dynamic>) onMessage(data);
      } on FormatException {
        // Ignore invalid room messages.
      }
    };
    void stateChanged(RTCDataChannelState state) {
      if (_closed) return;
      if (state == RTCDataChannelState.RTCDataChannelOpen && !_ready) {
        _ready = true;
        onOpen();
      } else if (state == RTCDataChannelState.RTCDataChannelClosed) {
        _ready = false;
        onClosed();
      }
    }

    channel.onDataChannelState = stateChanged;
    if (channel.state case final state?) stateChanged(state);
  }

  Future<String> host() async {
    final peer = await _create();
    _attach(
      await peer.createDataChannel('cubemaster-battle', RTCDataChannelInit()),
    );
    return _publish(peer, await peer.createOffer());
  }

  Future<String> join(String invitation) async {
    final offer = _decode(invitation, 'offer');
    final peer = await _create();
    await peer.setRemoteDescription(offer);
    return _publish(peer, await peer.createAnswer());
  }

  Future<void> connect(String answer) async {
    final peer = _peer;
    if (peer == null) throw StateError('Create a room first.');
    await peer.setRemoteDescription(_decode(answer, 'answer'));
  }

  Future<String> _publish(
    RTCPeerConnection peer,
    RTCSessionDescription description,
  ) async {
    final done = Completer<void>();
    peer.onIceGatheringState = (state) {
      if (state == RTCIceGatheringState.RTCIceGatheringStateComplete &&
          !done.isCompleted) {
        done.complete();
      }
    };
    await peer.setLocalDescription(description);
    if (await peer.getIceGatheringState() !=
        RTCIceGatheringState.RTCIceGatheringStateComplete) {
      await done.future.timeout(const Duration(seconds: 8), onTimeout: () {});
    }
    final local = await peer.getLocalDescription();
    if (local?.sdp == null)
      throw StateError('No connection code was generated.');
    return base64UrlEncode(
      utf8.encode(jsonEncode({'sdp': local!.sdp, 'type': local.type})),
    );
  }

  static RTCSessionDescription _decode(String code, String expected) {
    final clean = code.trim().replaceAll(RegExp(r'\s+'), '');
    if (clean.length > 24000 || clean.isEmpty)
      throw const FormatException('Invalid code.');
    final data = jsonDecode(utf8.decode(base64Url.decode(clean)));
    if (data is! Map<String, dynamic> ||
        data['type'] != expected ||
        data['sdp'] is! String) {
      throw const FormatException('Invalid code.');
    }
    return RTCSessionDescription(data['sdp'] as String, expected);
  }

  void send(Map<String, Object> message) {
    final channel = _channel;
    if (_closed || !_ready || channel == null) return;
    unawaited(_send(channel, message));
  }

  Future<void> _send(
    RTCDataChannel channel,
    Map<String, Object> message,
  ) async {
    try {
      await channel.send(RTCDataChannelMessage(jsonEncode(message)));
    } catch (_) {
      if (!_closed) onClosed();
    }
  }

  void close() {
    _closed = true;
    final peer = _peer;
    if (peer != null) unawaited(peer.close());
  }
}

enum CubeSide { up, down, left, right, front, back }

typedef _Vector = ({int x, int y, int z});
typedef _Sticker = (_Vector, _Vector);

class CubeScramble {
  CubeScramble.fromMoves(
    List<String> moves, {
    Map<CubeSide, List<CubeSide>>? initialFaces,
  }) : moves = List.unmodifiable(moves) {
    for (final side in CubeSide.values) {
      for (var index = 0; index < 9; index++) {
        _stickers[(_position(side, index), _normals[side]!)] =
            initialFaces?[side]?[index] ?? side;
      }
    }

    for (final move in moves) {
      final turn = CubeTurn.parse(move);
      final normal = _normals[turn.side]!;
      final rotations = (turn.quarters + 4) % 4;
      for (var rotation = 0; rotation < rotations; rotation++) {
        final next = <_Sticker, CubeSide>{};
        for (final MapEntry(key: (position, direction), :value)
            in _stickers.entries) {
          final sticker = turn.movesLayer(_dot(position, normal))
              ? (_clockwise(position, normal), _clockwise(direction, normal))
              : (position, direction);
          next[sticker] = value;
        }
        _stickers
          ..clear()
          ..addAll(next);
      }
    }
  }

  factory CubeScramble.random({int length = 20, Random? random}) {
    final source = random ?? Random();
    final moves = <String>[];
    const suffixes = ['', "'", '2'];
    var lastAxis = -1;
    while (moves.length < length) {
      final face = source.nextInt(6);
      if (face ~/ 2 == lastAxis) continue;
      lastAxis = face ~/ 2;
      moves.add(_notation[face] + suffixes[source.nextInt(suffixes.length)]);
    }
    return CubeScramble.fromMoves(moves);
  }

  static const _notation = 'UDLRFB';
  static const _normals = {
    CubeSide.up: (x: 0, y: 1, z: 0),
    CubeSide.down: (x: 0, y: -1, z: 0),
    CubeSide.left: (x: -1, y: 0, z: 0),
    CubeSide.right: (x: 1, y: 0, z: 0),
    CubeSide.front: (x: 0, y: 0, z: 1),
    CubeSide.back: (x: 0, y: 0, z: -1),
  };

  final List<String> moves;
  final _stickers = <_Sticker, CubeSide>{};

  String get notation => moves.join(' ');

  List<CubeSide> face(CubeSide side) => [
    for (var index = 0; index < 9; index++)
      _stickers[(_position(side, index), _normals[side]!)]!,
  ];

  static _Vector _position(CubeSide side, int index) {
    final row = index ~/ 3 - 1;
    final column = index % 3 - 1;
    return switch (side) {
      CubeSide.up => (x: column, y: 1, z: row),
      CubeSide.down => (x: column, y: -1, z: -row),
      CubeSide.left => (x: -1, y: -row, z: column),
      CubeSide.right => (x: 1, y: -row, z: -column),
      CubeSide.front => (x: column, y: -row, z: 1),
      CubeSide.back => (x: -column, y: -row, z: -1),
    };
  }

  static int _dot(_Vector a, _Vector b) => a.x * b.x + a.y * b.y + a.z * b.z;

  // Keep the component along the axis and rotate the other two by -90 degrees.
  static _Vector _clockwise(_Vector v, _Vector axis) {
    final parallel = _dot(v, axis);
    return (
      x: v.y * axis.z - v.z * axis.y + parallel * axis.x,
      y: v.z * axis.x - v.x * axis.z + parallel * axis.y,
      z: v.x * axis.y - v.y * axis.x + parallel * axis.z,
    );
  }
}

/// The mask selects layers along the outward axis: back, middle, front.
class CubeTurn {
  const CubeTurn._(this.side, this.quarters, this.layerMask);

  factory CubeTurn.parse(String move) {
    final match = _movePattern.firstMatch(move);
    if (match == null) throw FormatException('Invalid 3×3 move', move);

    final symbol = match[1]!;
    final upper = symbol[0].toUpperCase();
    final index = 'UDLRFB'.indexOf(upper);
    final (side, mask) = switch (symbol) {
      'M' => (CubeSide.left, 2),
      'E' => (CubeSide.down, 2),
      'S' => (CubeSide.front, 2),
      'x' => (CubeSide.right, 7),
      'y' => (CubeSide.up, 7),
      'z' => (CubeSide.front, 7),
      _ => (
        CubeSide.values[index],
        symbol.length == 2 || symbol != upper ? 6 : 4,
      ),
    };
    final turns = match[2] == '2'
        ? 2
        : match[2] == "'"
        ? -1
        : 1;
    return CubeTurn._(side, turns, mask);
  }

  static final _movePattern = RegExp(
    r"^([UDLRFB]w|[UDLRFBudlrfbMESxyz])(2|')?$",
  );
  final CubeSide side;
  final int quarters;
  final int layerMask;

  bool movesLayer(num position) {
    final layer = position < -.5
        ? 0
        : position > .5
        ? 2
        : 1;
    return (layerMask & (1 << layer)) != 0;
  }
}

enum SolvePenalty {
  none('OK'),
  plusTwo('+2'),
  dnf('DNF');

  const SolvePenalty(this.label);
  final String label;

  static SolvePenalty forInspection(Duration elapsed) {
    if (elapsed >= const Duration(seconds: 17)) return dnf;
    if (elapsed >= const Duration(seconds: 15)) return plusTwo;
    return none;
  }
}

class SolveRecord {
  const SolveRecord({
    required this.milliseconds,
    this.penalty = SolvePenalty.none,
    this.cube = 'Unspecified',
    this.session = 'Practice',
    this.id = '',
  });

  final int milliseconds;
  final SolvePenalty penalty;
  final String cube;
  final String session;
  final String id;

  int? get officialTime => switch (penalty) {
    SolvePenalty.none => milliseconds,
    SolvePenalty.plusTwo => milliseconds + 2000,
    SolvePenalty.dnf => null,
  };

  String get label => switch (penalty) {
    SolvePenalty.none => formatSolveTime(milliseconds),
    SolvePenalty.plusTwo => '${formatSolveTime(milliseconds + 2000)} +2',
    SolvePenalty.dnf => 'DNF (${formatSolveTime(milliseconds)})',
  };

  String encode() => jsonEncode({
    'time': milliseconds,
    'penalty': penalty.name,
    'cube': cube,
    'session': session,
    'id': id,
  });

  static SolveRecord? decode(String entry) {
    final legacy = int.tryParse(entry);
    if (legacy != null) {
      return legacy < 0 ? null : SolveRecord(milliseconds: legacy);
    }
    try {
      final json = jsonDecode(entry);
      if (json is! Map || json['time'] is! int || json['time'] < 0) return null;
      return SolveRecord(
        milliseconds: json['time'] as int,
        penalty: SolvePenalty.values.firstWhere(
          (penalty) => penalty.name == json['penalty'],
          orElse: () => SolvePenalty.none,
        ),
        cube: json['cube'] as String? ?? 'Unspecified',
        session: json['session'] as String? ?? 'Practice',
        id: json['id'] as String? ?? '',
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  SolveRecord copyWith({SolvePenalty? penalty, String? cube}) => SolveRecord(
    milliseconds: milliseconds,
    penalty: penalty ?? this.penalty,
    cube: cube ?? this.cube,
    session: session,
    id: id,
  );
}

class SolveHistory {
  const SolveHistory(this.records);

  static const storageKey = 'cube_master_solves';
  static Future<void>? _pendingWrite;
  final List<SolveRecord> records;

  static Future<SolveHistory> load() async {
    final pending = _pendingWrite;
    if (pending != null) await pending;
    final preferences = await SharedPreferences.getInstance();
    return SolveHistory([
      for (final entry in preferences.getStringList(storageKey) ?? const [])
        if (SolveRecord.decode(entry) case final record?) record,
    ]);
  }

  static Future<bool> save(int milliseconds) =>
      saveRecord(SolveRecord(milliseconds: milliseconds));

  static Future<bool> saveRecord(SolveRecord record) =>
      _change((entries) => [...entries, record.encode()]);

  static Future<bool> update(SolveRecord record) => _change((entries) {
    if (record.id.isEmpty) return null;
    final index = entries.indexWhere(
      (entry) => SolveRecord.decode(entry)?.id == record.id,
    );
    if (index < 0) return null;
    return [...entries]..[index] = record.encode();
  });

  static Future<bool> _change(List<String>? Function(List<String>) change) {
    Future<bool> write() async {
      final preferences = await SharedPreferences.getInstance();
      final entries = preferences.getStringList(storageKey) ?? [];
      final updated = change(entries);
      if (updated == null) return false;
      if (await preferences.setStringList(storageKey, updated)) return true;
      // SharedPreferences also updates its in-memory cache before a write.
      await preferences.reload();
      return false;
    }

    final previous = _pendingWrite;
    final result = previous == null ? write() : previous.then((_) => write());
    late final Future<void> tail;
    void finish() {
      if (identical(_pendingWrite, tail)) _pendingWrite = null;
    }

    tail = result.then<void>(
      (_) => finish(),
      onError: (Object _, StackTrace _) => finish(),
    );
    _pendingWrite = tail;
    return result;
  }

  List<int> get times =>
      records.map((record) => record.officialTime).whereType<int>().toList();

  int? get best {
    final valid = times;
    return valid.isEmpty ? null : valid.reduce(min);
  }

  int? get mean {
    final valid = times;
    return valid.isEmpty
        ? null
        : (valid.reduce((a, b) => a + b) / valid.length).round();
  }

  int? get deviation {
    final valid = times;
    if (valid.length < 2) return null;
    final average = valid.reduce((a, b) => a + b) / valid.length;
    return sqrt(
      valid.map((time) => pow(time - average, 2)).reduce((a, b) => a + b) /
          valid.length,
    ).round();
  }

  int? averageOf(int count) {
    if (count < 3 || records.length < count) return null;
    final recent = records.skip(records.length - count);
    final valid =
        recent.map((record) => record.officialTime).whereType<int>().toList()
          ..sort();
    final dnfs = count - valid.length;
    if (dnfs >= 2) return null;
    final middle = valid.sublist(
      1,
      dnfs == 1 ? valid.length : valid.length - 1,
    );
    return (middle.reduce((a, b) => a + b) / middle.length).round();
  }

  bool averageIsDnf(int count) =>
      count >= 3 &&
      records.length >= count &&
      records
              .skip(records.length - count)
              .where((record) => record.penalty == SolvePenalty.dnf)
              .length >=
          2;
}

String formatSolveTime(int milliseconds) {
  final minutes = (milliseconds ~/ 60000).toString().padLeft(2, '0');
  final seconds = (milliseconds ~/ 1000 % 60).toString().padLeft(2, '0');
  final fraction = (milliseconds ~/ 10 % 100).toString().padLeft(2, '0');
  return '$minutes:$seconds.$fraction';
}

class ScrambleCard extends StatelessWidget {
  const ScrambleCard({super.key, required this.scramble, this.action});

  final CubeScramble scramble;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CubeTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CubeTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (action case final button?)
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Scramble',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  button,
                ],
              ),
            )
          else
            Text('Scramble', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final moves = Text(
                scramble.notation,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontFamily: 'monospace',
                  height: 1.5,
                ),
              );
              final diagram = SizedBox(
                width: constraints.maxWidth >= 280 ? 106 : 86,
                child: CubeNet(scramble: scramble),
              );

              if (constraints.maxWidth < 220 ||
                  MediaQuery.textScalerOf(context).scale(14) > 22) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [diagram, const SizedBox(height: 10), moves],
                );
              }

              return Row(
                children: [
                  diagram,
                  const SizedBox(width: 14),
                  Expanded(child: moves),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class CubeNet extends StatelessWidget {
  const CubeNet({super.key, required this.scramble});

  final CubeScramble scramble;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: 13 / 10,
      child: CustomPaint(painter: _CubeNetPainter(scramble)),
    ),
  );
}

class _CubeNetPainter extends CustomPainter {
  _CubeNetPainter(this.scramble);

  final CubeScramble scramble;

  static const _positions = {
    CubeSide.up: (1, 0),
    CubeSide.down: (1, 2),
    CubeSide.left: (0, 1),
    CubeSide.right: (2, 1),
    CubeSide.front: (1, 1),
    CubeSide.back: (3, 1),
  };

  static const _colors = {
    CubeSide.up: Color(0xFFF4F3E9),
    CubeSide.down: Color(0xFFFFCF5E),
    CubeSide.left: Color(0xFFFE915F),
    CubeSide.right: Color(0xFFF66A73),
    CubeSide.front: Color(0xFF79D993),
    CubeSide.back: Color(0xFF72A6FF),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 13;
    final paint = Paint();

    for (final MapEntry(key: side, value: (column, row))
        in _positions.entries) {
      final stickers = scramble.face(side);
      for (var index = 0; index < stickers.length; index++) {
        final x = (column * 3.25 + index % 3) * cell;
        final y = (row * 3.25 + index ~/ 3) * cell;
        final rect = Rect.fromLTWH(x, y, cell * .87, cell * .87);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(cell * .18)),
          paint..color = _colors[stickers[index]]!,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CubeNetPainter oldDelegate) =>
      scramble != oldDelegate.scramble;
}

enum ShoppingRegion {
  europe('European Union'),
  uk('United Kingdom'),
  us('United States'),
  canada('Canada'),
  australia('Australia'),
  other('Other country');

  const ShoppingRegion(this.label);

  final String label;

  static ShoppingRegion fromCountry(String code) => switch (code) {
    'GB' => uk,
    'US' => us,
    'CA' => canada,
    'AU' => australia,
    'AT' ||
    'BE' ||
    'BG' ||
    'HR' ||
    'CY' ||
    'CZ' ||
    'DK' ||
    'EE' ||
    'FI' ||
    'FR' ||
    'DE' ||
    'GR' ||
    'HU' ||
    'IE' ||
    'IT' ||
    'LV' ||
    'LT' ||
    'LU' ||
    'MT' ||
    'NL' ||
    'PL' ||
    'PT' ||
    'RO' ||
    'SK' ||
    'SI' ||
    'ES' ||
    'SE' => europe,
    _ => other,
  };
}

class _Shop {
  const _Shop(this.name, this.host, {this.usesWooCommerce = false});

  final String name;
  final String host;
  final bool usesWooCommerce;

  Uri catalog(String size) => usesWooCommerce
      ? Uri.https(host, '/wp-json/wc/store/v1/products', {
          'search': size,
          'stock_status[]': 'instock',
          'per_page': '12',
        })
      : Uri.https(host, '/search/suggest.json', {
          'q': size,
          'resources[type]': 'product',
          'resources[limit]': '10',
          'resources[options][unavailable_products]': 'hide',
        });

  Uri searchPage(String size) => usesWooCommerce
      ? Uri.https(host, '/', {'s': size, 'post_type': 'product'})
      : Uri.https(host, '/search', {'q': size, 'type': 'product'});
}

const _cuboss = _Shop('Cuboss', 'cuboss.com', usesWooCommerce: true);
const _kewbz = _Shop('KewbzUK', 'kewbz.co.uk');
const _cubicle = _Shop('TheCubicle', 'www.thecubicle.com');
const _speedCubeShop = _Shop('SpeedCubeShop', 'speedcubeshop.com');
const _cubingOutLoud = _Shop('Cubing Out Loud', 'www.cubingoutloud.com');
const _speedcubeAu = _Shop('Speedcube.com.au', 'www.speedcube.com.au');

const _shopsByRegion = {
  ShoppingRegion.europe: [_cuboss],
  ShoppingRegion.uk: [_kewbz],
  ShoppingRegion.us: [_cubicle, _speedCubeShop],
  ShoppingRegion.canada: [_cubingOutLoud],
  ShoppingRegion.australia: [_speedcubeAu],
  ShoppingRegion.other: [_cuboss, _speedCubeShop],
};

class _Product {
  const _Product(this.title, this.shop, this.link);

  final String title;
  final _Shop shop;
  final Uri link;
}

class CubeFinderScreen extends StatefulWidget {
  const CubeFinderScreen({super.key, this.client});

  final http.Client? client;

  @override
  State<CubeFinderScreen> createState() => _CubeFinderScreenState();
}

class _CubeFinderScreenState extends State<CubeFinderScreen> {
  late final http.Client _client = widget.client ?? http.Client();

  ShoppingRegion? _region;
  String _size = '3x3';
  String? _location;
  String? _status;
  bool _busy = false;
  bool _searched = false;
  List<_Product> _products = [];

  Future<void> _locate() async {
    setState(() {
      _busy = true;
      _status = 'Getting your location…';
    });

    try {
      if (!kIsWeb) {
        if (!await Geolocator.isLocationServiceEnabled()) {
          throw const _LocationIssue(
            'Turn on device location or choose a region below.',
          );
        }

        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission != LocationPermission.whileInUse &&
            permission != LocationPermission.always) {
          throw const _LocationIssue(
            'Location permission was denied. Choose a region below.',
          );
        }
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;

      final uri =
          Uri.https('api.bigdatacloud.net', '/data/reverse-geocode-client', {
            'latitude': position.latitude.toStringAsFixed(2),
            'longitude': position.longitude.toStringAsFixed(2),
            'localityLanguage': 'en',
          });
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw const _LocationIssue(
          'Could not look up your country. Choose a region below.',
        );
      }

      final address = jsonDecode(response.body) as Map<String, dynamic>;
      final countryCode = (address['countryCode'] as String?)?.trim();
      if (countryCode == null || countryCode.isEmpty) {
        throw const _LocationIssue(
          'Could not look up your country. Choose a region below.',
        );
      }

      final city = (address['city'] as String?)?.trim();
      final country = (address['countryName'] as String?)?.trim();
      final detected = [
        if (city != null && city.isNotEmpty) city,
        if (country != null && country.isNotEmpty) country else countryCode,
      ].join(', ');

      if (!mounted) return;
      final region = ShoppingRegion.fromCountry(countryCode.toUpperCase());
      setState(() {
        _region = region;
        _location = detected;
      });
      await _findProducts(region);
    } on _LocationIssue catch (issue) {
      if (mounted) setState(() => _status = issue.message);
    } catch (_) {
      if (mounted)
        setState(
          () => _status = 'Location is unavailable. Choose a region below.',
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _findProducts(ShoppingRegion region) async {
    final shops = _shopsByRegion[region]!;
    final size = _size;
    setState(() {
      _busy = true;
      _searched = false;
      _products = [];
      _status = 'Checking retailer catalogs…';
    });

    final results = await Future.wait(
      shops.map((shop) => _loadShop(shop, size)),
    );
    if (!mounted) return;

    final products = [
      for (final shopResults in results)
        if (shopResults != null) ...shopResults,
    ];
    setState(() {
      _products = products;
      _searched = true;
      _busy = false;
      _status = products.isNotEmpty
          ? 'Enter your postcode at checkout to check delivery and the total cost.'
          : results.every((result) => result == null)
          ? 'Could not load retailer catalogs. You can search the stores directly below.'
          : 'No matching products returned. You can search the stores directly below.';
    });
  }

  Future<List<_Product>?> _loadShop(_Shop shop, String size) async {
    try {
      final response = await _client
          .get(shop.catalog(size))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body);
      final items = shop.usesWooCommerce
          ? json as List<dynamic>
          : (json as Map<String, dynamic>)['resources']['results']['products']
                as List<dynamic>;

      final products = <_Product>[];
      final links = <Uri>{};
      for (final item in items.whereType<Map<String, dynamic>>()) {
        final title = item[shop.usesWooCommerce ? 'name' : 'title'] as String?;
        final path =
            item[shop.usesWooCommerce ? 'permalink' : 'url'] as String?;
        if (title == null || path == null) continue;
        final normalized = title
            .toLowerCase()
            .replaceAll('×', 'x')
            .replaceAll(RegExp(r'\s+'), '');
        if (!normalized.contains(size)) continue;

        final link = Uri.https(shop.host, '/').resolve(path);
        final allowedHost =
            link.host.replaceFirst('www.', '') ==
            shop.host.replaceFirst('www.', '');
        final productPath = shop.usesWooCommerce
            ? link.path.startsWith('/shop/') ||
                  link.path.startsWith('/product/')
            : link.path.startsWith('/products/');
        if (link.scheme != 'https' ||
            !allowedHost ||
            !productPath ||
            !links.add(link))
          continue;

        products.add(_Product(title, shop, link));
        if (products.length == 4) break;
      }
      return products;
    } catch (_) {
      return null;
    }
  }

  Future<void> _openLink(Uri url) async {
    try {
      if (await launchUrl(url)) return;
    } catch (_) {
      // The browser or device may have blocked the launch.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this store link.')),
      );
    }
  }

  @override
  void dispose() {
    if (widget.client == null) _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final region = _region;
    return Scaffold(
      appBar: AppBar(title: const Text('Cube Finder')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Use device location to find stores for your delivery region. '
            'BigDataCloud receives rounded coordinates to identify your country.',
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : _locate,
            icon: const Icon(Icons.my_location),
            label: const Text('Use my location'),
          ),
          if (_location case final location?) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('Detected: $location'),
            ),
            TextButton.icon(
              onPressed: () => _openLink(
                Uri.https('www.google.com', '/maps/search/', {
                  'api': '1',
                  'query': 'speedcube shops in $location',
                }),
              ),
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Search for local pickup on Maps'),
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<ShoppingRegion>(
            key: ValueKey(region),
            initialValue: region,
            decoration: const InputDecoration(labelText: 'Delivery region'),
            items: [
              for (final option in ShoppingRegion.values)
                DropdownMenuItem(value: option, child: Text(option.label)),
            ],
            onChanged: _busy
                ? null
                : (value) => setState(() {
                    _region = value;
                    _location = null;
                    _status = null;
                    _products = [];
                    _searched = false;
                  }),
          ),
          DropdownButtonFormField<String>(
            initialValue: _size,
            decoration: const InputDecoration(labelText: 'Cube size'),
            items: const [
              DropdownMenuItem(value: '2x2', child: Text('2×2')),
              DropdownMenuItem(value: '3x3', child: Text('3×3')),
              DropdownMenuItem(value: '4x4', child: Text('4×4')),
            ],
            onChanged: _busy
                ? null
                : (value) {
                    if (value == null) return;
                    setState(() {
                      _size = value;
                      _products = [];
                      _status = null;
                      _searched = false;
                    });
                  },
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _busy || region == null
                ? null
                : () => _findProducts(region),
            child: const Text('Find cube links'),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_status case final status?)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(status),
            ),
          for (final product in _products)
            Card(
              child: ListTile(
                title: Text(product.title),
                subtitle: Text(product.shop.name),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => _openLink(product.link),
              ),
            ),
          if (_searched && region != null)
            for (final shop in _shopsByRegion[region]!)
              TextButton.icon(
                onPressed: () => _openLink(shop.searchPage(_size)),
                icon: const Icon(Icons.open_in_new),
                label: Text('Search ${shop.name}'),
              ),
        ],
      ),
    );
  }
}

class _LocationIssue implements Exception {
  const _LocationIssue(this.message);

  final String message;
}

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
  static const _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWX';
  final _random = Random();
  final _answer = TextEditingController();

  BlindfoldDifficulty _difficulty = BlindfoldDifficulty.easy;
  late String _letters = _generate(_difficulty);
  bool _revealed = true;
  String? _result;

  String _generate(BlindfoldDifficulty difficulty) {
    final pool = _alphabet.split('')..shuffle(_random);
    return pool.take(difficulty.length).join();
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
    final entered = _answer.text.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (entered.isEmpty) return;
    setState(() {
      _result = entered == _letters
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
    final screen = Theme(
      data: inherited.brightness == Brightness.dark
          ? inherited
          : CubeTheme.dark,
      child: Builder(builder: _buildBlindfold),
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

  Widget _buildBlindfold(BuildContext context) => Scaffold(
    backgroundColor: CubeTheme.background,
    appBar: AppBar(title: const ArcadeTitle('Blindfold Mode', size: 29)),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _BlindfoldBanner(count: _difficulty.length),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final level in BlindfoldDifficulty.values)
              ChoiceChip(
                label: Text(level.label),
                selected: level == _difficulty,
                selectedColor: CubeTheme.accent,
                showCheckmark: false,
                labelStyle: TextStyle(
                  color: level == _difficulty
                      ? CubeTheme.background
                      : CubeTheme.text,
                  fontWeight: FontWeight.w800,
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
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _letters.split('').join(' '),
                key: const ValueKey('blindfold-sequence'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  letterSpacing: 4,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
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
              fillColor: CubeTheme.surface,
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
          Padding(padding: const EdgeInsets.only(top: 12), child: Text(result)),
        TextButton(
          onPressed: () => _newExercise(_difficulty),
          child: const Text('New exercise'),
        ),
      ],
    ),
  );
}

class _BlindfoldBanner extends StatelessWidget {
  const _BlindfoldBanner({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF263B59), CubeTheme.surface],
      ),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: CubeTheme.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        const PositionedDirectional(
          end: 6,
          bottom: -7,
          child: FadedIcon(
            Icons.visibility_off_outlined,
            color: CubeTheme.blue,
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 66, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ArcadeTitle('Memorize $count letters', size: 26),
              const SizedBox(height: 6),
              const Text(
                'Remember them in order.',
                style: TextStyle(color: CubeTheme.muted),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class LearningScreen extends StatelessWidget {
  const LearningScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const ArcadeTitle('Learning Mode', size: 29)),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.track_changes),
            title: const Text('Case Trainer'),
            subtitle: const Text('Practice selected OLL and PLL cases'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const CaseTrainerScreen(),
              ),
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.grid_on),
            title: const Text('Enter my cube'),
            subtitle: const Text('Enter sticker colors and see your next turn'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const EnteredCubeScreen(),
              ),
            ),
          ),
        ),
        _section(context, 'Beginner method'),
        for (final group in beginnerLessons) _groupCard(context, group),
        _section(context, 'CFOP'),
        for (final group in cfopLessons) _groupCard(context, group),
      ],
    ),
  );

  Widget _section(BuildContext context, String label) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 8, 2, 12),
    child: Text(label, style: Theme.of(context).textTheme.headlineSmall),
  );

  Widget _groupCard(BuildContext context, LessonGroup group) => Card(
    child: ListTile(
      leading: const Icon(Icons.view_in_ar_outlined),
      title: Text(group.title),
      subtitle: Text('${group.cases.length} cases'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _LessonCasesScreen(group: group),
        ),
      ),
    ),
  );
}

class _LessonCasesScreen extends StatelessWidget {
  const _LessonCasesScreen({required this.group});

  final LessonGroup group;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(group.title)),
    body: ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: group.cases.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Text(group.instruction),
          );
        }
        final lesson = group.cases[index - 1];
        return Card(
          child: ListTile(
            leading: LessonPattern(
              cube: CubeScramble.fromMoves(group.setup(lesson)),
              yellowOnly:
                  group.title.contains('OLL') || group.title == 'Yellow cross',
            ),
            title: Text(lesson.$1),
            subtitle: Text(lesson.$2),
            trailing: group.title.contains('OLL') || group.title.contains('PLL')
                ? IconButton(
                    tooltip: 'Practice again',
                    icon: const Icon(Icons.bookmark_add_outlined),
                    onPressed: () async {
                      var message = 'Added to Case Trainer';
                      try {
                        final practice = await CasePractice.load();
                        await practice.rate((
                          group: group,
                          lesson: lesson,
                        ), again: true);
                      } catch (_) {
                        message = 'Could not save this case';
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(message)));
                      }
                    },
                  )
                : const Icon(Icons.play_arrow_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CubeMovesScreen(group: group, example: lesson),
              ),
            ),
          ),
        );
      },
    ),
  );
}

typedef PracticeCase = ({LessonGroup group, LessonCase lesson});
typedef _Plan = ({Set<String> selected, Set<String> review});

final practiceCases = [
  for (final group in cfopLessons)
    if (group.title.contains('OLL') || group.title.contains('PLL'))
      for (final lesson in group.cases) (group: group, lesson: lesson),
];

String practiceCaseKey(PracticeCase item) =>
    '${item.group.title}/${item.lesson.$1}';

class CasePractice {
  CasePractice._(this._preferences, this._plan);

  static const _storageKey = 'cube_case_trainer';
  static Future<void>? _pending;
  static final _defaults = {
    for (final title in ['One-look OLL', 'One-look PLL'])
      ...practiceCases
          .where((item) => item.group.title == title)
          .take(2)
          .map(practiceCaseKey),
  };

  final SharedPreferences _preferences;
  _Plan _plan;
  Set<String> get selected => _plan.selected;
  Set<String> get review => _plan.review;

  static Future<CasePractice> load() async {
    final pending = _pending;
    if (pending != null) await pending;
    final preferences = await SharedPreferences.getInstance();
    return CasePractice._(preferences, _read(preferences));
  }

  static _Plan _read(SharedPreferences preferences) {
    final stored = preferences.getString(_storageKey);
    if (stored != null) {
      try {
        final data = jsonDecode(stored);
        if (data is Map && data['selected'] is List && data['review'] is List) {
          return (
            selected: Set.unmodifiable(
              (data['selected'] as List).whereType<String>(),
            ),
            review: Set.unmodifiable(
              (data['review'] as List).whereType<String>(),
            ),
          );
        }
      } on FormatException {
        // Fall back to the starter cases if the saved list cannot be read.
      }
    }
    return (selected: Set.unmodifiable(_defaults), review: const <String>{});
  }

  PracticeCase? next(Random random, {PracticeCase? previous}) {
    final active = practiceCases
        .where((item) => selected.contains(practiceCaseKey(item)))
        .toList();
    if (active.isEmpty) return null;
    final options = [
      for (final item in active)
        if (active.length == 1 || item != previous)
          ...List.filled(review.contains(practiceCaseKey(item)) ? 3 : 1, item),
    ];
    return options[random.nextInt(options.length)];
  }

  Future<void> setSelection(Set<String> value) =>
      _change((old) => (selected: Set.unmodifiable(value), review: old.review));

  Future<void> rate(PracticeCase item, {required bool again}) {
    final key = practiceCaseKey(item);
    return _change((old) {
      final marked = {...old.review};
      if (again) {
        marked.add(key);
      } else {
        marked.remove(key);
      }
      return (
        selected: again
            ? Set.unmodifiable({...old.selected, key})
            : old.selected,
        review: Set.unmodifiable(marked),
      );
    });
  }

  Future<void> _change(_Plan Function(_Plan) update) {
    Future<void> write() async {
      final next = update(_read(_preferences));
      final saved = await _preferences.setString(
        _storageKey,
        jsonEncode({
          'selected': next.selected.toList(),
          'review': next.review.toList(),
        }),
      );
      if (!saved) {
        await _preferences.reload();
        throw StateError('Could not save practice changes.');
      }
      _plan = next;
    }

    final previous = _pending;
    final result = previous == null ? write() : previous.then((_) => write());
    late final Future<void> tail;
    void finish() {
      if (identical(_pending, tail)) _pending = null;
    }

    tail = result.then<void>(
      (_) => finish(),
      onError: (Object _, StackTrace _) => finish(),
    );
    _pending = tail;
    return result;
  }
}

// Standard F2L, OLL and PLL sequences adapted from Cube Algs (MIT).
// https://github.com/rikuto-mikado/cube-algs/tree/2ee18c0c1f5f5090fa79c15bdb10ef4ed235844e
// See assets/licenses/CubeAlgs-MIT.txt.

typedef LessonCase = (String name, String recognition, String turns);

class LessonGroup {
  const LessonGroup({
    required this.title,
    required this.instruction,
    required this.target,
    required this.completed,
    required this.cases,
    this.startsSolved = false,
  });

  final String title;
  final String instruction;
  final String target;
  final String completed;
  final List<LessonCase> cases;
  final bool startsSolved;

  List<String> get targetMoves => target.isEmpty ? const [] : target.split(' ');

  List<String> setup(LessonCase example) => startsSolved
      ? const []
      : [
          ...targetMoves,
          ...example.$3.split(' ').reversed.map(invertLessonTurn),
        ];
}

String invertLessonTurn(String turn) => turn.endsWith('2')
    ? turn
    : turn.endsWith("'")
    ? turn.substring(0, turn.length - 1)
    : "$turn'";

const _cornerGoal = "L U L' U'";
const _crossTurns = "U' F2 R2 B2 L2";
const _daisyGoal = "L U L' U' L2 B2 R2 F2 U";
const _middleGoal = "y2 U R U' R' U' F' U F y2";
const _rightInsert = "U R U' R' U' F' U F";
const _leftInsert = "U' L' U L U F U' F'";
const _cornerMove = "R U R' U'";

const beginnerLessons = [
  LessonGroup(
    title: 'Move notation',
    startsSolved: true,
    instruction:
        '1. Keep the whole cube still. R means the right face.\n2. Look straight at that face to tell clockwise from counterclockwise.\n3. An apostrophe reverses the turn. 2 means turn the face halfway around.',
    target: '',
    completed: 'The selected turn is complete.',
    cases: [
      ('Clockwise', 'Turn the right face clockwise.', 'R'),
      ('Counterclockwise', 'Turn the right face the other way.', "R'"),
      ('Half turn', 'Turn the right face by 180°.', 'R2'),
    ],
  ),
  LessonGroup(
    title: 'White cross · Make a daisy',
    instruction:
        '1. Hold the yellow center on top.\n2. Find a piece with two stickers, one of them white. That is a white edge.\n3. Turn the top so an empty space is where the white sticker will come up. Bring the edge into that space.',
    target: _daisyGoal,
    completed:
        'All four white petals are around the yellow center. Next, match their side colors.',
    cases: [
      (
        'Bring up a petal',
        'Three petals are ready. Find the last white edge on the right, then watch the right face lift it into the empty spot.',
        'R',
      ),
    ],
  ),
  LessonGroup(
    title: 'White cross · Match and turn down',
    instruction:
        '1. Keep the yellow center on top. Pick one white petal.\n2. Turn the top until the petal’s other sticker matches the center below it.\n3. Turn that whole side halfway around. The white edge goes to the bottom. Check the match again for the next petal.',
    target: _cornerGoal,
    completed:
        'The white cross is on the bottom and all four side colors match their centers.',
    cases: [
      (
        'From daisy to white cross',
        'Watch U′ line up the side colors. In this example all four line up together. Check your own cube one petal at a time.',
        _crossTurns,
      ),
    ],
  ),
  LessonGroup(
    title: 'White corners',
    instruction:
        '1. Keep the white cross on the bottom. Pick a white corner and look at its other two colors.\n2. Find the gap between those two centers. Hold that gap at front-right and move the corner directly above it.\n3. Do R U R′ U′. Check the corner after all four moves and repeat if needed.',
    target: _cornerGoal,
    completed:
        'The front-right corner is inserted. Do the same for the other white corners.',
    cases: [
      ('White faces right', 'Do R U R′ U′ once.', _cornerMove),
      (
        'White faces up',
        'Repeat R U R′ U′ three times.',
        "$_cornerMove $_cornerMove $_cornerMove",
      ),
      (
        'White faces front',
        'Repeat R U R′ U′ five times.',
        "$_cornerMove $_cornerMove $_cornerMove $_cornerMove $_cornerMove",
      ),
    ],
  ),
  LessonGroup(
    title: 'Middle-layer edges',
    instruction:
        '1. Keep the white layer on the bottom. Find a top edge without yellow.\n2. Turn the top until the front sticker matches the center directly below it.\n3. Check the sticker facing up. If it matches the right center, pick Right. If it matches the left center, pick Left.',
    target: _middleGoal,
    completed: 'The edge is inserted. Repeat for the other middle-layer edges.',
    cases: [
      (
        'Insert to the right',
        'The top sticker matches the right center. The opening U moves the edge away from its right-hand slot before the insertion.',
        _rightInsert,
      ),
      (
        'Insert to the left',
        'The top sticker matches the left center. The opening U′ moves the edge away from its left-hand slot before the insertion.',
        _leftInsert,
      ),
    ],
  ),
  LessonGroup(
    title: "Yellow cross",
    instruction:
        "Hold yellow on top. Match the top edge pattern shown. Skip this step if the four yellow edges already face up.",
    target: "R U R' U R U2 R'",
    completed:
        "The four yellow edges face up. Continue with the yellow corners.",
    cases: [
      (
        "Horizontal line",
        "Hold the two yellow edges left and right.",
        "F R U R' U' F'",
      ),
      (
        "L shape",
        "For this algorithm, hold the yellow edges at front and right.",
        "f R U R' U' f'",
      ),
      (
        "Dot",
        "None of the four yellow edges faces up.",
        "F R U R' U' F' f R U R' U' f'",
      ),
    ],
  ),
];

const cfopLessons = [
  LessonGroup(
    title: 'F2L basics',
    instruction:
        'F2L is optional for the beginner method. Practice inserting a corner and edge as a pair into the front-right slot.',
    target: "R U R' U R U2 R'",
    completed: 'The pair is inserted. The last layer stays unfinished.',
    cases: [
      (
        'Insert a pair from the right',
        'The corner and edge are paired above the slot.',
        "R U R'",
      ),
      (
        'Insert a pair from the front',
        'The same pair is lined up on the front side.',
        "F' U' F",
      ),
    ],
  ),
  LessonGroup(
    title: "One-look OLL",
    instruction:
        "Hold yellow on top. Match the yellow top and side stickers. If the top is already all yellow, skip OLL.",
    target: "R U R' U' R' F R2 U' R' U' R U R' F'",
    completed: "The yellow face is oriented. The side pieces still need PLL.",
    cases: [
      (
        "OLL 1",
        "Match the yellow stickers to the model before turning.",
        "R U2 R2 F R F' U2 R' F R F'",
      ),
      (
        "OLL 2",
        "Match the yellow stickers to the model before turning.",
        "F R U R' U' F' f R U R' U' f'",
      ),
      (
        "OLL 3",
        "Match the yellow stickers to the model before turning.",
        "f R U R' U' f' U' F R U R' U' F'",
      ),
      (
        "OLL 4",
        "Match the yellow stickers to the model before turning.",
        "f R U R' U' f' U F R U R' U' F'",
      ),
      (
        "OLL 5",
        "Match the yellow stickers to the model before turning.",
        "r' U2 R U R' U r",
      ),
      (
        "OLL 6",
        "Match the yellow stickers to the model before turning.",
        "r U2 R' U' R U' r'",
      ),
      (
        "OLL 7",
        "Match the yellow stickers to the model before turning.",
        "r U R' U R U2 r'",
      ),
      (
        "OLL 8",
        "Match the yellow stickers to the model before turning.",
        "l' U' L U' L' U2 l",
      ),
      (
        "OLL 9",
        "Match the yellow stickers to the model before turning.",
        "R U R' U' R' F R2 U R' U' F'",
      ),
      (
        "OLL 10",
        "Match the yellow stickers to the model before turning.",
        "R U R' U R' F R F' R U2 R'",
      ),
      (
        "OLL 11",
        "Match the yellow stickers to the model before turning.",
        "r U R' U R' F R F' R U2 r'",
      ),
      (
        "OLL 12",
        "Match the yellow stickers to the model before turning.",
        "M' R' U' R U' R' U2 R U' M",
      ),
      (
        "OLL 13",
        "Match the yellow stickers to the model before turning.",
        "F U R U' R2 F' R U R U' R'",
      ),
      (
        "OLL 14",
        "Match the yellow stickers to the model before turning.",
        "R' F R U R' F' R F U' F'",
      ),
      (
        "OLL 15",
        "Match the yellow stickers to the model before turning.",
        "l' U' l L' U' L U l' U l",
      ),
      (
        "OLL 16",
        "Match the yellow stickers to the model before turning.",
        "r U r' R U R' U' r U' r'",
      ),
      (
        "OLL 17",
        "Match the yellow stickers to the model before turning.",
        "R U R' U R' F R F' U2 R' F R F'",
      ),
      (
        "OLL 18",
        "Match the yellow stickers to the model before turning.",
        "r U R' U R U2 r2 U' R U' R' U2 r",
      ),
      (
        "OLL 19",
        "Match the yellow stickers to the model before turning.",
        "M U R U R' U' M' R' F R F'",
      ),
      (
        "OLL 20",
        "Match the yellow stickers to the model before turning.",
        "r U R' U' M2 U R U' R' U' M'",
      ),
      (
        "OLL 21",
        "Match the yellow stickers to the model before turning.",
        "R U2 R' U' R U R' U' R U' R'",
      ),
      (
        "OLL 22",
        "Match the yellow stickers to the model before turning.",
        "R U2 R2 U' R2 U' R2 U2 R",
      ),
      (
        "OLL 23",
        "Match the yellow stickers to the model before turning.",
        "R2 D' R U2 R' D R U2 R",
      ),
      (
        "OLL 24",
        "Match the yellow stickers to the model before turning.",
        "r U R' U' r' F R F'",
      ),
      (
        "OLL 25",
        "Match the yellow stickers to the model before turning.",
        "F' r U R' U' r' F R",
      ),
      (
        "OLL 26",
        "Match the yellow stickers to the model before turning.",
        "R U2 R' U' R U' R'",
      ),
      (
        "OLL 27",
        "Match the yellow stickers to the model before turning.",
        "R U R' U R U2 R'",
      ),
      (
        "OLL 28",
        "Match the yellow stickers to the model before turning.",
        "r U R' U' M U R U' R'",
      ),
      (
        "OLL 29",
        "Match the yellow stickers to the model before turning.",
        "R U R' U' R U' R' F' U' F R U R'",
      ),
      (
        "OLL 30",
        "Match the yellow stickers to the model before turning.",
        "F R' F R2 U' R' U' R U R' F2",
      ),
      (
        "OLL 31",
        "Match the yellow stickers to the model before turning.",
        "R' U' F U R U' R' F' R",
      ),
      (
        "OLL 32",
        "Match the yellow stickers to the model before turning.",
        "L U F' U' L' U L F L'",
      ),
      (
        "OLL 33",
        "Match the yellow stickers to the model before turning.",
        "R U R' U' R' F R F'",
      ),
      (
        "OLL 34",
        "Match the yellow stickers to the model before turning.",
        "R U R2 U' R' F R U R U' F'",
      ),
      (
        "OLL 35",
        "Match the yellow stickers to the model before turning.",
        "R U2 R2 F R F' R U2 R'",
      ),
      (
        "OLL 36",
        "Match the yellow stickers to the model before turning.",
        "L' U' L U' L' U L U L F' L' F",
      ),
      (
        "OLL 37",
        "Match the yellow stickers to the model before turning.",
        "F R' F' R U R U' R'",
      ),
      (
        "OLL 38",
        "Match the yellow stickers to the model before turning.",
        "R U R' U R U' R' U' R' F R F'",
      ),
      (
        "OLL 39",
        "Match the yellow stickers to the model before turning.",
        "L F' L' U' L U F U' L'",
      ),
      (
        "OLL 40",
        "Match the yellow stickers to the model before turning.",
        "R' F R U R' U' F' U R",
      ),
      (
        "OLL 41",
        "Match the yellow stickers to the model before turning.",
        "R U R' U R U2 R' F R U R' U' F'",
      ),
      (
        "OLL 42",
        "Match the yellow stickers to the model before turning.",
        "R' U' R U' R' U2 R F R U R' U' F'",
      ),
      (
        "OLL 43",
        "Match the yellow stickers to the model before turning.",
        "F' U' L' U L F",
      ),
      (
        "OLL 44",
        "Match the yellow stickers to the model before turning.",
        "F U R U' R' F'",
      ),
      (
        "OLL 45",
        "Match the yellow stickers to the model before turning.",
        "F R U R' U' F'",
      ),
      (
        "OLL 46",
        "Match the yellow stickers to the model before turning.",
        "R' U' R' F R F' U R",
      ),
      (
        "OLL 47",
        "Match the yellow stickers to the model before turning.",
        "R' U' R' F R F' R' F R F' U R",
      ),
      (
        "OLL 48",
        "Match the yellow stickers to the model before turning.",
        "F R U R' U' R U R' U' F'",
      ),
      (
        "OLL 49",
        "Match the yellow stickers to the model before turning.",
        "r U' r2 U r2 U r2 U' r",
      ),
      (
        "OLL 50",
        "Match the yellow stickers to the model before turning.",
        "r' U r2 U' r2 U' r2 U r'",
      ),
      (
        "OLL 51",
        "Match the yellow stickers to the model before turning.",
        "f R U R' U' R U R' U' f'",
      ),
      (
        "OLL 52",
        "Match the yellow stickers to the model before turning.",
        "R U R' U R U' B U' B' R'",
      ),
      (
        "OLL 53",
        "Match the yellow stickers to the model before turning.",
        "l' U2 L U L' U' L U L' U l",
      ),
      (
        "OLL 54",
        "Match the yellow stickers to the model before turning.",
        "r U2 R' U' R U R' U' R U' r'",
      ),
      (
        "OLL 55",
        "Match the yellow stickers to the model before turning.",
        "R' F R U R U' R2 F' R2 U' R' U R U R'",
      ),
      (
        "OLL 56",
        "Match the yellow stickers to the model before turning.",
        "r' U' r U' R' U R U' R' U R r' U r",
      ),
      (
        "OLL 57",
        "Match the yellow stickers to the model before turning.",
        "R U R' U' M' U R U' r'",
      ),
    ],
  ),
  LessonGroup(
    title: "Two-look OLL · Edges",
    instruction:
        "This first look orients only the four yellow edges. Skip it if the yellow cross is already facing up.",
    target: "R U R' U R U2 R'",
    completed: "The yellow cross is ready. Continue to Two-look OLL · Corners.",
    cases: [
      (
        "Horizontal line",
        "Hold the two yellow edges left and right.",
        "F R U R' U' F'",
      ),
      (
        "L shape",
        "For this algorithm, hold the yellow edges at front and right.",
        "f R U R' U' f'",
      ),
      (
        "Dot",
        "None of the four yellow edges faces up.",
        "F R U R' U' F' f R U R' U' f'",
      ),
    ],
  ),
  LessonGroup(
    title: "Two-look OLL · Corners",
    instruction:
        "Start with a yellow cross. Match the corner orientations, keeping yellow on top.",
    target: "R U R' U' R' F R2 U' R' U' R U R' F'",
    completed: "The yellow face is oriented. Continue with PLL.",
    cases: [
      (
        "H",
        "Match the corner pattern before starting.",
        "R U2 R' U' R U R' U' R U' R'",
      ),
      (
        "Pi",
        "Match the corner pattern before starting.",
        "R U2 R2 U' R2 U' R2 U2 R",
      ),
      (
        "Headlights",
        "Match the corner pattern before starting.",
        "R2 D' R U2 R' D R U2 R",
      ),
      (
        "Chameleon",
        "Match the corner pattern before starting.",
        "r U R' U' r' F R F'",
      ),
      (
        "Bowtie",
        "Match the corner pattern before starting.",
        "F' r U R' U' r' F R",
      ),
      (
        "Anti-Sune",
        "Match the corner pattern before starting.",
        "R U2 R' U' R U' R'",
      ),
      ("Sune", "Match the corner pattern before starting.", "R U R' U R U2 R'"),
    ],
  ),
  LessonGroup(
    title: "One-look PLL",
    instruction:
        "Start with an all-yellow top. Match the colored side pattern and use the case algorithm. A final U, U′ or U2 may align the layer on your cube.",
    target: "",
    completed: "The last-layer pieces are in place.",
    cases: [
      (
        "Ua-Perm",
        "Match the side colors across the top row.",
        "M2 U M U2 M' U M2",
      ),
      (
        "Ub-Perm",
        "Match the side colors across the top row.",
        "M2 U' M U2 M' U' M2",
      ),
      (
        "H-Perm",
        "Match the side colors across the top row.",
        "M2 U M2 U2 M2 U M2",
      ),
      (
        "Z-Perm",
        "Match the side colors across the top row.",
        "M' U M2 U M2 U M' U2 M2",
      ),
      (
        "Aa-Perm",
        "Match the side colors across the top row.",
        "x R' U R' D2 R U' R' D2 R2 x'",
      ),
      (
        "Ab-Perm",
        "Match the side colors across the top row.",
        "x R2 D2 R U R' D2 R U' R x'",
      ),
      (
        "E-Perm",
        "Match the side colors across the top row.",
        "x' R U' R' D R U R' D' R U R' D R U' R' D' x",
      ),
      (
        "T-Perm",
        "Match the side colors across the top row.",
        "R U R' U' R' F R2 U' R' U' R U R' F'",
      ),
      (
        "F-Perm",
        "Match the side colors across the top row.",
        "R' U' F' R U R' U' R' F R2 U' R' U' R U R' U R",
      ),
      (
        "Ja-Perm",
        "Match the side colors across the top row.",
        "x R2 F R F' R U2 r' U r U2 x'",
      ),
      (
        "Jb-Perm",
        "Match the side colors across the top row.",
        "R U R' F' R U R' U' R' F R2 U' R' U'",
      ),
      (
        "Ra-Perm",
        "Match the side colors across the top row.",
        "R U' R' U' R U R D R' U' R D' R' U2 R'",
      ),
      (
        "Rb-Perm",
        "Match the side colors across the top row.",
        "R2 F R U R U' R' F' R U2 R' U2 R",
      ),
      (
        "V-Perm",
        "Match the side colors across the top row.",
        "R' U R' U' y R' F' R2 U' R' U R' F R F y'",
      ),
      (
        "Y-Perm",
        "Match the side colors across the top row.",
        "F R U' R' U' R U R' F' R U R' U' R' F R F'",
      ),
      (
        "Na-Perm",
        "Match the side colors across the top row.",
        "R U R' U R U R' F' R U R' U' R' F R2 U' R' U2 R U' R'",
      ),
      (
        "Nb-Perm",
        "Match the side colors across the top row.",
        "R' U R U' R' F' U' F R U R' F R' F' R U' R",
      ),
      (
        "Ga-Perm",
        "Match the side colors across the top row.",
        "R2 U R' U R' U' R U' R2 U' D R' U R D'",
      ),
      (
        "Gb-Perm",
        "Match the side colors across the top row.",
        "R' U' R U D' R2 U R' U R U' R U' R2 D",
      ),
      (
        "Gc-Perm",
        "Match the side colors across the top row.",
        "R2 U' R U' R U R' U R2 U D' R U' R' D",
      ),
      (
        "Gd-Perm",
        "Match the side colors across the top row.",
        "R U R' U' D R2 U' R U' R' U R' U R2 D'",
      ),
    ],
  ),
  LessonGroup(
    title: "Two-look PLL · Corners",
    instruction:
        "Start with all yellow on top. Identify whether the corners need an adjacent or a diagonal swap. Edges can still be out of place after this step.",
    target: "M2 U M2 U2 M2 U M2",
    completed: "The corners are in place. Continue to Two-look PLL · Edges.",
    cases: [
      (
        "Adjacent corner swap",
        "Match the side pattern for the T-perm example.",
        "R U R' U' R' F R2 U' R' U' R U R' F'",
      ),
      (
        "Diagonal corner swap",
        "Match the side pattern for the Y-perm example.",
        "F R U' R' U' R U R' F' R U R' U' R' F R F'",
      ),
    ],
  ),
  LessonGroup(
    title: "Two-look PLL · Edges",
    instruction:
        "The corners are already in place. Match the remaining edges. Skip this step if every piece is already aligned.",
    target: "",
    completed: "The last-layer edges are in place.",
    cases: [
      (
        "Ua-Perm",
        "Compare the side edge colors with the model.",
        "M2 U M U2 M' U M2",
      ),
      (
        "Ub-Perm",
        "Compare the side edge colors with the model.",
        "M2 U' M U2 M' U' M2",
      ),
      (
        "H-Perm",
        "Compare the side edge colors with the model.",
        "M2 U M2 U2 M2 U M2",
      ),
      (
        "Z-Perm",
        "Compare the side edge colors with the model.",
        "M' U M2 U M2 U M' U2 M2",
      ),
    ],
  ),
];

const learningCubeColors = [
  Color(0xFFFFCF5E),
  Color(0xFFF9F7EE),
  Color(0xFFFF9A5A),
  Color(0xFFF0676A),
  Color(0xFF53CB80),
  Color(0xFF639AFF),
];

class LessonPattern extends StatelessWidget {
  const LessonPattern({
    super.key,
    required this.cube,
    required this.yellowOnly,
  });

  final CubeScramble cube;
  final bool yellowOnly;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: const Size.square(42),
      painter: _PatternPainter(cube, yellowOnly),
    ),
  );
}

class _PatternPainter extends CustomPainter {
  const _PatternPainter(this.cube, this.yellowOnly);

  final CubeScramble cube;
  final bool yellowOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 5;
    final paint = Paint();

    void sticker(CubeSide color, double x, double y, double w, double h) {
      final fill = yellowOnly && color != CubeSide.up
          ? const Color(0xFF48566F)
          : learningCubeColors[color.index];
      final rect = Rect.fromLTWH(x * unit, y * unit, w * unit, h * unit);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(unit * .16)),
        paint..color = fill,
      );
    }

    final top = cube.face(CubeSide.up);
    final front = cube.face(CubeSide.front);
    final right = cube.face(CubeSide.right);
    final back = cube.face(CubeSide.back);
    final left = cube.face(CubeSide.left);
    for (var index = 0; index < 9; index++) {
      sticker(top[index], 1.0 + index % 3, 1.0 + index ~/ 3, .88, .88);
    }
    for (var index = 0; index < 3; index++) {
      sticker(back[2 - index], 1.0 + index, .38, .88, .46);
      sticker(front[index], 1.0 + index, 4.05, .88, .46);
      sticker(left[index], .38, 1.0 + index, .46, .88);
      sticker(right[2 - index], 4.05, 1.0 + index, .46, .88);
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter oldDelegate) =>
      oldDelegate.cube != cube || oldDelegate.yellowOnly != yellowOnly;
}

class CaseTrainerScreen extends StatefulWidget {
  const CaseTrainerScreen({super.key});

  @override
  State<CaseTrainerScreen> createState() => _CaseTrainerScreenState();
}

class _CaseTrainerScreenState extends State<CaseTrainerScreen> {
  final _random = Random();
  late final _loading = CasePractice.load().then((practice) {
    _current = practice.next(_random);
    return practice;
  });
  PracticeCase? _current;
  int _completed = 0;
  bool _saving = false;

  Future<void> _select(CasePractice practice) async {
    final selection = await Navigator.of(context).push<Set<String>>(
      MaterialPageRoute(
        builder: (_) => _CaseSelection(
          selected: practice.selected,
          review: practice.review,
        ),
      ),
    );
    if (!mounted || selection == null) return;
    await _save(
      () => practice.setSelection(selection),
      () => _current = practice.next(_random, previous: _current),
    );
  }

  Future<void> _rate(CasePractice practice, PracticeCase item, bool again) =>
      _save(() => practice.rate(item, again: again), () {
        if (!again) _completed++;
        _current = practice.next(_random, previous: item);
      });

  Future<void> _save(
    Future<void> Function() write,
    VoidCallback complete,
  ) async {
    setState(() => _saving = true);
    try {
      await write();
      if (mounted) setState(complete);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save practice progress.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Case Trainer')),
    body: FutureBuilder<CasePractice>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Could not load your practice cases.'),
          );
        }
        final practice = snapshot.data;
        if (practice == null)
          return const Center(child: CircularProgressIndicator());
        final item = _current;
        final reviewCount = practice.review
            .intersection(practice.selected)
            .length;
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            OutlinedButton.icon(
              onPressed: _saving ? null : () => _select(practice),
              icon: const Icon(Icons.checklist_rounded),
              label: Text('Choose cases (${practice.selected.length})'),
            ),
            const SizedBox(height: 8),
            Text('Recalled this round: $_completed · To review: $reviewCount'),
            const SizedBox(height: 14),
            if (item == null)
              const Text('Choose at least one OLL or PLL case to begin.')
            else ...[
              Text(
                item.group.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Text(
                'Recognize the pattern and try the moves from memory.',
              ),
              const SizedBox(height: 14),
              Card(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: SizedBox.square(
                      dimension: 176,
                      child: LessonPattern(
                        cube: CubeScramble.fromMoves(
                          item.group.setup(item.lesson),
                        ),
                        yellowOnly: item.group.title.contains('OLL'),
                      ),
                    ),
                  ),
                ),
              ),
              ExpansionTile(
                key: ValueKey(practiceCaseKey(item)),
                title: const Text('Set up my cube'),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                children: [
                  const Text(
                    'Start solved with yellow on top and green in front.',
                  ),
                  SelectableText(item.group.setup(item.lesson).join(' ')),
                  TextButton(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(
                          text: item.group.setup(item.lesson).join(' '),
                        ),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Setup copied')),
                        );
                      }
                    },
                    child: const Text('Copy setup'),
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: _saving
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CubeMovesScreen(
                            group: item.group,
                            example: item.lesson,
                          ),
                        ),
                      ),
                icon: const Icon(Icons.view_in_ar_outlined),
                label: const Text('Show slow 3D hint'),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: _saving
                        ? null
                        : () => _rate(practice, item, false),
                    child: const Text('Got it'),
                  ),
                  OutlinedButton(
                    onPressed: _saving
                        ? null
                        : () => _rate(practice, item, true),
                    child: const Text('Practice again'),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _CaseSelection extends StatefulWidget {
  const _CaseSelection({required this.selected, required this.review});

  final Set<String> selected;
  final Set<String> review;

  @override
  State<_CaseSelection> createState() => _CaseSelectionState();
}

class _CaseSelectionState extends State<_CaseSelection> {
  late final _selected = {...widget.selected};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final matches = practiceCases
        .where((item) => practiceCaseKey(item).toLowerCase().contains(_query))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Choose practice cases')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: 'Search name, OLL or PLL',
              ),
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: matches.isEmpty
                ? const Center(child: Text('No matching cases'))
                : ListView.builder(
                    itemCount: matches.length,
                    itemBuilder: (context, index) {
                      final item = matches[index];
                      final key = practiceCaseKey(item);
                      return CheckboxListTile(
                        title: Text(item.lesson.$1),
                        subtitle: Text(item.group.title),
                        secondary: widget.review.contains(key)
                            ? const Icon(Icons.bookmark)
                            : null,
                        value: _selected.contains(key),
                        onChanged: (selected) => setState(() {
                          if (selected == true) {
                            _selected.add(key);
                          } else {
                            _selected.remove(key);
                          }
                        }),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.all(12),
            child: FilledButton(
              onPressed: () => Navigator.pop(context, _selected),
              child: Text('Use selected (${_selected.length})'),
            ),
          ),
        ],
      ),
    );
  }
}

class CubeMovesScreen extends StatefulWidget {
  const CubeMovesScreen({
    super.key,
    required this.group,
    required this.example,
    this.initialFaces,
    this.palette = learningCubeColors,
  });

  final LessonGroup group;
  final LessonCase example;
  final Map<CubeSide, List<CubeSide>>? initialFaces;
  final List<Color> palette;

  @override
  State<CubeMovesScreen> createState() => _CubeMovesScreenState();
}

class _CubeMovesScreenState extends State<CubeMovesScreen>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final _moves = widget.example.$3.isEmpty
      ? const <String>[]
      : widget.example.$3.split(' ');
  late final _start = widget.initialFaces == null
      ? widget.group.setup(widget.example)
      : const <String>[];
  late CubeScramble _cube = _at(0);
  double _yaw = -.62;
  double _pitch = .52;
  int _step = 0;
  bool _playing = false;
  bool _turning = false;

  CubeScramble _at(int step) => CubeScramble.fromMoves([
    ..._start,
    ..._moves.take(step),
  ], initialFaces: widget.initialFaces);

  Future<void> _forward() async {
    if (_turning || _step >= _moves.length) return;
    _animation.duration = Duration(
      milliseconds: _moves[_step].endsWith('2') ? 3200 : 2200,
    );
    setState(() => _turning = true);
    try {
      await _animation.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    setState(() {
      ++_step;
      _cube = _at(_step);
      _turning = false;
    });
  }

  Future<void> _play() async {
    if (_playing || _turning) return;
    setState(() {
      if (_step == _moves.length) {
        _step = 0;
        _cube = _at(0);
      }
      _playing = true;
    });
    while (mounted && _playing && _step < _moves.length) {
      await _forward();
      if (mounted && _playing) {
        await Future<void>.delayed(const Duration(milliseconds: 850));
      }
    }
    if (mounted) setState(() => _playing = false);
  }

  void _seek(int step) {
    setState(() {
      _step = step;
      _cube = _at(step);
    });
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = _step == _moves.length;
    return Scaffold(
      appBar: AppBar(title: Text(widget.example.$1)),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: _playing || _turning || _step == 0
                    ? null
                    : () => _seek(_step - 1),
                child: const Text('Previous'),
              ),
              FilledButton(
                onPressed: _playing || _turning || done ? null : _forward,
                child: const Text('Next turn'),
              ),
              OutlinedButton(
                onPressed: _playing
                    ? () => setState(() => _playing = false)
                    : _turning || _moves.isEmpty
                    ? null
                    : _play,
                child: Text(_playing ? 'Pause' : 'Play'),
              ),
              TextButton(
                onPressed: _playing || _turning ? null : () => _seek(0),
                child: const Text('Reset'),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final description = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.group.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(widget.group.instruction),
                  const SizedBox(height: 8),
                  if (widget.example.$2.isNotEmpty) Text(widget.example.$2),
                  const SizedBox(height: 14),
                  Text(
                    done
                        ? 'Step complete'
                        : 'Move ${_step + 1} of ${_moves.length} · ${_moves[_step]}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(done ? widget.group.completed : _explain(_moves[_step])),
                ],
              );
              final view = Column(
                children: [
                  _cubeView(context),
                  const SizedBox(height: 6),
                  const Text('Drag the cube to look around.'),
                ],
              );
              if (constraints.maxWidth >= 640) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: description),
                    const SizedBox(width: 20),
                    Expanded(child: view),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [description, const SizedBox(height: 14), view],
              );
            },
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 6,
            children: [
              for (var index = 0; index < _moves.length; index++)
                Chip(
                  backgroundColor: index == _step
                      ? Theme.of(context).colorScheme.primaryContainer
                      : null,
                  label: Text(_moves[index]),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _explain(String move) {
    final turn = CubeTurn.parse(move);
    final face = turn.side.name;
    final affected = switch (turn.layerMask) {
      7 => 'the whole cube',
      6 => 'the $face face and the slice next to it',
      2 => 'the middle slice',
      _ => 'the $face face',
    };
    final direction = switch (turn.quarters) {
      2 => 'halfway around',
      -1 => 'counterclockwise',
      _ => 'clockwise',
    };
    return 'Look straight at the $face face. Turn $affected $direction.';
  }

  Widget _cubeView(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanUpdate: (event) => setState(() {
      _yaw += event.delta.dx * .014;
      _pitch = (_pitch + event.delta.dy * .014).clamp(-1.5, 1.5).toDouble();
    }),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: SizedBox(
        height: 280,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, child) => CustomPaint(
            painter: _TurnPainter(
              cube: _cube,
              yaw: _yaw,
              pitch: _pitch,
              move: _turning ? _moves[_step] : null,
              fraction: _animation.value,
              palette: widget.palette,
            ),
          ),
        ),
      ),
    ),
  );
}

typedef _Point3 = (double x, double y, double z);

class _TurnPainter extends CustomPainter {
  const _TurnPainter({
    required this.cube,
    required this.yaw,
    required this.pitch,
    required this.move,
    required this.fraction,
    required this.palette,
  });

  final CubeScramble cube;
  final double yaw;
  final double pitch;
  final String? move;
  final double fraction;
  final List<Color> palette;

  static const _normals = <_Point3>[
    (0, 1, 0),
    (0, -1, 0),
    (-1, 0, 0),
    (1, 0, 0),
    (0, 0, 1),
    (0, 0, -1),
  ];
  _Point3 _position(int face, double row, double column) => switch (face) {
    0 => (column, 1.5, row),
    1 => (column, -1.5, -row),
    2 => (-1.5, -row, column),
    3 => (1.5, -row, -column),
    4 => (column, -row, 1.5),
    _ => (-column, -row, -1.5),
  };

  double _dot(_Point3 a, _Point3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;

  _Point3 _rotate(_Point3 p, _Point3 axis, double angle) {
    final (x, y, z) = p;
    final (a, b, c) = axis;
    final along = _dot(p, axis) * (1 - cos(angle));
    final s = sin(angle);
    final t = cos(angle);
    return (
      x * t + (b * z - c * y) * s + a * along,
      y * t + (c * x - a * z) * s + b * along,
      z * t + (a * y - b * x) * s + c * along,
    );
  }

  _Point3 _camera(_Point3 point) =>
      _rotate(_rotate(point, (0, 1, 0), yaw), (1, 0, 0), pitch);

  @override
  void paint(Canvas canvas, Size size) {
    final operation = move;
    final turn = operation == null ? null : CubeTurn.parse(operation);
    final axis = turn == null ? null : _normals[turn.side.index];
    final angle = turn == null ? 0.0 : -pi / 2 * turn.quarters * fraction;
    final scale = min(size.width, size.height) / 5.9;
    final origin = size.center(Offset.zero);
    Offset project(_Point3 point) {
      final zoom = 8 / (8 - point.$3);
      return origin + Offset(point.$1, -point.$2) * (scale * zoom);
    }

    final drawn = <(double, Color, Path, Path)>[];
    for (final face in CubeSide.values) {
      final colors = cube.face(face);
      for (var index = 0; index < 9; index++) {
        final row = (index ~/ 3 - 1).toDouble();
        final column = (index % 3 - 1).toDouble();
        final center = _position(face.index, row, column);
        final activeAxis = axis != null && turn!.movesLayer(_dot(center, axis))
            ? axis
            : null;
        _Point3 view(_Point3 point) => _camera(
          activeAxis == null ? point : _rotate(point, activeAxis, angle),
        );
        if (view(_normals[face.index]).$3 <= .001) continue;

        Path square(double radius) => Path()
          ..addPolygon([
            for (final (dy, dx) in [
              (-radius, -radius),
              (-radius, radius),
              (radius, radius),
              (radius, -radius),
            ])
              project(view(_position(face.index, row + dy, column + dx))),
          ], true);
        drawn.add((
          view(center).$3,
          palette[colors[index].index],
          square(.5),
          square(.423),
        ));
      }
    }

    drawn.sort((a, b) => a.$1.compareTo(b.$1));
    final brush = Paint();
    for (final (_, color, plastic, sticker) in drawn) {
      canvas.drawPath(plastic, brush..color = const Color(0xFF090D16));
      canvas.drawPath(sticker, brush..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _TurnPainter old) =>
      cube != old.cube ||
      palette != old.palette ||
      yaw != old.yaw ||
      pitch != old.pitch ||
      move != old.move ||
      fraction != old.fraction;
}

class EnteredCubeScreen extends StatefulWidget {
  const EnteredCubeScreen({super.key});

  @override
  State<EnteredCubeScreen> createState() => _EnteredCubeScreenState();
}

class _EnteredCubeScreenState extends State<EnteredCubeScreen> {
  static const _colors = ['Yellow', 'White', 'Orange', 'Red', 'Green', 'Blue'];
  static const _orientation = {
    CubeSide.up:
        'Look down at the top. Keep the original front at the bottom of the grid.',
    CubeSide.right:
        'Look at the right side. Keep the original top above and the original front on the left.',
    CubeSide.front: 'Look directly at the front. Keep the top above it.',
    CubeSide.down:
        'Look at the bottom. Keep the original front at the top of the grid.',
    CubeSide.left:
        'Look at the left side. Keep the original top above and the original front on the right.',
    CubeSide.back:
        'Look at the back. Keep the original top above and the original right on the left.',
  };

  final _faces = {
    for (final side in CubeSide.values)
      side: List<int?>.generate(9, (index) => index == 4 ? side.index : null),
  };
  CubeSide _side = CubeSide.up;
  int _paintColor = 0;
  bool _solving = false;
  String? _error;

  Future<void> _solve() async {
    final colors = _faces.values.expand((face) => face).toList();
    if (colors.any((sticker) => sticker == null)) {
      setState(() => _error = 'Fill all 54 stickers first.');
      return;
    }
    final centers = {
      for (final side in CubeSide.values) _faces[side]![4]!: side,
    };
    if (centers.length != 6 ||
        centers.keys.any(
          (color) => colors.where((value) => value == color).length != 9,
        )) {
      setState(
        () => _error =
            'Use six different centers and exactly nine stickers of each color.',
      );
      return;
    }
    final faces = {
      for (final side in CubeSide.values)
        side: [for (final color in _faces[side]!) centers[color]!],
    };
    final palette = [
      for (final side in CubeSide.values) learningCubeColors[_faces[side]![4]!],
    ];
    setState(() {
      _error = null;
      _solving = true;
    });
    try {
      // Let the busy state paint before the synchronous web solver starts.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final moves = await compute(solveCubeFacelets, cubeFacelets(faces));
      if (!mounted) return;
      setState(() => _solving = false);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CubeMovesScreen(
            group: const LessonGroup(
              title: 'Your cube',
              instruction:
                  'Hold your cube with the same top and front as you entered. Follow one turn at a time.',
              target: '',
              completed: 'Your cube is solved.',
              cases: [],
            ),
            example: ('Solve my cube', '', moves.join(' ')),
            initialFaces: faces,
            palette: palette,
          ),
        ),
      );
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted)
        setState(
          () =>
              _error = 'Check the colors and face orientation, then try again.',
        );
    } finally {
      if (mounted && _solving) setState(() => _solving = false);
    }
  }

  void _edit(VoidCallback change) {
    setState(() {
      change();
      _error = null;
    });
  }

  Widget _sticker(int index) {
    final color = _faces[_side]![index];
    final label = index == 4 ? 'Center' : 'Sticker ${index + 1}';
    return Semantics(
      button: true,
      label: '$label, ${color == null ? 'unfilled' : _colors[color]}',
      child: Material(
        color: color == null
            ? Colors.blueGrey.shade800
            : learningCubeColors[color],
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: _solving
              ? null
              : () => _edit(() => _faces[_side]![index] = _paintColor),
          borderRadius: BorderRadius.circular(9),
          child: Center(
            child: Text(
              index == 4
                  ? _side.name[0].toUpperCase()
                  : color == null
                  ? '?'
                  : '',
              style: TextStyle(
                color: color == null ? Colors.white : Colors.black87,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filled = _faces.values.expand((face) => face).whereType<int>().length;
    return Scaffold(
      appBar: AppBar(title: const Text('Enter my cube')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Choose a color and tap each sticker to match your 3×3. Keep the same top and front reference for all six faces.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            children: [
              for (final side in solverFaceOrder)
                ChoiceChip(
                  label: Text(
                    '${side.name[0].toUpperCase()}${side.name.substring(1)}',
                  ),
                  selected: side == _side,
                  onSelected: _solving
                      ? null
                      : (_) => _edit(() => _side = side),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(_orientation[_side]!),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 216),
              child: GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                children: List.generate(9, _sticker),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            children: [
              for (var index = 0; index < _colors.length; index++)
                ChoiceChip(
                  avatar: CircleAvatar(
                    backgroundColor: learningCubeColors[index],
                  ),
                  label: Text(_colors[index]),
                  selected: index == _paintColor,
                  onSelected: _solving
                      ? null
                      : (_) => setState(() => _paintColor = index),
                ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _solving
                  ? null
                  : () => _edit(() {
                      final face = _faces[_side]!;
                      face.fillRange(0, face.length, face[4]);
                    }),
              child: const Text('Fill face with its center color'),
            ),
          ),
          Text('$filled of 54 stickers entered'),
          if (_error case final error?) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _solving ? null : _solve,
            child: Text(
              _solving ? 'Finding a solution…' : 'Show next turn in 3D',
            ),
          ),
        ],
      ),
    );
  }
}

const solverFaceOrder = [
  CubeSide.up,
  CubeSide.right,
  CubeSide.front,
  CubeSide.down,
  CubeSide.left,
  CubeSide.back,
];

String cubeFacelets(Map<CubeSide, List<CubeSide>> faces) => [
  for (final side in solverFaceOrder)
    for (final sticker in faces[side]!) sticker.name[0].toUpperCase(),
].join();

Future<List<String>> solveCubeFacelets(String definition) async {
  await solver.loadLibrary();
  final cube = solver.Cube.from(definition);
  if (!cube.isOk ||
      cube.colors.map((color) => color.letter).join() != definition) {
    throw const FormatException('These stickers cannot form a solvable cube.');
  }
  final solution = cube.solve(
    maxDepth: 24,
    timeout: const Duration(seconds: 8),
  );
  if (solution == null) {
    throw const FormatException('No solution found in time. Try again.');
  }
  return solution.algorithm.moves.map((move) => move.toString()).toList();
}

class ScrambleScreen extends StatefulWidget {
  const ScrambleScreen({super.key});

  @override
  State<ScrambleScreen> createState() => _ScrambleScreenState();
}

class _ScrambleScreenState extends State<ScrambleScreen> {
  static const _lengths = {'Easy': 10, 'Medium': 18, 'Hard': 25};
  String _difficulty = 'Medium';
  late CubeScramble _scramble = CubeScramble.random(
    length: _lengths[_difficulty]!,
  );

  void _generate(String difficulty) {
    setState(() {
      _difficulty = difficulty;
      _scramble = CubeScramble.random(length: _lengths[difficulty]!);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scramble Generator')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('3×3 practice scramble'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final level in _lengths.keys)
              ChoiceChip(
                label: Text(level),
                selected: _difficulty == level,
                onSelected: (selected) {
                  if (selected) _generate(level);
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        ScrambleCard(scramble: _scramble),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => _generate(_difficulty),
          child: const Text('New scramble'),
        ),
      ],
    ),
  );
}

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late final _history = SolveHistory.load();
  bool _showAll = false;
  String _cube = '';

  void _openSolves(List<SolveRecord> records) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        top: false,
        child: ListView.builder(
          itemCount: records.length,
          itemBuilder: (context, index) {
            final solve = records.length - index;
            final record = records[solve - 1];
            return ListTile(
              title: Text('Solve $solve'),
              subtitle: Text(record.cube),
              trailing: Text(record.label),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Statistics')),
    body: FutureBuilder<SolveHistory>(
      future: _history,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Could not read saved solves.'));
        }
        final saved = snapshot.data;
        if (saved == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final cubes = {for (final solve in saved.records) solve.cube}.toList()
          ..sort();
        final history = SolveHistory(
          saved.records
              .where((solve) => _cube.isEmpty || solve.cube == _cube)
              .toList(),
        );
        final times = history.times;
        final start = _showAll ? 0 : max(0, times.length - 12);
        final chartTimes = times.sublist(start);

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (saved.records.isNotEmpty) ...[
              _cubeFilter(cubes),
              const SizedBox(height: 14),
            ],
            SolveMetrics(history: history),
            const SizedBox(height: 20),
            Card(
              color: CubeTheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: CubeTheme.border),
              ),
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Solve trend',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      history.records.isEmpty
                          ? 'No saved solves'
                          : history.records.length == 1
                          ? '1 saved solve'
                          : '${history.records.length} saved solves',
                      style: const TextStyle(color: CubeTheme.muted),
                    ),
                    if (times.length > 12) ...[
                      const SizedBox(height: 12),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('Last 12')),
                          ButtonSegment(value: true, label: Text('All')),
                        ],
                        selected: {_showAll},
                        onSelectionChanged: (value) =>
                            setState(() => _showAll = value.single),
                      ),
                    ],
                    const SizedBox(height: 18),
                    if (chartTimes.length < 2)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 22),
                        child: Text('Save two valid solves to see your trend.'),
                      )
                    else
                      _SolveChart(times: chartTimes, firstSolve: start + 1),
                  ],
                ),
              ),
            ),
            if (history.records.isNotEmpty) ...[
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                onPressed: () => _openSolves(history.records),
                icon: const Icon(Icons.list_alt_outlined),
                label: const Text('View solve list'),
              ),
            ],
            if (cubes.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Compare cubes',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              const Text('A lower spread means more consistent times.'),
              for (final cube in cubes)
                _comparison(
                  cube,
                  saved.records.where((record) => record.cube == cube).toList(),
                ),
            ],
          ],
        );
      },
    ),
  );

  Widget _cubeFilter(List<String> options) => InputDecorator(
    decoration: const InputDecoration(
      labelText: 'Cube',
      border: OutlineInputBorder(),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: _cube,
        isExpanded: true,
        isDense: true,
        onChanged: (selected) {
          if (selected != null) setState(() => _cube = selected);
        },
        items: [
          const DropdownMenuItem(value: '', child: Text('All cubes')),
          for (final option in options)
            DropdownMenuItem(
              value: option,
              child: Text(option, overflow: TextOverflow.ellipsis),
            ),
        ],
      ),
    ),
  );

  Widget _comparison(String cube, List<SolveRecord> records) {
    final history = SolveHistory(records);
    String display(int? value) => value == null ? '—' : formatSolveTime(value);
    final ao12 = history.averageIsDnf(12)
        ? 'DNF'
        : display(history.averageOf(12));
    return Card(
      child: ListTile(
        title: Text(cube),
        subtitle: Text(
          '${records.length} ${records.length == 1 ? 'solve' : 'solves'} · Best ${display(history.best)}\n'
          'Ao12 $ao12 · Spread ${display(history.deviation)}',
        ),
      ),
    );
  }
}

class _SolveChart extends StatelessWidget {
  const _SolveChart({required this.times, required this.firstSolve});

  final List<int> times;
  final int firstSolve;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        'Solve times in seconds. First ${formatSolveTime(times.first)}, '
        'latest ${formatSolveTime(times.last)}. Open the solve list for every time.',
    image: true,
    child: SizedBox(
      height: 190,
      width: double.infinity,
      child: CustomPaint(
        painter: _SolveChartPainter(
          times: times,
          firstSolve: firstSolve,
          direction: Directionality.of(context),
          fontFamily: Theme.of(context).textTheme.bodySmall?.fontFamily,
        ),
      ),
    ),
  );
}

class _SolveChartPainter extends CustomPainter {
  const _SolveChartPainter({
    required this.times,
    required this.firstSolve,
    required this.direction,
    required this.fontFamily,
  });

  final List<int> times;
  final int firstSolve;
  final TextDirection direction;
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    final topSeconds = max(4, (times.reduce(max) / 4000).ceil() * 4);
    final plot = Rect.fromLTRB(34, 8, size.width - 8, size.height - 24);
    if (plot.width <= 0) return;

    final grid = Paint()..color = CubeTheme.border;
    for (var tick = 0; tick <= 4; tick++) {
      final y = plot.bottom - plot.height * tick / 4;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      _label(canvas, '${topSeconds * tick ~/ 4}s', Offset(0, y - 7));
    }

    final points = [
      for (var index = 0; index < times.length; index++)
        Offset(
          plot.left + plot.width * index / (times.length - 1),
          plot.bottom - plot.height * times[index] / (topSeconds * 1000),
        ),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }

    final fill = Path.from(path)
      ..lineTo(plot.right, plot.bottom)
      ..lineTo(plot.left, plot.bottom)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x4448A8FF), Color(0x0448A8FF)],
        ).createShader(plot),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = CubeTheme.blue
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2,
    );
    final pointsPaint = Paint()..color = CubeTheme.mint;
    if (times.length <= 24) {
      for (final point in points) {
        canvas.drawCircle(point, 2.7, pointsPaint);
      }
    }

    _label(canvas, 'Solve $firstSolve', Offset(plot.left, plot.bottom + 8));
    _label(
      canvas,
      'Solve ${firstSolve + times.length - 1}',
      Offset(plot.right, plot.bottom + 8),
      alignRight: true,
    );
  }

  void _label(
    Canvas canvas,
    String label,
    Offset position, {
    bool alignRight = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: CubeTheme.muted,
          fontSize: 10,
          fontFamily: fontFamily,
        ),
      ),
      textDirection: direction,
    )..layout();
    painter.paint(
      canvas,
      position.translate(alignRight ? -painter.width : 0, 0),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(covariant _SolveChartPainter oldDelegate) =>
      oldDelegate.times != times ||
      oldDelegate.firstSolve != firstSolve ||
      oldDelegate.direction != direction ||
      oldDelegate.fontFamily != fontFamily;
}

class SolveMetrics extends StatelessWidget {
  const SolveMetrics({super.key, required this.history, this.compact = false});

  final SolveHistory history;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      ('Personal best', history.best, false, CubeTheme.accent),
      ('Mean', history.mean, false, CubeTheme.blue),
      ('Ao5', history.averageOf(5), history.averageIsDnf(5), CubeTheme.mint),
      (
        'Ao12',
        history.averageOf(12),
        history.averageIsDnf(12),
        CubeTheme.lavender,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final columns = compact && constraints.maxWidth >= 342 * scale
            ? 4
            : constraints.maxWidth >= 220 * scale
            ? 2
            : 1;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (label, value, dnf, color) in metrics)
              SizedBox(
                width: width,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      color.withValues(alpha: .08),
                      CubeTheme.surface,
                    ),
                    borderRadius: BorderRadius.circular(compact ? 14 : 18),
                    border: Border.all(color: color.withValues(alpha: .23)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(compact ? 9 : 15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          compact && label == 'Personal best' ? 'Best' : label,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: CubeTheme.muted),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          dnf
                              ? 'DNF'
                              : value == null
                              ? '—'
                              : formatSolveTime(value),
                          style:
                              (compact
                                      ? Theme.of(context).textTheme.labelLarge
                                      : Theme.of(context).textTheme.titleLarge)
                                  ?.copyWith(
                                    color: color,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key, this.onSolve});

  final Future<bool> Function(int milliseconds)? onSolve;

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  static const _holdDuration = Duration(seconds: 2);
  final _stopwatch = Stopwatch();
  final _inspectionClock = Stopwatch();
  final _inspectionElapsed = ValueNotifier(Duration.zero);
  Timer? _inspectionTicker;
  SolvePenalty _inspectionSuggestion = SolvePenalty.none;
  SolveRecord? _lastSaved;
  String _cube = 'Unspecified';
  final _elapsed = ValueNotifier(0);
  Timer? _holdTimer;
  Timer? _displayTimer;
  int? _activePointer;
  int? _inspectionButtonPointer;
  bool _holding = false;
  bool _ready = false;
  bool _saving = false;
  String? _result;
  Offset? _holdOrigin;
  CubeScramble _scramble = CubeScramble.random();
  late Future<SolveHistory> _history = SolveHistory.load();

  @override
  void initState() {
    super.initState();
    unawaited(_loadSettings());
  }

  Future<void> _loadSettings() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() => _cube = preferences.getString('timer_cube') ?? _cube);
    } catch (_) {
      // Timing remains available if settings cannot be read.
    }
  }

  Future<void> _editCube() async {
    final solve = _lastSaved;
    if (solve == null || _saving) return;
    var name = solve.cube == 'Unspecified' ? '' : solve.cube;
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cube for this solve'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: 40,
          decoration: const InputDecoration(labelText: 'Cube name'),
          onChanged: (value) => name = value,
          onFieldSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, name.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted || value == null) return;
    final cube = value.isEmpty ? 'Unspecified' : value;
    if (cube == solve.cube) return;
    final saved = await _updateLastSolve(solve.copyWith(cube: cube));
    if (!mounted || !saved) return;
    setState(() => _cube = cube);
    try {
      final preferences = await SharedPreferences.getInstance();
      if (await preferences.setString('timer_cube', cube)) return;
    } catch (_) {
      // The solve itself has already been updated.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not remember the cube for future solves.'),
      ),
    );
  }

  void _startInspection() {
    setState(() {
      _result = null;
      _inspectionElapsed.value = Duration.zero;
      _inspectionClock
        ..reset()
        ..start();
    });
    _inspectionTicker = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _inspectionElapsed.value = _inspectionClock.elapsed,
    );
  }

  Duration _stopInspection() {
    _inspectionTicker?.cancel();
    _inspectionClock.stop();
    return _inspectionClock.elapsed;
  }

  Future<void> _setPenalty(SolvePenalty penalty) async {
    final previous = _lastSaved;
    if (previous == null || previous.penalty == penalty || _saving) return;
    await _updateLastSolve(previous.copyWith(penalty: penalty));
  }

  Future<bool> _updateLastSolve(SolveRecord updated) async {
    setState(() => _saving = true);
    var saved = false;
    try {
      saved = await SolveHistory.update(updated);
    } catch (_) {
      // Keep the existing result visible.
    }
    if (!mounted) return false;
    setState(() {
      _saving = false;
      _result = saved ? 'Solve saved' : 'Could not update this solve';
      if (saved) {
        _lastSaved = updated;
        _history = SolveHistory.load();
      }
    });
    return saved;
  }

  Widget _solveOptions(SolveRecord solve, {required bool enabled}) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(18, 8, 18, 8),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 584),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_inspectionSuggestion != SolvePenalty.none)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'Inspection suggests ${_inspectionSuggestion.label}',
                ),
              ),
            Row(
              children: [
                for (final (label, penalty, color) in [
                  ('No penalty', SolvePenalty.none, CubeTheme.accent),
                  ('+2', SolvePenalty.plusTwo, const Color(0xFFFFCF5E)),
                  ('DNF', SolvePenalty.dnf, const Color(0xFFF66A73)),
                ]) ...[
                  if (penalty != SolvePenalty.none) const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      selected: solve.penalty == penalty,
                      child: OutlinedButton(
                        key: ValueKey('solve-penalty-${penalty.name}'),
                        onPressed: enabled ? () => _setPenalty(penalty) : null,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 8,
                          ),
                          backgroundColor: solve.penalty == penalty
                              ? color
                              : CubeTheme.surface,
                          foregroundColor: solve.penalty == penalty
                              ? CubeTheme.background
                              : CubeTheme.muted,
                          side: BorderSide(
                            color: solve.penalty == penalty
                                ? color
                                : CubeTheme.border,
                          ),
                        ),
                        child: Text(label, textAlign: TextAlign.center),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            TextButton.icon(
              onPressed: enabled ? _editCube : null,
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: Text(
                solve.cube == 'Unspecified'
                    ? 'Add cube name'
                    : 'Cube: ${solve.cube}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  void _touchDown(PointerDownEvent event) {
    if (_inspectionButtonPointer == event.pointer) {
      _inspectionButtonPointer = null;
      return;
    }
    if (_activePointer != null || _saving || event.buttons != kPrimaryButton) {
      return;
    }
    _activePointer = event.pointer;
    _holdOrigin = event.position;

    if (_stopwatch.isRunning) {
      unawaited(_stopAndSave());
      return;
    }

    setState(() {
      _holding = true;
      _result = null;
    });
    _holdTimer = Timer(_holdDuration, () => setState(() => _ready = true));
  }

  void _touchMove(PointerMoveEvent event) {
    final origin = _holdOrigin;
    if (!_holding || event.pointer != _activePointer || origin == null) return;
    if ((origin - event.position).distance <= 18) return;

    _holdTimer?.cancel();
    setState(() {
      _holding = false;
      _ready = false;
    });
  }

  void _touchEnd(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    _activePointer = null;
    _holdOrigin = null;
    _holdTimer?.cancel();

    final shouldStart = _ready && event is PointerUpEvent;
    if (!_holding) return;

    setState(() {
      _holding = false;
      _ready = false;
      if (shouldStart) {
        _inspectionSuggestion = _inspectionClock.isRunning
            ? SolvePenalty.forInspection(_stopInspection())
            : SolvePenalty.none;
        _lastSaved = null;
        _elapsed.value = 0;
        _stopwatch
          ..reset()
          ..start();
      }
    });

    if (shouldStart) {
      _displayTimer = Timer.periodic(
        const Duration(milliseconds: 16),
        (_) => _elapsed.value = _stopwatch.elapsedMilliseconds,
      );
    }
  }

  Future<void> _stopAndSave() async {
    _stopwatch.stop();
    _displayTimer?.cancel();
    setState(() => _saving = true);

    final elapsed = _stopwatch.elapsedMilliseconds;
    _elapsed.value = elapsed;
    final record = SolveRecord(
      milliseconds: elapsed,
      cube: _cube,
      id: DateTime.now().microsecondsSinceEpoch.toString(),
    );
    var saved = false;
    try {
      final callback = widget.onSolve;
      saved = callback == null
          ? await SolveHistory.saveRecord(record)
          : await callback(elapsed);
    } catch (_) {
      // Keep the result visible so the user can still read their time.
    }

    if (!mounted) return;
    setState(() {
      _saving = false;
      _result = saved ? 'Solve saved' : 'Could not save this solve';
      if (saved && widget.onSolve == null) {
        _lastSaved = record;
        _history = SolveHistory.load();
      }
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _displayTimer?.cancel();
    _stopInspection();
    _inspectionElapsed.dispose();
    _stopwatch.stop();
    _elapsed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final instruction = switch ((
      _holding,
      _ready,
      _stopwatch.isRunning,
      _saving,
    )) {
      (true, true, _, _) => 'Ready. Lift your finger to start.',
      (true, false, _, _) => 'Keep holding…',
      (_, _, true, _) => 'Tap anywhere here to stop',
      (_, _, _, true) => 'Saving solve…',
      _ => 'Hold for 2 seconds, then lift to start',
    };

    final idle = !_holding && !_stopwatch.isRunning && !_saving;
    final controlsEnabled = idle && !_inspectionClock.isRunning;
    final solve = _lastSaved;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Timer'),
        backgroundColor: const Color(0xFF1D2D42),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
        ),
        actions: [
          IconButton(
            tooltip: 'Copy scramble',
            onPressed: controlsEnabled
                ? () async {
                    await Clipboard.setData(
                      ClipboardData(text: _scramble.notation),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Scramble copied')),
                      );
                    }
                  }
                : null,
            icon: const Icon(Icons.copy_rounded),
          ),
          IconButton(
            tooltip: 'New scramble',
            onPressed: controlsEnabled
                ? () => setState(() => _scramble = CubeScramble.random())
                : null,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      bottomNavigationBar: solve == null
          ? null
          : _solveOptions(solve, enabled: controlsEnabled),
      body: SafeArea(
        top: false,
        child: Listener(
          key: const ValueKey('timer-touch-area'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: _touchDown,
          onPointerMove: _touchMove,
          onPointerUp: _touchEnd,
          onPointerCancel: _touchEnd,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                    sliver: SliverList.list(
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.grid_on_rounded,
                              color: CubeTheme.blue,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _cube == 'Unspecified' ? '3×3 practice' : _cube,
                                style: const TextStyle(color: CubeTheme.muted),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ScrambleCard(
                          scramble: _scramble,
                          action: Listener(
                            onPointerDown: (event) {
                              if (idle)
                                _inspectionButtonPointer = event.pointer;
                            },
                            child: TextButton.icon(
                              key: const ValueKey('inspection-action'),
                              icon: Icon(
                                _inspectionClock.isRunning
                                    ? Icons.close_rounded
                                    : Icons.timelapse_rounded,
                                size: 18,
                              ),
                              label: Text(
                                _inspectionClock.isRunning
                                    ? 'Cancel inspection'
                                    : '15s inspection',
                              ),
                              onPressed: idle
                                  ? _inspectionClock.isRunning
                                        ? () => setState(() {
                                            _stopInspection();
                                          })
                                        : _startInspection
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FutureBuilder<SolveHistory>(
                          future: _history,
                          builder: (context, snapshot) => SolveMetrics(
                            history: snapshot.data ?? const SolveHistory([]),
                            compact: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                    sliver: SliverFillRemaining(
                      hasScrollBody: false,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 24,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: _ready
                                ? const [Color(0xFF243A24), Color(0xFF192529)]
                                : const [Color(0xFF202C3E), CubeTheme.surface],
                          ),
                          border: Border.all(
                            color: _ready ? CubeTheme.accent : CubeTheme.border,
                          ),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_inspectionClock.isRunning)
                                ValueListenableBuilder<Duration>(
                                  valueListenable: _inspectionElapsed,
                                  builder: (context, elapsed, child) {
                                    final penalty = SolvePenalty.forInspection(
                                      elapsed,
                                    );
                                    final remaining =
                                        ((15000 - elapsed.inMilliseconds) /
                                                1000)
                                            .ceil();
                                    return Text(
                                      penalty == SolvePenalty.none
                                          ? 'Inspection: ${remaining}s'
                                          : 'Inspection: ${penalty.label} suggested',
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                            color: penalty == SolvePenalty.none
                                                ? CubeTheme.blue
                                                : CubeTheme.accent,
                                          ),
                                    );
                                  },
                                )
                              else
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: ValueListenableBuilder<int>(
                                    valueListenable: _elapsed,
                                    builder: (context, elapsed, child) => Text(
                                      _lastSaved?.label ??
                                          formatSolveTime(elapsed),
                                      style: theme.textTheme.displayMedium
                                          ?.copyWith(
                                            color: _ready
                                                ? CubeTheme.accent
                                                : CubeTheme.text,
                                            fontSize: 64,
                                            fontWeight: FontWeight.w800,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Text(instruction, textAlign: TextAlign.center),
                              if (_result case final result?) ...[
                                const SizedBox(height: 6),
                                Text(
                                  result,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: CubeTheme.muted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

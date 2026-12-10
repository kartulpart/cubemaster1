import 'cubemaster_blindfold.dart' as drill;
import 'cubemaster_upgrade.dart' as upgrade;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const background = Color(0xFF10141D);
const panel = Color(0xFF1A2130);
const border = Color(0xFF303B4C);
const accent = Color(0xFFBBFB58);
const blue = Color(0xFF7AB6FF);
const mint = Color(0xFF80E4C0);
const purple = Color(0xFFC5AEFF);
const muted = Color(0xFFB5C0D4);
const solvesKey = 'cube_master_solves';

void main() => runApp(const CubeMasterApp());

String timeText(int milliseconds) {
  final minutes = (milliseconds ~/ 60000).toString().padLeft(2, '0');
  final seconds = (milliseconds ~/ 1000 % 60).toString().padLeft(2, '0');
  final hundredths = (milliseconds ~/ 10 % 100).toString().padLeft(2, '0');
  return '$minutes:$seconds.$hundredths';
}

Future<List<int>> readSolves() async {
  final prefs = await SharedPreferences.getInstance();
  return (prefs.getStringList(solvesKey) ?? [])
      .map(int.tryParse)
      .whereType<int>()
      .where((time) => time >= 0)
      .toList();
}

int? averageOf(List<int> times, int count) {
  if (times.length < count) return null;
  final recent = times.sublist(times.length - count)..sort();
  final middle = recent.sublist(1, count - 1);
  return (middle.reduce((a, b) => a + b) / middle.length).round();
}

class CubeMasterApp extends StatelessWidget {
  const CubeMasterApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CubeMaster',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: accent,
            brightness: Brightness.dark,
          ).copyWith(
            primary: accent,
            onPrimary: background,
            secondary: blue,
            surface: panel,
            outline: border,
          ),
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: panel,
        margin: const EdgeInsets.symmetric(vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border),
        ),
      ),
    ),
    builder: upgrade.arcadeBuilder,
    home: const HomeScreen(),
  );
}

void openScreen(BuildContext context, Widget screen) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const features = [
    ('Timer', Icons.timer_outlined, TimerScreen()),
    (
      'Battle Royale',
      Icons.emoji_events_outlined,
      upgrade.BattleRoyaleScreen(),
    ),
    ('Scramble Generator', Icons.shuffle, ScrambleScreen()),
    ('Statistics', Icons.show_chart, StatisticsScreen()),
    ('Learning Mode', Icons.menu_book_outlined, upgrade.UpgradeLearning()),
    ('Blindfold Mode', Icons.visibility_off_outlined, drill.BlindfoldScreen()),
    ('Cube Finder', Icons.search, CubeFinderScreen()),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('CubeMaster')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF263B56), panel]),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Learn. Solve. Improve.',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const CubeThumbnail(pattern: 'YYY YWY YYY', size: 60),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => openScreen(context, const TimerScreen()),
                child: const Text('Open timer'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final (name, icon, screen) in features)
          upgrade.ArcadeFeature(
            title: name,
            icon: icon,
            onTap: () => openScreen(context, screen),
          ),
      ],
    ),
  );
}

const stickerColors = {
  'W': Color(0xFFF4F4EF),
  'Y': Color(0xFFFFCF5E),
  'G': Color(0xFF79D993),
  'B': Color(0xFF72A6FF),
  'R': Color(0xFFF66A73),
  'O': Color(0xFFFFA067),
  '.': Color(0xFF41506A),
};

typedef Vector = (int, int, int);
typedef Sticker = (Vector, Vector);

class Scramble {
  Scramble(int length) {
    final random = Random();
    var lastAxis = -1;
    while (moves.length < length) {
      final face = random.nextInt(6);
      if (face ~/ 2 == lastAxis) continue;
      lastAxis = face ~/ 2;
      moves.add(faces[face] + ['', "'", '2'][random.nextInt(3)]);
    }

    for (var face = 0; face < 6; face++) {
      for (var index = 0; index < 9; index++) {
        stickers[(position(face, index), normals[face])] = colors[face];
      }
    }

    for (final move in moves) {
      final axis = normals[faces.indexOf(move[0])];
      final turns = move.endsWith('2')
          ? 2
          : move.endsWith("'")
          ? 3
          : 1;
      for (var turn = 0; turn < turns; turn++) {
        final next = <Sticker, String>{};
        for (final entry in stickers.entries) {
          final (point, normal) = entry.key;
          final moved = dot(point, axis) == 1;
          final key = moved
              ? (rotate(point, axis), rotate(normal, axis))
              : entry.key;
          next[key] = entry.value;
        }
        stickers
          ..clear()
          ..addAll(next);
      }
    }
  }

  static const faces = 'UDLRFB';
  static const colors = 'WYO RGB';
  static const normals = <Vector>[
    (0, 1, 0),
    (0, -1, 0),
    (-1, 0, 0),
    (1, 0, 0),
    (0, 0, 1),
    (0, 0, -1),
  ];

  final moves = <String>[];
  final stickers = <Sticker, String>{};

  String get text => moves.join(' ');

  static Vector position(int face, int index) {
    final row = index ~/ 3 - 1;
    final column = index % 3 - 1;
    return switch (face) {
      0 => (column, 1, row),
      1 => (column, -1, -row),
      2 => (-1, -row, column),
      3 => (1, -row, -column),
      4 => (column, -row, 1),
      _ => (-column, -row, -1),
    };
  }

  static int dot(Vector a, Vector b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;

  static Vector rotate(Vector point, Vector axis) {
    final (x, y, z) = point;
    final (a, b, c) = axis;
    final parallel = dot(point, axis);
    return (
      y * c - z * b + parallel * a,
      z * a - x * c + parallel * b,
      x * b - y * a + parallel * c,
    );
  }
}

class ScrambleNet extends CustomPainter {
  const ScrambleNet(this.scramble);

  final Scramble scramble;

  @override
  void paint(Canvas canvas, Size size) {
    const places = [(1, 0), (1, 2), (0, 1), (2, 1), (1, 1), (3, 1)];
    final cell = size.width / 13;
    final paint = Paint();

    for (var face = 0; face < places.length; face++) {
      final (column, row) = places[face];
      for (var index = 0; index < 9; index++) {
        final key = (Scramble.position(face, index), Scramble.normals[face]);
        final color = scramble.stickers[key] ?? '.';
        final rect = Rect.fromLTWH(
          (column * 3.25 + index % 3) * cell,
          (row * 3.25 + index ~/ 3) * cell,
          cell * .87,
          cell * .87,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(cell * .2)),
          paint..color = stickerColors[color] ?? stickerColors['.']!,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant ScrambleNet oldDelegate) =>
      scramble != oldDelegate.scramble;
}

class ScrambleCard extends StatelessWidget {
  const ScrambleCard(this.scramble, {super.key});

  final Scramble scramble;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Scramble', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(
            children: [
              ExcludeSemantics(
                child: CustomPaint(
                  size: const Size(102, 79),
                  painter: ScrambleNet(scramble),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  scramble.text,
                  style: const TextStyle(fontFamily: 'monospace', height: 1.5),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class SolveMetrics extends StatelessWidget {
  const SolveMetrics(this.times, {super.key, this.compact = false});

  final List<int> times;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      (
        compact ? 'Best' : 'Personal best',
        times.isEmpty ? null : times.reduce(min),
        accent,
      ),
      (
        'Mean',
        times.isEmpty
            ? null
            : (times.reduce((a, b) => a + b) / times.length).round(),
        blue,
      ),
      ('Ao5', averageOf(times, 5), mint),
      ('Ao12', averageOf(times, 12), purple),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final columns = compact && constraints.maxWidth >= 342 * scale
            ? 4
            : constraints.maxWidth >= 220 * scale
            ? 2
            : 1;
        const gap = 8.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (label, value, color) in metrics)
              Container(
                width: width,
                padding: EdgeInsets.all(compact ? 9 : 15),
                decoration: BoxDecoration(
                  color: Color.alphaBlend(color.withValues(alpha: .08), panel),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: color.withValues(alpha: .23)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value == null ? '—' : timeText(value),
                      style: TextStyle(
                        color: color,
                        fontSize: compact ? 13 : 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  final watch = Stopwatch();
  final elapsed = ValueNotifier<int>(0);
  late Future<List<int>> history = readSolves();
  Scramble scramble = Scramble(20);
  Timer? holdTimer;
  Timer? displayTimer;
  int? pointer;
  Offset? origin;
  bool holding = false;
  bool ready = false;
  bool saving = false;
  String? result;

  void touchDown(PointerDownEvent event) {
    if (pointer != null || saving || event.buttons != kPrimaryButton) return;
    pointer = event.pointer;
    origin = event.position;

    if (watch.isRunning) {
      unawaited(stop());
      return;
    }

    setState(() {
      holding = true;
      result = null;
    });
    holdTimer = Timer(
      const Duration(seconds: 2),
      () => setState(() => ready = true),
    );
  }

  void touchMove(PointerMoveEvent event) {
    final start = origin;
    if (event.pointer != pointer || !holding || start == null) return;
    if ((start - event.position).distance <= 18) return;
    holdTimer?.cancel();
    setState(() {
      holding = false;
      ready = false;
    });
  }

  void touchEnd(PointerEvent event) {
    if (event.pointer != pointer) return;
    pointer = null;
    origin = null;
    holdTimer?.cancel();
    if (!holding) return;

    final shouldStart = ready && event is PointerUpEvent;
    setState(() {
      holding = false;
      ready = false;
      if (shouldStart) {
        elapsed.value = 0;
        watch
          ..reset()
          ..start();
      }
    });

    if (shouldStart) {
      displayTimer = Timer.periodic(
        const Duration(milliseconds: 16),
        (_) => elapsed.value = watch.elapsedMilliseconds,
      );
    }
  }

  Future<void> stop() async {
    watch.stop();
    displayTimer?.cancel();
    final time = watch.elapsedMilliseconds;
    elapsed.value = time;
    setState(() => saving = true);

    var saved = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final previous = prefs.getStringList(solvesKey) ?? [];
      saved = await prefs.setStringList(solvesKey, [...previous, '$time']);
    } catch (_) {
      // The time remains visible if local storage is unavailable.
    }

    if (!mounted) return;
    setState(() {
      saving = false;
      result = saved ? 'Solve saved' : 'Could not save this solve';
      if (saved) history = readSolves();
    });
  }

  Future<void> copyScramble() async {
    var message = 'Scramble copied';
    try {
      await Clipboard.setData(ClipboardData(text: scramble.text));
    } catch (_) {
      message = 'Could not copy the scramble';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    holdTimer?.cancel();
    displayTimer?.cancel();
    watch.stop();
    elapsed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final instruction = switch ((holding, ready, watch.isRunning, saving)) {
      (true, true, _, _) => 'Ready. Lift your finger to start.',
      (true, false, _, _) => 'Keep holding…',
      (_, _, true, _) => 'Tap anywhere here to stop',
      (_, _, _, true) => 'Saving solve…',
      _ => 'Hold for 2 seconds, then lift to start',
    };
    final canChange = !watch.isRunning && !holding && !saving;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Timer'),
        backgroundColor: const Color(0xFF1D2D42),
        actions: [
          IconButton(
            tooltip: 'Copy scramble',
            onPressed: canChange ? copyScramble : null,
            icon: const Icon(Icons.copy_rounded),
          ),
          IconButton(
            tooltip: 'New scramble',
            onPressed: canChange
                ? () => setState(() => scramble = Scramble(20))
                : null,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: touchDown,
          onPointerMove: touchMove,
          onPointerUp: touchEnd,
          onPointerCancel: touchEnd,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
                sliver: SliverList.list(
                  children: [
                    const Text('3×3 practice', style: TextStyle(color: blue)),
                    const SizedBox(height: 8),
                    ScrambleCard(scramble),
                    const SizedBox(height: 8),
                    FutureBuilder<List<int>>(
                      future: history,
                      builder: (context, data) =>
                          SolveMetrics(data.data ?? [], compact: true),
                    ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                sliver: SliverFillRemaining(
                  hasScrollBody: false,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          ready
                              ? const Color(0xFF29402B)
                              : const Color(0xFF243247),
                          panel,
                        ],
                      ),
                      border: Border.all(color: ready ? accent : border),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: ValueListenableBuilder<int>(
                              valueListenable: elapsed,
                              builder: (context, time, _) => Text(
                                timeText(time),
                                style: TextStyle(
                                  fontSize: 64,
                                  fontWeight: FontWeight.w800,
                                  color: ready ? accent : Colors.white,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(instruction, textAlign: TextAlign.center),
                          if (result case final message?)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                message,
                                style: const TextStyle(color: muted),
                              ),
                            ),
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
    );
  }
}

class ScrambleScreen extends StatefulWidget {
  const ScrambleScreen({super.key});

  @override
  State<ScrambleScreen> createState() => _ScrambleScreenState();
}

class _ScrambleScreenState extends State<ScrambleScreen> {
  static const lengths = {'Easy': 10, 'Medium': 18, 'Hard': 25};
  String difficulty = 'Medium';
  Scramble scramble = Scramble(18);

  void generate(String level) {
    setState(() {
      difficulty = level;
      scramble = Scramble(lengths[level]!);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scramble Generator')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text('3×3 practice scramble'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final level in lengths.keys)
              ChoiceChip(
                label: Text(level),
                selected: difficulty == level,
                onSelected: (selected) {
                  if (selected) generate(level);
                },
              ),
          ],
        ),
        const SizedBox(height: 12),
        ScrambleCard(scramble),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => generate(difficulty),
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
  late final history = readSolves();
  bool showAll = false;

  void showSolves(List<int> times) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => ListView.builder(
        itemCount: times.length,
        itemBuilder: (context, index) {
          final solve = times.length - index;
          return ListTile(
            title: Text('Solve $solve'),
            trailing: Text(timeText(times[solve - 1])),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Statistics')),
    body: FutureBuilder<List<int>>(
      future: history,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Could not read saved solves.'));
        }
        final times = snapshot.data;
        if (times == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final start = showAll ? 0 : max(0, times.length - 12);
        final chartTimes = times.sublist(start);

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            SolveMetrics(times),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Solve trend',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      '${times.length} saved solves',
                      style: const TextStyle(color: muted),
                    ),
                    if (times.length > 12) ...[
                      const SizedBox(height: 12),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('Last 12')),
                          ButtonSegment(value: true, label: Text('All')),
                        ],
                        selected: {showAll},
                        onSelectionChanged: (value) =>
                            setState(() => showAll = value.single),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (chartTimes.length < 2)
                      const Text('Save two solves to see your trend.')
                    else
                      Semantics(
                        label: 'Solve times in seconds. Open the solve list for each time.',
                        image: true,
                        child: SizedBox(
                          width: double.infinity,
                          height: 190,
                          child: CustomPaint(
                            painter: SolveChart(chartTimes, start + 1),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (times.isNotEmpty) ...[
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: () => showSolves(times),
                icon: const Icon(Icons.list_alt_outlined),
                label: const Text('View solve list'),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class SolveChart extends CustomPainter {
  const SolveChart(this.times, this.firstSolve);

  final List<int> times;
  final int firstSolve;

  void label(Canvas canvas, String text, Offset offset, {bool right = false}) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: muted, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset.translate(right ? -painter.width : 0, 0));
    painter.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final topSeconds = max(4, (times.reduce(max) / 4000).ceil() * 4);
    final plot = Rect.fromLTRB(38, 8, size.width - 8, size.height - 24);
    if (plot.width <= 0) return;

    for (var tick = 0; tick <= 4; tick++) {
      final y = plot.bottom - plot.height * tick / 4;
      canvas.drawLine(
        Offset(plot.left, y),
        Offset(plot.right, y),
        Paint()..color = border,
      );
      label(canvas, '${topSeconds * tick ~/ 4}s', Offset(0, y - 7));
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

    canvas.drawPath(fill, Paint()..color = const Color(0x337AB6FF));
    canvas.drawPath(
      path,
      Paint()
        ..color = blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    if (points.length <= 24) {
      for (final point in points) {
        canvas.drawCircle(point, 2.7, Paint()..color = mint);
      }
    }
    label(canvas, 'Solve $firstSolve', Offset(plot.left, plot.bottom + 8));
    label(
      canvas,
      'Solve ${firstSolve + times.length - 1}',
      Offset(plot.right, plot.bottom + 8),
      right: true,
    );
  }

  @override
  bool shouldRepaint(covariant SolveChart oldDelegate) =>
      times != oldDelegate.times || firstSolve != oldDelegate.firstSolve;
}

class CubeThumbnail extends StatelessWidget {
  const CubeThumbnail({super.key, required this.pattern, this.size = 46});

  final String pattern;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: CubeThumbnailPainter(pattern.replaceAll(' ', '')),
    ),
  );
}

class CubeThumbnailPainter extends CustomPainter {
  const CubeThumbnailPainter(this.pattern);

  final String pattern;

  void face(
    Canvas canvas,
    Offset origin,
    Offset across,
    Offset down,
    String colors,
  ) {
    final paint = Paint();
    for (var index = 0; index < 9; index++) {
      final base =
          origin +
          across * (index % 3 / 3 + .03) +
          down * (index ~/ 3 / 3 + .03);
      final w = across * .28;
      final h = down * .28;
      final tile = Path()
        ..addPolygon([base, base + w, base + w + h, base + h], true);
      canvas.drawPath(tile, paint..color = stickerColors[colors[index]]!);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    face(
      canvas,
      const Offset(50, 5),
      const Offset(42, 22),
      const Offset(-42, 22),
      pattern,
    );
    face(
      canvas,
      const Offset(8, 27),
      const Offset(42, 22),
      const Offset(0, 46),
      'GGG.G.......'.substring(0, 9),
    );
    face(
      canvas,
      const Offset(50, 49),
      const Offset(42, -22),
      const Offset(0, 46),
      'RRR.R....',
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CubeThumbnailPainter oldDelegate) =>
      pattern != oldDelegate.pattern;
}

class LessonPicture extends StatelessWidget {
  const LessonPicture(
    this.label,
    this.pattern, {
    super.key,
    this.side,
    this.marked = const {},
  });

  final String label;
  final String pattern;
  final String? side;
  final Set<int> marked;

  Widget tile(String color, {bool outline = false}) => Container(
    width: 26,
    height: 26,
    margin: const EdgeInsets.all(2),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: stickerColors[color],
      borderRadius: BorderRadius.circular(4),
      border: outline ? Border.all(color: Colors.white, width: 2) : null,
    ),
    child: Text(
      color == '.' ? '' : color,
      style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = pattern.replaceAll(' ', '');
    final sideColors = side;

    return SizedBox(
      width: 120,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          for (var row = 0; row < 3; row++)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var column = 0; column < 3; column++)
                  tile(
                    colors[row * 3 + column],
                    outline: marked.contains(row * 3 + column),
                  ),
              ],
            ),
          if (sideColors != null) ...[
            const SizedBox(height: 5),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var index = 0; index < 3; index++) tile(sideColors[index]),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class LearningScreen extends StatelessWidget {
  const LearningScreen({super.key});

  static const lessons = [
    (
      'Move notation',
      'R, L, U, D, F, and B are right, left, up, down, front, and back. '
          'A letter means a clockwise turn while looking straight at that face. '
          'An apostrophe means counterclockwise, and 2 means a half turn.',
      [LessonPicture('F · Front face', 'GGG GGG GGG')],
    ),
    (
      'Beginner · White cross',
      'Make a daisy around the yellow center. Match each white edge’s side color '
          'to its side center. Turn that side 180° to move the white edge down.',
      [
        LessonPicture('Daisy · Yellow center', '.W. WYW .W.'),
        LessonPicture('Cross · White center', '.W. WWW .W.'),
      ],
    ),
    (
      'Beginner · White corners',
      'Keep white on the bottom. Put the matching slot at front-right and the '
          'white corner above it. Repeat R U R′ U′ until the corner is inserted.',
      [
        LessonPicture('Corner and slot', '..W .G. ...', marked: {2, 8}),
      ],
    ),
    (
      'Beginner · Middle-layer edges',
      'Find a top edge without yellow and match its front color to the front '
          'center. For the right slot, use U R U′ R′ U′ F′ U F. '
          'For the left slot, use U′ L′ U L U F U′ F′.',
      [
        LessonPicture('Insert to the right', '.G. .G. ...', marked: {1, 5}),
      ],
    ),
    (
      'Beginner · Yellow cross',
      'Hold yellow on top. Hold a line horizontally or hold an L with its yellow '
          'edges at the back and left. Apply F R U R′ U′ F′ and check the new pattern.',
      [
        LessonPicture('Horizontal line', '... YYY ...'),
        LessonPicture('Yellow cross', '.Y. YYY .Y.'),
      ],
    ),
    (
      'CFOP · Cross and F2L',
      'Build the cross, then pair each corner with its matching middle-layer edge. '
          'The outlined stickers show one inserted green-red pair from two sides.',
      [
        LessonPicture('Front view', '... .GG ..G', marked: {5, 8}),
        LessonPicture('Right view', '... RR. R..', marked: {3, 6}),
      ],
    ),
    (
      'CFOP · OLL and PLL',
      'OLL orients the top face. PLL moves those pieces to their correct positions. '
          'The small row shows the front side of the top layer.',
      [
        LessonPicture('After OLL', 'YYY YYY YYY', side: 'RGR'),
        LessonPicture('After PLL', 'YYY YYY YYY', side: 'GGG'),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Learning Mode')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        for (var index = 0; index < lessons.length; index++) ...[
          if (index == 0 || index == 5)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Text(
                index == 0 ? 'Beginner method' : 'CFOP',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              leading: CubeThumbnail(pattern: lessons[index].$3.first.pattern),
              title: Text(lessons[index].$1),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(lessons[index].$2),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 12,
                  children: lessons[index].$3,
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class BlindfoldScreen extends StatefulWidget {
  const BlindfoldScreen({super.key});

  @override
  State<BlindfoldScreen> createState() => _BlindfoldScreenState();
}

class _BlindfoldScreenState extends State<BlindfoldScreen> {
  static const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWX';
  final random = Random();
  final answer = TextEditingController();
  late String letters = generate();
  bool visible = true;
  String? result;

  String generate() =>
      List.generate(6, (_) => alphabet[random.nextInt(alphabet.length)]).join();

  void check() {
    final entered = answer.text.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (entered.isEmpty) return;
    setState(() {
      result = entered == letters ? 'Correct!' : 'The sequence was $letters.';
    });
  }

  @override
  void dispose() {
    answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Blindfold Mode')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Memorize the letters in pairs. Make a short story from the pairs.',
        ),
        const SizedBox(height: 16),
        if (visible) ...[
          Text(
            letters.split('').join('  '),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () => setState(() => visible = false),
            child: const Text('Hide letters'),
          ),
        ] else ...[
          TextField(
            controller: answer,
            decoration: const InputDecoration(labelText: 'Enter the sequence'),
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => check(),
          ),
          FilledButton(onPressed: check, child: const Text('Check answer')),
        ],
        if (result case final message?) Text(message),
        TextButton(
          onPressed: () => setState(() {
            letters = generate();
            answer.clear();
            visible = true;
            result = null;
          }),
          child: const Text('New exercise'),
        ),
      ],
    ),
  );
}

class Shop {
  const Shop(this.name, this.host, {this.woo = false});

  final String name;
  final String host;
  final bool woo;

  Uri catalog(String size) => woo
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

  Uri search(String size) => woo
      ? Uri.https(host, '/', {'s': size, 'post_type': 'product'})
      : Uri.https(host, '/search', {'q': size, 'type': 'product'});
}

const euShop = Shop('Cuboss', 'cuboss.com', woo: true);
const usShop = Shop('SpeedCubeShop', 'speedcubeshop.com');
const shops = {
  'European Union': [euShop],
  'United Kingdom': [Shop('KewbzUK', 'kewbz.co.uk')],
  'United States': [Shop('TheCubicle', 'www.thecubicle.com'), usShop],
  'Canada': [Shop('Cubing Out Loud', 'www.cubingoutloud.com')],
  'Australia': [Shop('Speedcube.com.au', 'www.speedcube.com.au')],
  'Other country': [euShop, usShop],
};

String deliveryRegion(String code) {
  const eu = {
    'AT',
    'BE',
    'BG',
    'HR',
    'CY',
    'CZ',
    'DK',
    'EE',
    'FI',
    'FR',
    'DE',
    'GR',
    'HU',
    'IE',
    'IT',
    'LV',
    'LT',
    'LU',
    'MT',
    'NL',
    'PL',
    'PT',
    'RO',
    'SK',
    'SI',
    'ES',
    'SE',
  };
  if (eu.contains(code)) return 'European Union';
  return switch (code) {
    'GB' => 'United Kingdom',
    'US' => 'United States',
    'CA' => 'Canada',
    'AU' => 'Australia',
    _ => 'Other country',
  };
}

typedef Product = ({String title, String shop, Uri url});

class CubeFinderScreen extends StatefulWidget {
  const CubeFinderScreen({super.key});

  @override
  State<CubeFinderScreen> createState() => _CubeFinderScreenState();
}

class _CubeFinderScreenState extends State<CubeFinderScreen> {
  final client = http.Client();
  String? region;
  String? location;
  String? status;
  String size = '3x3';
  bool busy = false;
  bool searched = false;
  List<Product> products = [];

  Future<void> locate() async {
    setState(() {
      busy = true;
      status = 'Getting your location…';
    });
    try {
      if (!kIsWeb) {
        if (!await Geolocator.isLocationServiceEnabled()) {
          throw StateError('Turn on device location or select a region below.');
        }
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission != LocationPermission.whileInUse &&
            permission != LocationPermission.always) {
          throw StateError(
            'Location access was denied. Select a region below.',
          );
        }
      }

      final point = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      final address = Uri.https(
        'api.bigdatacloud.net',
        '/data/reverse-geocode-client',
        {
          'latitude': point.latitude.toStringAsFixed(2),
          'longitude': point.longitude.toStringAsFixed(2),
          'localityLanguage': 'en',
        },
      );
      final response = await client
          .get(address)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200)
        throw StateError('Could not identify your country.');
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final code = (data['countryCode'] as String?)?.trim();
      if (code == null || code.isEmpty)
        throw StateError('Could not identify your country.');
      if (!mounted) return;

      final city = data['city'] as String?;
      final country = data['countryName'] as String? ?? code;
      final found = deliveryRegion(code.toUpperCase());
      setState(() {
        region = found;
        location = [
          if (city != null && city.isNotEmpty) city,
          country,
        ].join(', ');
      });
      await findProducts(found);
    } on StateError catch (error) {
      if (mounted) setState(() => status = error.message);
    } catch (_) {
      if (mounted)
        setState(
          () => status = 'Location is unavailable. Select a region below.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<List<Product>> loadShop(Shop shop, String selectedSize) async {
    try {
      final response = await client
          .get(shop.catalog(selectedSize))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return [];
      final json = jsonDecode(response.body);
      final entries = shop.woo
          ? json as List<dynamic>
          : (json as Map<String, dynamic>)['resources']['results']['products']
                as List<dynamic>;
      final results = <Product>[];
      final seen = <Uri>{};

      for (final item in entries.whereType<Map<String, dynamic>>()) {
        final title = item[shop.woo ? 'name' : 'title'] as String?;
        final path = item[shop.woo ? 'permalink' : 'url'] as String?;
        if (title == null || path == null) continue;
        final name = title
            .toLowerCase()
            .replaceAll('×', 'x')
            .replaceAll(RegExp(r'\s+'), '');
        if (!name.contains(selectedSize)) continue;

        final url = Uri.https(shop.host, '/').resolve(path);
        final sameHost =
            url.host.replaceFirst('www.', '') ==
            shop.host.replaceFirst('www.', '');
        final productPath = shop.woo
            ? url.path.startsWith('/shop/') || url.path.startsWith('/product/')
            : url.path.startsWith('/products/');
        if (url.scheme != 'https' ||
            !sameHost ||
            !productPath ||
            !seen.add(url))
          continue;

        results.add((title: title, shop: shop.name, url: url));
        if (results.length == 4) break;
      }
      return results;
    } catch (_) {
      return [];
    }
  }

  Future<void> findProducts(String selected) async {
    final selectedSize = size;
    setState(() {
      busy = true;
      searched = false;
      products = [];
      status = 'Checking retailer catalogs…';
    });
    final results = await Future.wait(
      shops[selected]!.map((shop) => loadShop(shop, selectedSize)),
    );
    if (!mounted) return;

    setState(() {
      busy = false;
      searched = true;
      products = results.expand((group) => group).toList();
      status = products.isEmpty
          ? 'No product links loaded. Open a retailer search below.'
          : 'Enter your postcode at checkout to check shipping and total cost.';
    });
  }

  Future<void> openLink(Uri url) async {
    try {
      if (await launchUrl(url)) return;
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Could not open this link.')));
  }

  @override
  void dispose() {
    client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = region;
    final detected = location;
    return Scaffold(
      appBar: AppBar(title: const Text('Cube Finder')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Find retailers for your delivery region. If you allow location '
            'access, BigDataCloud receives rounded coordinates to identify your country.',
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: busy ? null : locate,
            icon: const Icon(Icons.my_location),
            label: const Text('Use my location'),
          ),
          if (detected != null) ...[
            Text('Detected: $detected'),
            TextButton(
              onPressed: () => openLink(
                Uri.https('www.google.com', '/maps/search/', {
                  'api': '1',
                  'query': 'speedcube shops in $detected',
                }),
              ),
              child: const Text('Search for local pickup on Maps'),
            ),
          ],
          DropdownButtonFormField<String>(
            key: ValueKey(region),
            initialValue: region,
            decoration: const InputDecoration(labelText: 'Delivery region'),
            items: [
              for (final name in shops.keys)
                DropdownMenuItem(value: name, child: Text(name)),
            ],
            onChanged: busy
                ? null
                : (value) => setState(() {
                    region = value;
                    location = null;
                    searched = false;
                    products = [];
                    status = null;
                  }),
          ),
          DropdownButtonFormField<String>(
            initialValue: size,
            decoration: const InputDecoration(labelText: 'Cube size'),
            items: [
              for (final name in ['2x2', '3x3', '4x4'])
                DropdownMenuItem(
                  value: name,
                  child: Text(name.replaceAll('x', '×')),
                ),
            ],
            onChanged: busy
                ? null
                : (value) {
                    if (value == null) return;
                    setState(() {
                      size = value;
                      searched = false;
                      products = [];
                      status = null;
                    });
                  },
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: busy || selected == null
                ? null
                : () => findProducts(selected),
            child: const Text('Find cube links'),
          ),
          if (busy) const LinearProgressIndicator(),
          if (status case final message?)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(message),
            ),
          for (final product in products)
            Card(
              child: ListTile(
                title: Text(product.title),
                subtitle: Text(product.shop),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => openLink(product.url),
              ),
            ),
          if (searched && selected != null)
            for (final shop in shops[selected]!)
              TextButton(
                onPressed: () => openLink(shop.search(size)),
                child: Text('Search ${shop.name}'),
              ),
          CubePreferences(key: ValueKey(size), size: size),
        ],
      ),
    );
  }
}

class CubePreferences extends StatefulWidget {
  const CubePreferences({super.key, required this.size});

  final String size;

  @override
  State<CubePreferences> createState() => _CubePreferencesState();
}

class _CubePreferencesState extends State<CubePreferences> {
  static const options = {
    'Budget': ['Under €20', '€20–€40', 'Over €40'],
    'Speed': ['Slow', 'Balanced', 'Fast'],
    'Control': ['High', 'Low'],
    'Stability': ['High', 'Low'],
    'Magnets': ['Yes', 'No', 'No preference'],
  };

  final choices = {
    for (final entry in options.entries) entry.key: entry.value.first,
  };

  String? recommendation;
  bool loading = false;

  Future<void> recommend() async {
    setState(() => loading = true);
    int? ao5;
    try {
      ao5 = averageOf(await readSolves(), 5);
    } catch (_) {}
    if (!mounted) return;

    final magnets = switch (choices['Magnets']) {
      'Yes' => 'with magnets',
      'No' => 'without magnets',
      _ => 'with or without magnets',
    };
    final control = choices['Control'] == 'High'
        ? 'easy to control'
        : 'light to turn';
    final stability = choices['Stability'] == 'High' ? 'stable' : 'flexible';
    final speed = choices['Speed']!.toLowerCase();
    final tip = widget.size == '3x3' && ao5 != null
        ? ' Your latest Ao5 is ${timeText(ao5)}. Compare it with timed drills on a new cube.'
        : '';

    setState(() {
      loading = false;
      recommendation =
          'Try a ${widget.size} cube $magnets with a $speed turning speed '
          'that feels $control and $stability. Use your ${choices['Budget']} budget '
          'when comparing stores and shipping.$tip';
    });
  }

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      title: const Text('Cube preferences'),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        for (final option in options.entries)
          DropdownButtonFormField<String>(
            initialValue: choices[option.key],
            decoration: InputDecoration(labelText: option.key),
            items: [
              for (final value in option.value)
                DropdownMenuItem(value: value, child: Text(value)),
            ],
            onChanged: loading
                ? null
                : (value) {
                    if (value == null) return;
                    setState(() {
                      choices[option.key] = value;
                      recommendation = null;
                    });
                  },
          ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: loading ? null : recommend,
          child: const Text('Get recommendation'),
        ),
        if (recommendation case final message?)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(message),
          ),
      ],
    ),
  );
}

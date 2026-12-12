import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

// CFOP sequences adapted from Cube Algs, https://github.com/rikuto-mikado/cube-algs
// MIT License, Copyright (c) 2026 Rikuto
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

// CubeMaster arcade patch v2
const _navy = Color(0xFF142549);
const _ice = Color(0xFFE2F1FF);
const _lime = Color(0xFFBBFB58);
const _sky = Color(0xFF7AB6FF);

// CubeMaster appearance v3
  ThemeData cubeMasterAppearance(BuildContext context) {
    const background = Color(0xFF10141D);
    const surface = Color(0xFF1A2130);
    const border = Color(0xFF303B4C);
    final inherited = Theme.of(context);
    final base = inherited.brightness == Brightness.dark
        ? inherited
        : ThemeData(
            colorScheme: const ColorScheme.dark(
              primary: _lime,
              onPrimary: background,
              secondary: _sky,
              surface: surface,
              onSurface: _ice,
              outline: border,
            ),
          );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: border),
    );
    return base.copyWith(
      scaffoldBackgroundColor: background,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: background,
        foregroundColor: _ice,
        titleTextStyle: const TextStyle(
          fontSize: 24, color: _ice,
        ),
      ),
      cardTheme: base.cardTheme.copyWith(
        color: surface,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: border),
          borderRadius: BorderRadius.circular(17),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: surface,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: _lime, width: 2),
        ),
      ),
    );
  }

  Widget cubeMasterHeading(String text) => _Headline(text, size: 24);

  Widget arcadeBuilder(BuildContext context, Widget? child) {
  final old = Theme.of(context);
  const label = TextStyle(fontWeight: FontWeight.w900, fontSize: 16);
  return Theme(
    data: old.copyWith(
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 58),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: label,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          side: const BorderSide(color: _sky, width: 1.5),
          textStyle: label,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    ),
    child: child ?? const SizedBox.shrink(),
  );
}

class _Headline extends StatelessWidget {
  const _Headline(this.text, {this.size = 26, this.color = _ice});
  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: size,
      height: 1.06,
      fontWeight: FontWeight.w900,
      fontFamilyFallback: const ['Arial Black', 'Roboto'],
      letterSpacing: .35,
    );
    return Stack(
      children: [
        ExcludeSemantics(
          child: RichText(
            textScaler: MediaQuery.textScalerOf(context),
            text: TextSpan(
              text: text,
              style: style.copyWith(
                foreground: Paint()
                  ..color = _navy
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = size >= 48 ? 6 : 3.5
                  ..strokeJoin = StrokeJoin.round,
              ),
            ),
          ),
        ),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color, Color.lerp(color, _navy, .32)!],
          ).createShader(rect),
          child: Text(text, style: style.copyWith(color: Colors.white)),
        ),
      ],
    );
  }
}

class ArcadeFeature extends StatelessWidget {
  const ArcadeFeature({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
  });
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final tint = switch (title) {
      'Battle Royale' || 'Local' => _lime,
      'Scramble Generator' => const Color(0xFFC5AEFF),
      'Statistics' => const Color(0xFF80E4C0),
      _ => _sky,
    };
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tint.withValues(alpha: .38), width: 1.3),
      ),
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF1A2130),
              Color.alphaBlend(
                tint.withValues(alpha: .15),
                const Color(0xFF1A2130),
              ),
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
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [Color(0xEFFFFFFF), Color(0x26FFFFFF)],
                  ).createShader(rect),
                  child: Icon(
                    icon,
                    size: 78,
                    color: tint.withValues(alpha: .44),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 68, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Headline(title, size: 24),
                    if (subtitle case final description?) ...[
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: const TextStyle(color: Color(0xFFBAC8DF)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Victory extends StatelessWidget {
  const _Victory(this.player, this.time);
  final int player;
  final String time;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF263B59), Color(0xFF254238)],
      ),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: _lime.withValues(alpha: .66), width: 1.5),
    ),
    child: Stack(
      children: [
        const PositionedDirectional(
          end: 0,
          bottom: 0,
          child: Icon(
            Icons.emoji_events_outlined,
            size: 103,
            color: Color(0x5CBBFB58),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FittedBox(
              fit: BoxFit.scaleDown,
              child: _Headline('WINNER', size: 60, color: _lime),
            ),
            const SizedBox(height: 10),
            Text(
              'Player $player wins!',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              time,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ],
    ),
  );
}

typedef _DemoCase = (String name, String algorithm);
typedef _Topic = (
  String name,
  String guide,
  String target,
  String done,
  List<_DemoCase> cases,
);

List<_DemoCase> _rows(String table, {String prefix = '', bool perm = false}) {
  final cases = <_DemoCase>[];
  for (final row in table.trim().split('\n')) {
    final split = row.lastIndexOf('|');
    final name = row.substring(0, split);
    final title = perm
        ? '${name[0].toUpperCase()}${name.substring(1)}-Perm'
        : '$prefix$name';
    cases.add((title, row.substring(split + 1)));
  }
  return cases;
}

const _sune = "R U R' U R U2 R'";
const _tPerm = "R U R' U' R' F R2 U' R' U' R U R' F'";
const _hPerm = "M2 U M2 U2 M2 U M2";
const _yPerm = "F R U' R' U' R U R' F' R U R' U' R' F R F'";

const _edgeCases = <_DemoCase>[
  ('Horizontal line', "F R U R' U' F'"),
  ('L shape · front and right', "f R U R' U' f'"),
  ('Dot', "F R U R' U' F' f R U R' U' f'"),
];

final _allOll = _rows(_ollTable, prefix: 'OLL ');
final _allPll = _rows(_pllTable, perm: true);

final _topics = <_Topic>[
  (
    'Move notation',
    r"""1. Keep the whole cube still. R means the right face.
2. Look straight at the face you turn to tell clockwise from counterclockwise.
3. An apostrophe reverses the turn. 2 means turn the face halfway around.""",
    '',
    'The selected turn is complete.',
    [('Clockwise', 'R'), ('Counterclockwise', "R'"), ('Half turn', 'R2')],
  ),
  (
    'White cross · Make a daisy',
    r"""1. Hold the yellow center on top.
2. Find a piece with two stickers, one of them white. That is a white edge.
3. Turn the top so an empty space is where the white sticker will come up. Bring the edge into that space.
Watch the right face lift the last petal in this example.""",
    "L U L' U' L2 B2 R2 F2 U",
    'The daisy is ready.',
    [('Bring up the last petal', 'R')],
  ),
  (
    'White cross · Match and turn down',
    r"""1. Keep the yellow center on top. Pick one white petal.
2. Turn the top until the petal's other sticker matches the center below it.
3. Turn that whole side halfway around. The white edge goes to the bottom.
Look for a match again before turning down each remaining petal.""",
    "L U L' U'",
    'The white cross is on the bottom and its sides match the centers.',
    [('From daisy to white cross', "U' F2 R2 B2 L2")],
  ),
  (
    'White corners',
    r"""1. Keep the white cross on the bottom. Find a white corner and check its other two colors.
2. Find the gap between those two centers. Hold the gap at front-right and place the corner directly above it.
3. Do R U R′ U′. Check the corner after all four moves and repeat if needed.""",
    "L U L' U'",
    'The front-right corner is inserted. Repeat for the other corners.',
    [
      ('White faces right · 1 repeat', "R U R' U'"),
      ('White faces up · 3 repeats', "R U R' U' R U R' U' R U R' U'"),
      (
        'White faces front · 5 repeats',
        "R U R' U' R U R' U' R U R' U' R U R' U' R U R' U'",
      ),
    ],
  ),
  (
    'Middle-layer edges',
    r"""1. Keep the white layer on the bottom. Find a top edge that has no yellow.
2. Turn the top to match the edge's front sticker with the center directly below it.
3. Check the sticker facing up. If it matches the right center, pick Right. If it matches the left center, pick Left.
The first move sends the edge away from its slot. Watch how the remaining turns bring it back into place.""",
    "y2 U R U' R' U' F' U F y2",
    'The edge is inserted.',
    [
      ('Insert to the right', "U R U' R' U' F' U F"),
      ('Insert to the left', "U' L' U L U F U' F'"),
    ],
  ),
  (
    'Yellow cross',
    'Hold yellow up and match the yellow edge pattern.',
    _sune,
    'All four yellow edges face up. Next: Two-look OLL · Corners.',
    _edgeCases,
  ),
  (
    'F2L basics',
    'Practice inserting a corner and edge that are already paired above the front-right slot.',
    _sune,
    'The pair is inserted. The last layer stays unfinished.',
    [
      ('Insert a pair from the right', "R U R'"),
      ('Insert a pair from the front', "F' U' F"),
    ],
  ),
  (
    'One-look OLL',
    'Hold yellow up. Match its pattern across the top and the four sides.',
    _tPerm,
    'The yellow face is oriented. The side pieces still need PLL.',
    _allOll,
  ),
  (
    'Two-look OLL · Edges',
    'Orient only the four yellow edges. Skip this if the yellow cross is ready.',
    _sune,
    'The cross is ready. Continue with Two-look OLL · Corners.',
    _edgeCases,
  ),
  (
    'Two-look OLL · Corners',
    'Start with a yellow cross and match this corner pattern.',
    _tPerm,
    'The yellow face is oriented. Continue with PLL.',
    _allOll.sublist(20, 27),
  ),
  (
    'One-look PLL',
    'Match the side colors across the top layer. The yellow face already points up.',
    '',
    'The last-layer pieces are in place.',
    _allPll,
  ),
  (
    'Two-look PLL · Corners',
    'Start with all yellow up. Identify an adjacent or a diagonal swap.',
    _hPerm,
    'The corners are in place. Continue with Two-look PLL · Edges.',
    [('Adjacent corner swap', _tPerm), ('Diagonal corner swap', _yPerm)],
  ),
  (
    'Two-look PLL · Edges',
    'The corners are in place. Match the remaining side edge colors.',
    '',
    'The last-layer edges are in place.',
    _allPll.take(4).toList(),
  ),
];

class UpgradeLearning extends StatelessWidget {
  const UpgradeLearning({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const _Headline('Learning Mode')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        for (final topic in _topics)
          ArcadeFeature(
            title: topic.$1,
            subtitle: '${topic.$5.length} cases',
            icon: Icons.view_in_ar_outlined,
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => _CasePicker(topic))),
          ),
      ],
    ),
  );
}

class _CasePicker extends StatelessWidget {
  const _CasePicker(this.topic);
  final _Topic topic;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(topic.$1)),
    body: ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: topic.$5.length,
      itemBuilder: (context, index) {
        final (name, algorithm) = topic.$5[index];
        return Card(
          child: ListTile(
            leading: CustomPaint(
              size: const Size.square(42),
              painter: _Pattern(
                _Cube(
                  _learningSetup(
                    topic.$3,
                    algorithm,
                    topic.$1 == 'Move notation',
                  ),
                ),
                topic.$1.contains('OLL') || topic.$1 == 'Yellow cross',
              ),
            ),
            title: Text(name),
            trailing: const Icon(Icons.play_arrow_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CubeMovesScreen(
                  title: name,
                  sequence: algorithm,
                  guide: topic.$2,
                  target: topic.$3,
                  completed: topic.$4,
                  startsSolved: topic.$1 == 'Move notation',
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _LessonTurn {
  const _LessonTurn(this.axis, this.layers);
  final _Point axis;
  final int layers;

  factory _LessonTurn.read(String move) {
    final letter = move[0];
    final upper = letter.toUpperCase();
    final index = _faces.indexOf(upper);
    final (face, mask) = switch (letter) {
      'M' => (2, 2),
      'E' => (1, 2),
      'S' => (4, 2),
      'x' => (3, 7),
      'y' => (0, 7),
      'z' => (4, 7),
      _ => (index, letter == upper ? 4 : 6),
    };
    return _LessonTurn(_axes[face], mask);
  }

  bool affects(double p) {
    final layer = p < -.5
        ? 0
        : p > .5
        ? 2
        : 1;
    return (layers & (1 << layer)) != 0;
  }
}

const _ollTable = """
1|R U2 R2 F R F' U2 R' F R F'
2|F R U R' U' F' f R U R' U' f'
3|f R U R' U' f' U' F R U R' U' F'
4|f R U R' U' f' U F R U R' U' F'
5|r' U2 R U R' U r
6|r U2 R' U' R U' r'
7|r U R' U R U2 r'
8|l' U' L U' L' U2 l
9|R U R' U' R' F R2 U R' U' F'
10|R U R' U R' F R F' R U2 R'
11|r U R' U R' F R F' R U2 r'
12|M' R' U' R U' R' U2 R U' M
13|F U R U' R2 F' R U R U' R'
14|R' F R U R' F' R F U' F'
15|l' U' l L' U' L U l' U l
16|r U r' R U R' U' r U' r'
17|R U R' U R' F R F' U2 R' F R F'
18|r U R' U R U2 r2 U' R U' R' U2 r
19|M U R U R' U' M' R' F R F'
20|r U R' U' M2 U R U' R' U' M'
21|R U2 R' U' R U R' U' R U' R'
22|R U2 R2 U' R2 U' R2 U2 R
23|R2 D' R U2 R' D R U2 R
24|r U R' U' r' F R F'
25|F' r U R' U' r' F R
26|R U2 R' U' R U' R'
27|R U R' U R U2 R'
28|r U R' U' M U R U' R'
29|R U R' U' R U' R' F' U' F R U R'
30|F R' F R2 U' R' U' R U R' F2
31|R' U' F U R U' R' F' R
32|L U F' U' L' U L F L'
33|R U R' U' R' F R F'
34|R U R2 U' R' F R U R U' F'
35|R U2 R2 F R F' R U2 R'
36|L' U' L U' L' U L U L F' L' F
37|F R' F' R U R U' R'
38|R U R' U R U' R' U' R' F R F'
39|L F' L' U' L U F U' L'
40|R' F R U R' U' F' U R
41|R U R' U R U2 R' F R U R' U' F'
42|R' U' R U' R' U2 R F R U R' U' F'
43|F' U' L' U L F
44|F U R U' R' F'
45|F R U R' U' F'
46|R' U' R' F R F' U R
47|R' U' R' F R F' R' F R F' U R
48|F R U R' U' R U R' U' F'
49|r U' r2 U r2 U r2 U' r
50|r' U r2 U' r2 U' r2 U r'
51|f R U R' U' R U R' U' f'
52|R U R' U R U' B U' B' R'
53|l' U2 L U L' U' L U L' U l
54|r U2 R' U' R U R' U R U' r'
55|R' F R U R U' R2 F' R2 U' R' U R U R'
56|r' U' r U' R' U R U' R' U R r' U r
57|R U R' U' M' U R U' r'
""";

const _pllTable = """
ua|M2 U M U2 M' U M2
ub|M2 U' M U2 M' U' M2
h|M2 U M2 U2 M2 U M2
z|M' U M2 U M2 U M' U2 M2
aa|x R' U R' D2 R U' R' D2 R2 x'
ab|x R2 D2 R U R' D2 R U' R x'
e|x' R U' R' D R U R' D' R U R' D R U' R' D' x
t|R U R' U' R' F R2 U' R' U' R U R' F'
f|R' U' F' R U R' U' R' F R2 U' R' U' R U R' U R
ja|x R2 F R F' R U2 r' U r U2 x'
jb|R U R' F' R U R' U' R' F R2 U' R' U'
ra|R U' R' U' R U R D R' U' R D' R' U2 R'
rb|R2 F R U R U' R' F' R U2 R' U2 R
v|R' U R' U' y R' F' R2 U' R' U R' F R F y'
y|F R U' R' U' R U R' F' R U R' U' R' F R F'
na|R U R' U R U R' F' R U R' U' R' F R2 U' R' U2 R U' R'
nb|R' U R U' R' F' U' F R U R' F R' F' R U' R
ga|R2 U R' U R' U' R U' R2 U' D R' U R D'
gb|R' U' R U D' R2 U R' U R U' R U' R2 D
gc|R2 U' R U' R U R' U R2 U D' R U' R' D
gd|R U R' U' D R2 U' R U' R' U R' U R2 D'
""";

List<String> _learningSetup(
  String target,
  String algorithm,
  bool startsSolved,
) => [
  if (target.isNotEmpty) ...target.split(' '),
  if (!startsSolved) ...algorithm.split(' ').reversed.map(_inverse),
];

class _Pattern extends CustomPainter {
  const _Pattern(this.cube, this.yellowOnly);
  final _Cube cube;
  final bool yellowOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 5;
    final paint = Paint();

    void tile(int face, int cell, double x, double y, double w, double h) {
      final color = cube.color(face, cell);
      paint.color = yellowOnly && color != _colors.first
          ? const Color(0xFF48566F)
          : color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x * unit, y * unit, w * unit, h * unit),
          Radius.circular(unit * .16),
        ),
        paint,
      );
    }

    for (var i = 0; i < 9; i++) {
      tile(0, i, 1.0 + i % 3, 1.0 + i ~/ 3, .88, .88);
    }
    for (var i = 0; i < 3; i++) {
      tile(5, 2 - i, 1.0 + i, .38, .88, .46);
      tile(4, i, 1.0 + i, 4.05, .88, .46);
      tile(2, i, .38, 1.0 + i, .46, .88);
      tile(3, 2 - i, 4.05, 1.0 + i, .46, .88);
    }
  }

  @override
  bool shouldRepaint(covariant _Pattern old) =>
      old.cube != cube || old.yellowOnly != yellowOnly;
}

typedef _Point = (double x, double y, double z);
typedef _Sticker = (_Point position, _Point normal);

const _faces = 'UDLRFB';
const _axes = <_Point>[
  (0, 1, 0),
  (0, -1, 0),
  (-1, 0, 0),
  (1, 0, 0),
  (0, 0, 1),
  (0, 0, -1),
];
const _colors = [
  Color(0xFFFFCF5E),
  Color(0xFFF9F7EE),
  Color(0xFFFF9A5A),
  Color(0xFFF0676A),
  Color(0xFF53CB80),
  Color(0xFF639AFF),
];

_Point _position(int face, double row, double column, double radius) =>
    switch (face) {
      0 => (column, radius, row),
      1 => (column, -radius, -row),
      2 => (-radius, -row, column),
      3 => (radius, -row, -column),
      4 => (column, -row, radius),
      _ => (-column, -row, -radius),
    };

double _dot(_Point a, _Point b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;

_Point _rotate(_Point p, _Point axis, double angle) {
  final (x, y, z) = p;
  final (a, b, c) = axis;
  final sine = sin(angle);
  final cosine = cos(angle);
  final parallel = _dot(p, axis) * (1 - cosine);
  return (
    x * cosine + (b * z - c * y) * sine + a * parallel,
    y * cosine + (c * x - a * z) * sine + b * parallel,
    z * cosine + (a * y - b * x) * sine + c * parallel,
  );
}

_Point _snap(_Point p) =>
    (p.$1.roundToDouble(), p.$2.roundToDouble(), p.$3.roundToDouble());

double _angle(String move) =>
    -pi /
    2 *
    (move.endsWith('2')
        ? 2
        : move.endsWith("'")
        ? -1
        : 1);

String _inverse(String move) => move.endsWith('2')
    ? move
    : move.endsWith("'")
    ? move[0]
    : "$move'";

class _Cube {
  _Cube(Iterable<String> moves) {
    for (var face = 0; face < 6; face++) {
      for (var cell = 0; cell < 9; cell++) {
        stickers[(_cell(face, cell), _axes[face])] = face;
      }
    }
    for (final move in moves) {
      final turn = _LessonTurn.read(move);
      final axis = turn.axis;
      final next = <_Sticker, int>{};
      for (final entry in stickers.entries) {
        final (point, normal) = entry.key;
        final key = turn.affects(_dot(point, axis))
            ? (
                _snap(_rotate(point, axis, _angle(move))),
                _snap(_rotate(normal, axis, _angle(move))),
              )
            : entry.key;
        next[key] = entry.value;
      }
      stickers
        ..clear()
        ..addAll(next);
    }
  }

  final stickers = <_Sticker, int>{};

  static _Point _cell(int face, int cell) =>
      _position(face, (cell ~/ 3 - 1).toDouble(), (cell % 3 - 1).toDouble(), 1);

  Color color(int face, int cell) =>
      _colors[stickers[(_cell(face, cell), _axes[face])]!];
}

class CubeMovesScreen extends StatefulWidget {
  const CubeMovesScreen({
    super.key,
    required this.title,
    required this.sequence,
    required this.guide,
    required this.target,
    required this.completed,
    required this.startsSolved,
  });
  final String title;
  final String sequence;
  final String guide;
  final String target;
  final String completed;
  final bool startsSolved;

  @override
  State<CubeMovesScreen> createState() => _CubeMovesState();
}

class _CubeMovesState extends State<CubeMovesScreen>
    with SingleTickerProviderStateMixin {
  late final animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final moves = widget.sequence.split(' ');
  late final startMoves = _learningSetup(
    widget.target,
    widget.sequence,
    widget.startsSolved,
  );
  late _Cube cube = _at(0);
  int step = 0;
  bool turning = false;
  bool playing = false;
  double yaw = -.62;
  double pitch = .52;

  _Cube _at(int target) => _Cube([...startMoves, ...moves.take(target)]);

  void seek(int target) {
    setState(() {
      step = target;
      cube = _at(step);
    });
  }

  Future<void> next() async {
    if (turning || step >= moves.length) return;
    animation.duration = Duration(
      milliseconds: moves[step].endsWith('2') ? 3200 : 2200,
    );
    animation.value = 0;
    setState(() => turning = true);
    try {
      await animation.forward().orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    setState(() {
      cube = _at(++step);
      turning = false;
    });
  }

  Future<void> play() async {
    if (playing || turning) return;
    if (step == moves.length) seek(0);
    setState(() => playing = true);
    while (mounted && playing && step < moves.length) {
      await next();
      if (mounted && playing) {
        await Future<void>.delayed(const Duration(milliseconds: 850));
      }
    }
    if (mounted) setState(() => playing = false);
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = step == moves.length;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            done
                ? 'Step complete'
                : 'Move ${step + 1} of ${moves.length} · ${moves[step]}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(widget.guide),
          const SizedBox(height: 8),
          Text(done ? widget.completed : _slowLessonCue(moves[step])),
          const SizedBox(height: 12),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanUpdate: (event) => setState(() {
              yaw += event.delta.dx * .014;
              pitch = (pitch + event.delta.dy * .014)
                  .clamp(-1.5, 1.5)
                  .toDouble();
            }),
            child: SizedBox(
              height: 280,
              child: AnimatedBuilder(
                animation: animation,
                builder: (context, child) => CustomPaint(
                  painter: _CubePainter(
                    cube,
                    yaw,
                    pitch,
                    turning ? moves[step] : null,
                    animation.value,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.sequence,
            style: const TextStyle(fontFamily: 'monospace'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: turning || playing || step == 0
                    ? null
                    : () => seek(step - 1),
                child: const Text('Previous'),
              ),
              FilledButton(
                onPressed: turning || playing || done ? null : next,
                child: const Text('Next turn'),
              ),
              OutlinedButton(
                onPressed: playing
                    ? () => setState(() => playing = false)
                    : turning
                    ? null
                    : play,
                child: Text(playing ? 'Pause' : 'Play'),
              ),
              TextButton(
                onPressed: turning || playing ? null : () => seek(0),
                child: const Text('Reset'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CubePainter extends CustomPainter {
  const _CubePainter(this.cube, this.yaw, this.pitch, this.move, this.fraction);
  final _Cube cube;
  final double yaw;
  final double pitch;
  final String? move;
  final double fraction;

  _Point camera(_Point p) =>
      _rotate(_rotate(p, (0, 1, 0), yaw), (1, 0, 0), pitch);

  @override
  void paint(Canvas canvas, Size size) {
    final operation = move;
    final turn = operation == null ? null : _LessonTurn.read(operation);
    final axis = turn?.axis;
    final angle = operation == null ? 0.0 : _angle(operation) * fraction;
    final scale = min(size.width, size.height) / 5.9;
    final origin = size.center(Offset.zero);
    Offset project(_Point point) =>
        origin + Offset(point.$1, -point.$2) * (scale * 8 / (8 - point.$3));

    final faces = <(double, Color, Path, Path)>[];
    for (var face = 0; face < 6; face++) {
      for (var cell = 0; cell < 9; cell++) {
        final row = (cell ~/ 3 - 1).toDouble();
        final column = (cell % 3 - 1).toDouble();
        final center = _position(face, row, column, 1.5);
        final turnAxis =
            axis != null && (turn?.affects(_dot(center, axis)) ?? false)
            ? axis
            : null;
        _Point view(_Point p) =>
            camera(turnAxis == null ? p : _rotate(p, turnAxis, angle));
        if (view(_axes[face]).$3 <= .001) continue;

        Path square(double radius) => Path()
          ..addPolygon([
            for (final (dy, dx) in [
              (-radius, -radius),
              (-radius, radius),
              (radius, radius),
              (radius, -radius),
            ])
              project(view(_position(face, row + dy, column + dx, 1.5))),
          ], true);

        faces.add((
          view(center).$3,
          cube.color(face, cell),
          square(.5),
          square(.423),
        ));
      }
    }

    faces.sort((a, b) => a.$1.compareTo(b.$1));
    final paint = Paint();
    for (final (_, color, plastic, sticker) in faces) {
      canvas.drawPath(plastic, paint..color = const Color(0xFF090D16));
      canvas.drawPath(sticker, paint..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _CubePainter old) =>
      cube != old.cube ||
      yaw != old.yaw ||
      pitch != old.pitch ||
      move != old.move ||
      fraction != old.fraction;
}

class _BattleLink {
  _BattleLink(this.onOpen, this.onClosed, this.onMessage);
  final VoidCallback onOpen;
  final VoidCallback onClosed;
  final void Function(Map<String, dynamic>) onMessage;

  RTCPeerConnection? peer;
  RTCDataChannel? channel;
  bool closed = false;
  bool ready = false;

  Future<RTCPeerConnection> create() async {
    final connection = await createPeerConnection({
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
      ],
    });
    if (closed) {
      await connection.close();
      throw StateError('Room closed');
    }
    peer = connection;
    connection.onDataChannel = attach;
    connection.onConnectionState = (state) {
      if (!closed &&
          state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        onClosed();
      }
    };
    return connection;
  }

  void attach(RTCDataChannel data) {
    if (closed) {
      unawaited(data.close());
      return;
    }
    channel = data;
    void change(RTCDataChannelState state) {
      if (closed) return;
      if (state == RTCDataChannelState.RTCDataChannelOpen && !ready) {
        ready = true;
        onOpen();
      } else if (state == RTCDataChannelState.RTCDataChannelClosed) {
        ready = false;
        onClosed();
      }
    }

    data.onDataChannelState = change;
    data.onMessage = (message) {
      if (closed || message.isBinary || message.text.length > 4096) return;
      try {
        final decoded = jsonDecode(message.text);
        if (decoded is Map<String, dynamic>) onMessage(decoded);
      } on FormatException {
        return;
      }
    };
    if (data.state case final state?) change(state);
  }

  Future<String> host() async {
    final rtc = await create();
    attach(
      await rtc.createDataChannel('cubemaster-battle', RTCDataChannelInit()),
    );
    return publish(rtc, await rtc.createOffer());
  }

  Future<String> join(String code) async {
    final offer = decode(code, 'offer');
    final rtc = await create();
    await rtc.setRemoteDescription(offer);
    return publish(rtc, await rtc.createAnswer());
  }

  Future<void> connect(String code) async {
    final rtc = peer;
    if (rtc == null) throw StateError('Create a room first');
    await rtc.setRemoteDescription(decode(code, 'answer'));
  }

  Future<String> publish(
    RTCPeerConnection rtc,
    RTCSessionDescription description,
  ) async {
    final done = Completer<void>();
    rtc.onIceGatheringState = (state) {
      if (state == RTCIceGatheringState.RTCIceGatheringStateComplete &&
          !done.isCompleted) {
        done.complete();
      }
    };
    await rtc.setLocalDescription(description);
    if (await rtc.getIceGatheringState() !=
        RTCIceGatheringState.RTCIceGatheringStateComplete) {
      await done.future.timeout(const Duration(seconds: 8), onTimeout: () {});
    }
    final local = await rtc.getLocalDescription();
    if (local?.sdp == null) throw StateError('No connection code');
    return base64UrlEncode(
      utf8.encode(jsonEncode({'sdp': local!.sdp, 'type': local.type})),
    );
  }

  RTCSessionDescription decode(String code, String expected) {
    final clean = code.trim().replaceAll(RegExp(r'\s+'), '');
    if (clean.isEmpty || clean.length > 24000) {
      throw const FormatException('Invalid code');
    }
    final data = jsonDecode(utf8.decode(base64Url.decode(clean)));
    if (data is! Map<String, dynamic> ||
        data['type'] != expected ||
        data['sdp'] is! String) {
      throw const FormatException('Invalid code');
    }
    return RTCSessionDescription(data['sdp'] as String, expected);
  }

  void send(Map<String, Object> message) {
    final data = channel;
    if (!closed && ready && data != null) unawaited(sendMessage(data, message));
  }

  Future<void> sendMessage(
    RTCDataChannel data,
    Map<String, Object> message,
  ) async {
    try {
      await data.send(RTCDataChannelMessage(jsonEncode(message)));
    } catch (_) {
      if (!closed) onClosed();
    }
  }

  void close() {
    closed = true;
    final rtc = peer;
    if (rtc != null) unawaited(rtc.close());
  }
}

enum _Stage { mode, lobby, scramble, inspection, clocks, result }

String _time(int milliseconds) {
  final minutes = (milliseconds ~/ 60000).toString().padLeft(2, '0');
  final seconds = (milliseconds ~/ 1000 % 60).toString().padLeft(2, '0');
  final hundredths = (milliseconds ~/ 10 % 100).toString().padLeft(2, '0');
  return '$minutes:$seconds.$hundredths';
}

class BattleRoyaleScreen extends StatefulWidget {
  const BattleRoyaleScreen({super.key});

  @override
  State<BattleRoyaleScreen> createState() => _BattleState();
}

class _BattleState extends State<BattleRoyaleScreen> {
  final input = TextEditingController();
  _Stage stage = _Stage.mode;
  _BattleLink? link;
  Timer? ticker;
  Timer? judge;
  List<String> moves = [];
  bool host = true;
  bool busy = false;
  bool connected = false;
  bool localReady = false;
  bool remoteReady = false;
  int inspection = 0;
  int round = 0;
  int inspectAt = 0;
  int startAt = 0;
  int clockOffset = 0;
  int? mine;
  int? theirs;
  int? winner;
  int? winningTime;
  String? outgoing;
  String? status;

  bool get online => link != null;
  int get now => DateTime.now().millisecondsSinceEpoch;
  int get clock => now + clockOffset;

  void newRound() {
    ticker?.cancel();
    judge?.cancel();
    final random = Random();
    final scramble = <String>[];
    var axis = -1;
    while (scramble.length < 20) {
      final face = random.nextInt(6);
      if (face ~/ 2 == axis) continue;
      axis = face ~/ 2;
      scramble.add(_faces[face] + ['', "'", '2'][random.nextInt(3)]);
    }

    setState(() {
      round++;
      moves = scramble;
      localReady = remoteReady = false;
      mine = theirs = winner = winningTime = null;
      stage = _Stage.scramble;
    });
    link?.send({'kind': 'scramble', 'round': round, 'moves': moves});
  }

  void leave({String? message}) {
    ticker?.cancel();
    judge?.cancel();
    link?.close();
    input.clear();
    setState(() {
      link = null;
      stage = _Stage.mode;
      host = true;
      busy = connected = false;
      clockOffset = round = 0;
      outgoing = null;
      status = message;
    });
  }

  void opened() {
    if (!mounted || !online) return;
    setState(() {
      connected = true;
      status = 'Connected. Synchronizing…';
    });
    if (!host) link!.send({'kind': 'ping', 'sent': now});
  }

  void disconnected() {
    if (mounted && online) {
      leave(message: 'Connection lost. Create a new invitation.');
    }
  }

  Future<void> setup(String action) async {
    final previous = link;
    final current = action == 'connect'
        ? previous
        : _BattleLink(opened, disconnected, receive);
    if (current == null) return;
    if (action != 'connect') previous?.close();

    setState(() {
      link = current;
      busy = true;
      if (action != 'connect') {
        host = action == 'host';
        outgoing = null;
      }
      status = action == 'connect' ? 'Connecting…' : 'Generating code…';
    });

    try {
      String? code;
      if (action == 'host') {
        code = await current.host();
      } else if (action == 'join') {
        code = await current.join(input.text);
      } else {
        await current.connect(input.text);
      }
      if (!mounted || link != current) return;
      setState(() {
        if (code != null) outgoing = code;
        if (stage == _Stage.lobby) {
          status = switch (action) {
            'host' => 'Send the invitation to Player 2 and paste their reply.',
            'join' => 'Send your reply to Player 1.',
            _ => 'Connecting to the other player…',
          };
        }
      });
    } catch (_) {
      if (mounted && link == current) {
        setState(
          () => status =
              'Could not connect. Check the code or create a new invitation.',
        );
      }
    } finally {
      if (mounted && link == current) setState(() => busy = false);
    }
  }

  void receive(Map<String, dynamic> data) {
    if (!mounted || !online) return;
    final kind = data['kind'];
    if (host && kind == 'ping' && data['sent'] is int) {
      link!.send({'kind': 'pong', 'sent': data['sent'] as int, 'hostNow': now});
      if (stage == _Stage.lobby) newRound();
      return;
    }
    if (!host &&
        kind == 'pong' &&
        data['sent'] is int &&
        data['hostNow'] is int) {
      clockOffset =
          (data['hostNow'] as int) - ((data['sent'] as int) + now) ~/ 2;
      return;
    }

    final messageRound = data['round'];
    if (messageRound is! int) return;
    if (!host && kind == 'scramble' && messageRound > round) {
      final received = data['moves'];
      final pattern = RegExp(r"^[UDLRFB](?:2|')?$");
      if (received is! List ||
          received.length != 20 ||
          received.any((move) => move is! String || !pattern.hasMatch(move))) {
        return;
      }
      ticker?.cancel();
      setState(() {
        round = messageRound;
        moves = received.cast<String>();
        localReady = false;
        mine = theirs = winner = winningTime = null;
        stage = _Stage.scramble;
      });
      return;
    }
    if (messageRound != round) return;

    if (host && kind == 'ready' && stage == _Stage.scramble) {
      setState(() {
        remoteReady = true;
        if (localReady) stage = _Stage.inspection;
      });
    } else if (!host &&
        kind == 'start' &&
        stage == _Stage.scramble &&
        data['inspectionAt'] is int &&
        data['startAt'] is int) {
      runClocks(data['inspectionAt'] as int, data['startAt'] as int);
    } else if (host &&
        kind == 'finish' &&
        stage == _Stage.clocks &&
        data['time'] is int &&
        (data['time'] as int) >= 0 &&
        theirs == null) {
      theirs = data['time'] as int;
      decide();
    } else if (!host &&
        kind == 'result' &&
        stage == _Stage.clocks &&
        (data['winner'] == 1 || data['winner'] == 2) &&
        data['time'] is int) {
      finish(data['winner'] as int, data['time'] as int);
    }
  }

  void scrambled() {
    setState(() {
      localReady = true;
      if (!online || (host && remoteReady)) stage = _Stage.inspection;
    });
    if (online && !host) link!.send({'kind': 'ready', 'round': round});
  }

  void start() {
    final inspect = clock + (online ? 1200 : 0);
    final go = inspect + (inspection + 3) * 1000;
    link?.send({
      'kind': 'start',
      'round': round,
      'inspectionAt': inspect,
      'startAt': go,
    });
    runClocks(inspect, go);
  }

  void runClocks(int inspect, int go) {
    ticker?.cancel();
    setState(() {
      inspectAt = inspect;
      startAt = go;
      stage = _Stage.clocks;
    });
    ticker = Timer.periodic(
      const Duration(milliseconds: 32),
      (_) => setState(() {}),
    );
  }

  void playerTap(int player) {
    final elapsed = clock - startAt;
    if (stage != _Stage.clocks || elapsed < 0) return;
    if (!online) {
      finish(player, elapsed);
      return;
    }
    if (player != (host ? 1 : 2) || mine != null) return;
    setState(() => mine = elapsed);
    if (host) {
      decide();
    } else {
      link!.send({'kind': 'finish', 'round': round, 'time': elapsed});
    }
  }

  void decide() {
    judge ??= Timer(const Duration(milliseconds: 600), () {
      judge = null;
      final a = mine;
      final b = theirs;
      if (a == null && b == null) return;
      final player = a != null && (b == null || a <= b) ? 1 : 2;
      final elapsed = player == 1 ? a! : b!;
      link?.send({
        'kind': 'result',
        'round': round,
        'winner': player,
        'time': elapsed,
      });
      finish(player, elapsed);
    });
  }

  void finish(int player, int elapsed) {
    ticker?.cancel();
    setState(() {
      winner = player;
      winningTime = elapsed;
      stage = _Stage.result;
    });
  }

  @override
  void dispose() {
    ticker?.cancel();
    judge?.cancel();
    link?.close();
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const _Headline('Battle Royale', size: 29),
      actions: [
        if (stage != _Stage.mode)
          IconButton(
            tooltip: 'Leave mode',
            onPressed: () => leave(),
            icon: const Icon(Icons.exit_to_app),
          ),
      ],
    ),
    body: SafeArea(
      child: stage == _Stage.clocks
          ? clocks()
          : ListView(
              padding: const EdgeInsets.all(20),
              children: switch (stage) {
                _Stage.mode => [
                  if (status != null) Text(status!),
                  ArcadeFeature(
                    title: 'Local',
                    subtitle: 'Two players on this device',
                    icon: Icons.people_outline,
                    onTap: newRound,
                  ),
                  const SizedBox(height: 10),
                  ArcadeFeature(
                    title: 'Online',
                    subtitle: 'Connect two devices with an invitation',
                    icon: Icons.public,
                    onTap: () => setState(() {
                      stage = _Stage.lobby;
                      status = null;
                    }),
                  ),
                ],

                _Stage.lobby => lobby(),
                _Stage.scramble => [
                  if (online)
                    Text(host ? 'You are Player 1' : 'You are Player 2'),
                  const SizedBox(height: 12),
                  const Text('Both players use this same scramble.'),
                  const SizedBox(height: 12),
                  SelectableText(
                    moves.join(' '),
                    style: const TextStyle(
                      fontSize: 24,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: localReady ? null : scrambled,
                    child: const Text('SCRAMBLED'),
                  ),
                  if (localReady)
                    const Text('Waiting for the other player or the host.'),
                ],
                _Stage.inspection => [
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
                          selected: inspection == duration,
                          onSelected: (selected) {
                            if (selected) setState(() => inspection = duration);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: start,
                    child: const Text('Start battle'),
                  ),
                ],
                _Stage.result => [
                  _Victory(winner!, _time(winningTime!)),
                  const SizedBox(height: 16),
                  if (!online || host)
                    FilledButton(
                      onPressed: newRound,
                      child: const Text('New round'),
                    ),
                  if (online && !host)
                    const Text('Waiting for the host to start a new round.'),
                ],

                _Stage.clocks => [],
              },
            ),
    ),
  );

  List<Widget> lobby() {
    final blocked = busy || connected;
    return [
      const Text(
        'Player 1 creates an invitation. Player 2 pastes it, creates a reply '
        'and sends it back. Player 1 pastes that reply and taps Connect.',
      ),
      const SizedBox(height: 8),
      if (outgoing case final code?)
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: code));
            if (mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Code copied')));
            }
          },
          icon: const Icon(Icons.copy),
          label: Text(host ? 'Copy invitation' : 'Copy reply'),
        ),
      const SizedBox(height: 10),
      TextField(
        controller: input,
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
            onPressed: blocked ? null : () => setup('host'),
            child: const Text('Create invitation'),
          ),
          OutlinedButton(
            onPressed: blocked ? null : () => setup('join'),
            child: const Text('Join and create reply'),
          ),
          if (host && outgoing != null)
            FilledButton(
              onPressed: blocked ? null : () => setup('connect'),
              child: const Text('Connect'),
            ),
        ],
      ),
      if (status != null)
        Padding(padding: const EdgeInsets.only(top: 12), child: Text(status!)),
    ];
  }

  Widget clocks() {
    final tick = clock;
    final remaining = startAt - tick;
    final inspecting = remaining > 3000 && tick >= inspectAt;
    final display = tick < inspectAt
        ? 'Ready'
        : inspecting
        ? '${((remaining - 3000) / 1000).ceil()}'
        : remaining > 0
        ? '${(remaining / 1000).ceil()}'
        : _time(mine ?? -remaining);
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
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTapDown: (_) => playerTap(player),
                    onTap: () => playerTap(player),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _Headline('Player $player', size: 24),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                display,
                                style: const TextStyle(
                                  fontSize: 64,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              inspecting
                                  ? 'Inspection'
                                  : remaining > 0
                                  ? 'Get ready'
                                  : online && player != (host ? 1 : 2)
                                  ? 'Opponent'
                                  : mine != null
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

// CubeMaster slow-guide v3
String _slowLessonCue(String move) {
  final letter = move[0];
  final upper = letter.toUpperCase();
  final face = switch (upper) {
    'U' || 'Y' => 'top',
    'D' || 'E' => 'bottom',
    'L' || 'M' => 'left',
    'R' || 'X' => 'right',
    'F' || 'S' || 'Z' => 'front',
    _ => 'back',
  };
  final piece = switch (letter) {
    'x' || 'y' || 'z' => 'the whole cube',
    'M' || 'E' || 'S' => 'the middle slice',
    _ =>
      letter == upper
          ? 'the $face face'
          : 'the $face face and the slice next to it',
  };
  final direction = move.endsWith('2')
      ? 'halfway around'
      : move.endsWith("'")
      ? 'counterclockwise'
      : 'clockwise';
  return 'Look straight at the $face face. Turn $piece $direction.';
}

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const accent = Color(0xFFBBFB58);
const background = Color(0xFF0D100D);
const solvesKey = 'cube_master_solves';

void main() => runApp(const CubeMasterApp());

String formatTime(int milliseconds) {
  final minutes = (milliseconds ~/ 60000).toString().padLeft(2, '0');
  final seconds = (milliseconds ~/ 1000 % 60).toString().padLeft(2, '0');
  final hundredths = (milliseconds ~/ 10 % 100).toString().padLeft(2, '0');
  return '$minutes:$seconds.$hundredths';
}

Future<List<int>> loadSolves() async {
  final preferences = await SharedPreferences.getInstance();
  return (preferences.getStringList(solvesKey) ?? [])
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
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CubeMaster',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
        ).copyWith(primary: accent, onPrimary: Colors.black),
        scaffoldBackgroundColor: background,
        cardColor: const Color(0xFF1B2319),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    const features = [
      ('Timer', Icons.timer_outlined, TimerScreen()),
      ('Scramble Generator', Icons.shuffle, ScrambleScreen()),
      ('Statistics', Icons.show_chart, StatisticsScreen()),
      ('Learning Mode', Icons.school_outlined, LearningScreen()),
      ('Blindfold Mode', Icons.visibility_off_outlined, BlindfoldScreen()),
      ('Cube Finder', Icons.search, CubeFinderScreen()),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('CubeMaster')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            color: const Color(0xFF22351B),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CubeFace(
                    'CubeMaster logo',
                    ['RBW', 'YGO', 'BOR'],
                    showLabel: false,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Learn. Solve. Improve.',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => open(context, const TimerScreen()),
                    child: const Text('Open timer'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final (title, icon, screen) in features)
            Card(
              child: ListTile(
                leading: Icon(icon, color: accent),
                title: Text(title),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(context, screen),
              ),
            ),
        ],
      ),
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
  Timer? holdTimer;
  Timer? refreshTimer;
  int? activePointer;
  bool holding = false;
  bool ready = false;
  bool saving = false;
  String? result;

  void onDown(PointerDownEvent event) {
    if (activePointer != null || saving || event.buttons != kPrimaryButton) {
      return;
    }
    activePointer = event.pointer;

    if (watch.isRunning) {
      unawaited(stopAndSave());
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

  void onEnd(PointerEvent event) {
    if (event.pointer != activePointer) return;
    activePointer = null;
    holdTimer?.cancel();
    if (!holding) return;

    final shouldStart = ready && event is PointerUpEvent;
    setState(() {
      holding = false;
      ready = false;
      if (shouldStart) {
        watch
          ..reset()
          ..start();
      }
    });

    if (shouldStart) {
      refreshTimer = Timer.periodic(
        const Duration(milliseconds: 16),
        (_) => setState(() {}),
      );
    }
  }

  Future<void> stopAndSave() async {
    watch.stop();
    refreshTimer?.cancel();
    setState(() => saving = true);

    final elapsed = watch.elapsedMilliseconds;
    var saved = false;
    try {
      final preferences = await SharedPreferences.getInstance();
      final previous = preferences.getStringList(solvesKey) ?? [];
      saved = await preferences.setStringList(
        solvesKey,
        [...previous, '$elapsed'],
      );
    } catch (_) {
      // The solve time stays visible if storage is unavailable.
    }

    if (!mounted) return;
    setState(() {
      saving = false;
      result = saved ? 'Solve saved' : 'Could not save this solve';
    });
  }

  @override
  void dispose() {
    holdTimer?.cancel();
    refreshTimer?.cancel();
    watch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String instruction;
    if (watch.isRunning) {
      instruction = 'Tap anywhere here to stop';
    } else if (ready) {
      instruction = 'Ready. Lift your finger to start.';
    } else if (holding) {
      instruction = 'Keep holding…';
    } else if (saving) {
      instruction = 'Saving solve…';
    } else {
      instruction = 'Hold for 2 seconds, then lift to start';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Timer')),
      body: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: onDown,
        onPointerUp: onEnd,
        onPointerCancel: onEnd,
        child: ColoredBox(
          color: ready ? const Color(0xFF22351B) : background,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatTime(watch.elapsedMilliseconds),
                      style: const TextStyle(
                        color: accent,
                        fontSize: 64,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(instruction, textAlign: TextAlign.center),
                  if (result case final message?) ...[
                    const SizedBox(height: 8),
                    Text(message, textAlign: TextAlign.center),
                  ],
                ],
              ),
            ),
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
  static const faces = ['U', 'D', 'L', 'R', 'F', 'B'];
  static const turns = ['', "'", '2'];

  final random = Random();
  String difficulty = 'Medium';
  late String scramble = generate();

  String generate() {
    final moves = <String>[];
    int? previousAxis;
    while (moves.length < lengths[difficulty]!) {
      final face = random.nextInt(faces.length);
      final axis = face ~/ 2;
      if (axis == previousAxis) continue;
      moves.add(faces[face] + turns[random.nextInt(turns.length)]);
      previousAxis = axis;
    }
    return moves.join('  ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scramble Generator')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('3×3 practice scramble'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final level in lengths.keys)
                ChoiceChip(
                  label: Text(level),
                  selected: difficulty == level,
                  onSelected: (selected) {
                    if (!selected) return;
                    setState(() {
                      difficulty = level;
                      scramble = generate();
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 20),
          SelectableText(
            scramble,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => setState(() => scramble = generate()),
            child: const Text('New scramble'),
          ),
        ],
      ),
    );
  }
}

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late final solves = loadSolves();

  String averageLabel(List<int> times, int count) {
    final average = averageOf(times, count);
    return average == null ? 'Needs $count solves' : formatTime(average);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: FutureBuilder<List<int>>(
        future: solves,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not read saved solves.'));
          }
          final times = snapshot.data;
          if (times == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final offset = max(0, times.length - 12);
          final recent = times.sublist(offset);
          final slowest = recent.isEmpty ? 1 : max(1, recent.reduce(max));
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('Total solves'),
                      trailing: Text('${times.length}'),
                    ),
                    ListTile(
                      title: const Text('Personal best'),
                      trailing: Text(
                        times.isEmpty ? '—' : formatTime(times.reduce(min)),
                      ),
                    ),
                    ListTile(
                      title: const Text('Ao5'),
                      trailing: Text(averageLabel(times, 5)),
                    ),
                    ListTile(
                      title: const Text('Ao12'),
                      trailing: Text(averageLabel(times, 12)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('Recent solves', style: Theme.of(context).textTheme.titleLarge),
              if (recent.isEmpty)
                const ListTile(title: Text('Time a solve to get started.')),
              for (var index = 0; index < recent.length; index++)
                ListTile(
                  title: Text('Solve ${offset + index + 1}'),
                  subtitle: LinearProgressIndicator(
                    value: recent[index] / slowest,
                  ),
                  trailing: Text(formatTime(recent[index])),
                ),
            ],
          );
        },
      ),
    );
  }
}

class LearningScreen extends StatelessWidget {
  const LearningScreen({super.key});

  static const lessons = [
    (
      'Move notation',
      'R, L, U, D, F, and B are the right, left, up, down, front, and back '
          'faces. A letter means clockwise when looking straight at that '
          'face. An apostrophe means counterclockwise. 2 means a half turn.',
      [CubeFace('F · Front face', ['GGG', 'GGG', 'GGG'], clockwise: true)],
    ),
    (
      'Beginner · White cross',
      'Make a daisy around the yellow center. Match each white edge’s side '
          'color to its side center, then turn that side 180° to move the '
          'white edge down. Turn the cube over to check the white cross.',
      [
        CubeFace('Daisy · Yellow center', ['.W.', 'WYW', '.W.']),
        CubeFace('Cross · White center', ['.W.', 'WWW', '.W.']),
      ],
    ),
    (
      'Beginner · White corners',
      'Keep white on the bottom. Find the white corner for the slot between '
          'its other two colors. Put the slot at front-right and the corner '
          'directly above it. Repeat R U R′ U′ until the corner is inserted.',
      [
        CubeFace('Front · Corner and slot', ['..W', '.G.', '...'], marked: {2, 8}),
      ],
    ),
    (
      'Beginner · Middle-layer edges',
      'Find a top edge without yellow and match its front color to the '
          'front center. To insert it right, do U R U′ R′ U′ F′ U F. '
          'To insert it left, do U′ L′ U L U F U′ F′.',
      [
        CubeFace('Front · Insert to the right', ['.G.', '.G.', '...'], marked: {1, 5}),
      ],
    ),
    (
      'Beginner · Yellow cross',
      'Hold yellow on top. Hold a yellow line horizontally or hold an L with '
          'its yellow edges at the back and left. Apply F R U R′ U′ F′ '
          'and check the new pattern before repeating.',
      [
        CubeFace('Top · Horizontal line', ['...', 'YYY', '...']),
        CubeFace('Top · Yellow cross', ['.Y.', 'YYY', '.Y.']),
      ],
    ),
    (
      'CFOP · Cross and F2L',
      'Build the cross, then pair each corner with its matching middle-layer '
          'edge. Both pictures show the same green-red pair already inserted '
          'in the front-right slot.',
      [
        CubeFace('Front · Inserted pair', ['...', '.GG', '..G'], marked: {5, 8}),
        CubeFace('Right · Same pair', ['...', 'RR.', 'R..'], marked: {3, 6}),
      ],
    ),
    (
      'CFOP · OLL and PLL',
      'OLL orients the top face to one color. PLL moves those pieces to '
          'their correct positions. The small row under each face shows the '
          'front side of the top layer.',
      [
        CubeFace('After OLL', ['YYY', 'YYY', 'YYY'], side: 'RGR'),
        CubeFace('After PLL', ['YYY', 'YYY', 'YYY'], side: 'GGG'),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Learning Mode')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (title, instructions, pictures) in lessons)
            Card(
              child: ExpansionTile(
                title: Text(title),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(instructions),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 16,
                    runSpacing: 16,
                    children: pictures,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class CubeFace extends StatelessWidget {
  const CubeFace(
    this.label,
    this.rows, {
    super.key,
    this.marked = const {},
    this.side,
    this.clockwise = false,
    this.showLabel = true,
  });

  final String label;
  final List<String> rows;
  final Set<int> marked;
  final String? side;
  final bool clockwise;
  final bool showLabel;

  static const colors = {
    'W': Color(0xFFF4F4F4),
    'Y': Color(0xFFFFD54F),
    'G': Color(0xFF66BB6A),
    'R': Color(0xFFEF5350),
    'B': Color(0xFF64B5F6),
    'O': Color(0xFFFFA726),
    '.': Color(0xFF434843),
  };

  Widget sticker(String letter, {bool outlined = false}) {
    final size = showLabel ? 30.0 : 17.0;
    return Container(
      width: size,
      height: size,
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: colors[letter],
        borderRadius: BorderRadius.circular(4),
        border: outlined ? Border.all(color: Colors.white, width: 2) : null,
      ),
      alignment: Alignment.center,
      child: Text(
        showLabel && letter != '.' ? letter : '',
        style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sideRow = side;
    return SizedBox(
      width: showLabel ? 136 : 63,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLabel) ...[
            Text(label, textAlign: TextAlign.center),
            const SizedBox(height: 8),
          ],
          for (var row = 0; row < rows.length; row++)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var column = 0; column < rows[row].length; column++)
                  sticker(
                    rows[row][column],
                    outlined: marked.contains(row * 3 + column),
                  ),
              ],
            ),
          if (sideRow != null) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var index = 0; index < sideRow.length; index++)
                  sticker(sideRow[index]),
              ],
            ),
          ],
          if (clockwise)
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.rotate_right, size: 18),
                SizedBox(width: 4),
                Text('Clockwise'),
              ],
            ),
        ],
      ),
    );
  }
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

  late List<String> letters = newLetters();
  bool revealed = true;
  String? result;

  List<String> newLetters() {
    return List.generate(6, (_) => alphabet[random.nextInt(alphabet.length)]);
  }

  void checkAnswer() {
    final entered = answer.text.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (entered.isEmpty) return;
    setState(() {
      result = entered == letters.join()
          ? 'Correct! You recalled all six letters.'
          : 'The sequence was ${letters.join(' ')}.';
    });
  }

  @override
  void dispose() {
    answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Blindfold Mode')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Memorize the letters in pairs. Turn each pair into a word or '
            'image, then link the images into a short story.',
          ),
          const SizedBox(height: 20),
          if (revealed) ...[
            Text(
              letters.join('  '),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => setState(() => revealed = false),
              child: const Text('Hide letters'),
            ),
          ] else ...[
            TextField(
              controller: answer,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Enter the sequence'),
              onSubmitted: (_) => checkAnswer(),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: checkAnswer, child: const Text('Check answer')),
          ],
          if (result case final message?)
            Padding(padding: const EdgeInsets.only(top: 16), child: Text(message)),
          TextButton(
            onPressed: () => setState(() {
              letters = newLetters();
              answer.clear();
              revealed = true;
              result = null;
            }),
            child: const Text('New exercise'),
          ),
        ],
      ),
    );
  }
}

enum ShopRegion {
  eu('European Union'),
  uk('United Kingdom'),
  us('United States'),
  ca('Canada'),
  au('Australia'),
  other('Other country');

  const ShopRegion(this.label);

  final String label;

  static ShopRegion fromCountry(String code) {
    return switch (code) {
      'GB' => uk,
      'US' => us,
      'CA' => ca,
      'AU' => au,
      'AT' || 'BE' || 'BG' || 'HR' || 'CY' || 'CZ' || 'DK' || 'EE' ||
      'FI' || 'FR' || 'DE' || 'GR' || 'HU' || 'IE' || 'IT' || 'LV' ||
      'LT' || 'LU' || 'MT' || 'NL' || 'PL' || 'PT' || 'RO' || 'SK' ||
      'SI' || 'ES' || 'SE' => eu,
      _ => other,
    };
  }
}

class CubeShop {
  const CubeShop(this.name, this.host, {this.wooCommerce = false});

  final String name;
  final String host;
  final bool wooCommerce;

  Uri catalog(String size) {
    if (wooCommerce) {
      return Uri.https(host, '/wp-json/wc/store/v1/products', {
        'search': size,
        'stock_status[]': 'instock',
        'per_page': '12',
      });
    }
    return Uri.https(host, '/search/suggest.json', {
      'q': size,
      'resources[type]': 'product',
      'resources[limit]': '10',
      'resources[options][unavailable_products]': 'hide',
    });
  }

  Uri search(String size) {
    return wooCommerce
        ? Uri.https(host, '/', {'s': size, 'post_type': 'product'})
        : Uri.https(host, '/search', {'q': size, 'type': 'product'});
  }
}

class CubeProduct {
  const CubeProduct(this.title, this.shop, this.link);

  final String title;
  final String shop;
  final Uri link;
}

const cuboss = CubeShop('Cuboss', 'cuboss.com', wooCommerce: true);
const speedCubeShop = CubeShop('SpeedCubeShop', 'speedcubeshop.com');
const shopsByRegion = {
  ShopRegion.eu: [cuboss],
  ShopRegion.uk: [CubeShop('KewbzUK', 'kewbz.co.uk')],
  ShopRegion.us: [CubeShop('TheCubicle', 'www.thecubicle.com'), speedCubeShop],
  ShopRegion.ca: [CubeShop('Cubing Out Loud', 'www.cubingoutloud.com')],
  ShopRegion.au: [CubeShop('Speedcube.com.au', 'www.speedcube.com.au')],
  ShopRegion.other: [cuboss, speedCubeShop],
};

class CubeFinderScreen extends StatefulWidget {
  const CubeFinderScreen({super.key});

  @override
  State<CubeFinderScreen> createState() => _CubeFinderScreenState();
}

class _CubeFinderScreenState extends State<CubeFinderScreen> {
  final client = http.Client();
  ShopRegion? region;
  String size = '3x3';
  String? location;
  String? status;
  bool busy = false;
  bool searched = false;
  List<CubeProduct> products = [];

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
          throw StateError('Location permission was denied. Select a region below.');
        }
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;

      final uri = Uri.https('api.bigdatacloud.net', '/data/reverse-geocode-client', {
        'latitude': position.latitude.toStringAsFixed(2),
        'longitude': position.longitude.toStringAsFixed(2),
        'localityLanguage': 'en',
      });
      final response = await client.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw StateError('Could not look up your country. Select a region below.');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final code = (data['countryCode'] as String?)?.trim();
      if (code == null || code.isEmpty) {
        throw StateError('Could not look up your country. Select a region below.');
      }

      final city = (data['city'] as String?)?.trim();
      final country = (data['countryName'] as String?)?.trim();
      final selected = ShopRegion.fromCountry(code.toUpperCase());
      if (!mounted) return;

      setState(() {
        region = selected;
        location = [
          if (city != null && city.isNotEmpty) city,
          if (country != null && country.isNotEmpty) country else code,
        ].join(', ');
      });
      await findProducts(selected);
    } on StateError catch (error) {
      if (mounted) setState(() => status = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => status = 'Location is unavailable. Select a region below.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<List<CubeProduct>> loadCatalog(CubeShop shop, String selectedSize) async {
    try {
      final response = await client.get(shop.catalog(selectedSize))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return [];

      final data = jsonDecode(response.body);
      final items = shop.wooCommerce
          ? data as List<dynamic>
          : (data as Map<String, dynamic>)['resources']['results']['products']
              as List<dynamic>;
      final matches = <CubeProduct>[];
      final seen = <Uri>{};

      for (final item in items.whereType<Map<String, dynamic>>()) {
        final title = item[shop.wooCommerce ? 'name' : 'title'] as String?;
        final path = item[shop.wooCommerce ? 'permalink' : 'url'] as String?;
        if (title == null || path == null) continue;
        final normalized = title.toLowerCase().replaceAll('×', 'x')
            .replaceAll(RegExp(r'\s+'), '');
        if (!normalized.contains(selectedSize)) continue;

        final link = Uri.https(shop.host, '/').resolve(path);
        final allowedHost = link.host.replaceFirst('www.', '') ==
            shop.host.replaceFirst('www.', '');
        final productPath = shop.wooCommerce
            ? link.path.startsWith('/shop/') || link.path.startsWith('/product/')
            : link.path.startsWith('/products/');
        if (link.scheme != 'https' || !allowedHost || !productPath) continue;
        if (!seen.add(link)) continue;

        matches.add(CubeProduct(title, shop.name, link));
        if (matches.length == 4) break;
      }
      return matches;
    } catch (_) {
      return [];
    }
  }

  Future<void> findProducts(ShopRegion selected) async {
    setState(() {
      busy = true;
      searched = false;
      products = [];
      status = 'Checking retailer catalogs…';
    });

    final selectedSize = size;
    final results = await Future.wait(
      shopsByRegion[selected]!.map((shop) => loadCatalog(shop, selectedSize)),
    );
    if (!mounted) return;

    setState(() {
      busy = false;
      searched = true;
      products = results.expand((items) => items).toList();
      status = products.isEmpty
          ? 'No product links loaded. Open a retailer search below.'
          : 'Enter your postcode at checkout to check shipping and total cost.';
    });
  }

  Future<void> openLink(Uri url) async {
    try {
      if (await launchUrl(url)) return;
    } catch (_) {
      // A browser or device may block a link.
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open this link.')),
    );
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
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Use device location to find shops for your delivery region. '
            'BigDataCloud receives rounded coordinates to identify your country.',
          ),
          const SizedBox(height: 12),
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
          DropdownButtonFormField<ShopRegion>(
            key: ValueKey(region),
            initialValue: region,
            decoration: const InputDecoration(labelText: 'Delivery region'),
            items: [
              for (final option in ShopRegion.values)
                DropdownMenuItem(value: option, child: Text(option.label)),
            ],
            onChanged: busy ? null : (value) => setState(() {
              region = value;
              location = null;
              status = null;
              products = [];
              searched = false;
            }),
          ),
          DropdownButtonFormField<String>(
            initialValue: size,
            decoration: const InputDecoration(labelText: 'Cube size'),
            items: const [
              DropdownMenuItem(value: '2x2', child: Text('2×2')),
              DropdownMenuItem(value: '3x3', child: Text('3×3')),
              DropdownMenuItem(value: '4x4', child: Text('4×4')),
            ],
            onChanged: busy ? null : (value) {
              if (value == null) return;
              setState(() {
                size = value;
                status = null;
                products = [];
                searched = false;
              });
            },
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: busy || selected == null ? null : () => findProducts(selected),
            child: const Text('Find cube links'),
          ),
          if (busy) const LinearProgressIndicator(),
          if (status case final message?)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(message),
            ),
          for (final product in products)
            Card(
              child: ListTile(
                title: Text(product.title),
                subtitle: Text(product.shop),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => openLink(product.link),
              ),
            ),
          if (searched && selected != null)
            for (final shop in shopsByRegion[selected]!)
              TextButton(
                onPressed: () => openLink(shop.search(size)),
                child: Text('Search ${shop.name}'),
              ),
          CubePreferences(size: size),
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
    'Control': ['Low', 'High'],
    'Stability': ['Low', 'High'],
    'Magnets': ['Yes', 'No', 'No preference'],
  };

  final choices = {
    'Budget': '€20–€40',
    'Speed': 'Balanced',
    'Control': 'High',
    'Stability': 'High',
    'Magnets': 'Yes',
  };

  bool loading = false;
  String? recommendation;

  @override
  void didUpdateWidget(covariant CubePreferences oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.size != widget.size) recommendation = null;
  }

  Future<void> recommend() async {
    setState(() => loading = true);
    int? average;
    try {
      average = averageOf(await loadSolves(), 5);
    } catch (_) {
      // The questionnaire works even when no solve history is available.
    }
    if (!mounted) return;

    final speed = choices['Speed']!.toLowerCase();
    final control = choices['Control'] == 'High' ? 'easy to control' : 'light to turn';
    final stability = choices['Stability'] == 'High' ? 'stable' : 'flexible';
    final magnets = switch (choices['Magnets']) {
      'Yes' => ' with magnets',
      'No' => ' without magnets',
      _ => '',
    };
    final tip = widget.size == '3x3' && average != null
        ? ' Your latest Ao5 is ${formatTime(average)}. Compare it with timed drills on the new cube.'
        : '';

    setState(() {
      loading = false;
      recommendation = 'Look for a ${widget.size} cube$magnets with a $speed '
          'turning speed that feels $control and $stability. Use your '
          '${choices['Budget']} budget to filter retailer listings.$tip';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        title: const Text('Cube preferences'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          for (final entry in options.entries)
            DropdownButtonFormField<String>(
              initialValue: choices[entry.key],
              decoration: InputDecoration(labelText: entry.key),
              items: [
                for (final option in entry.value)
                  DropdownMenuItem(value: option, child: Text(option)),
              ],
              onChanged: loading ? null : (value) {
                if (value == null) return;
                setState(() {
                  choices[entry.key] = value;
                  recommendation = null;
                });
              },
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: loading ? null : recommend,
            child: const Text('Get recommendation'),
          ),
          if (recommendation case final message?)
            Padding(padding: const EdgeInsets.only(top: 12), child: Text(message)),
        ],
      ),
    );
  }
}
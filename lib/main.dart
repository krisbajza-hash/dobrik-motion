import 'dart:io';
import 'dart:math';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'fx.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

const bg = Color(0xFF17131F), panel = Color(0xFF231D30);
const coral = Color(0xFFFF6B4A), violet = Color(0xFF8B6CFF);
const total = 10.0;
const shapes = ['Квадрат', 'Круг', 'Треугольник', 'Звезда', 'Сердце', 'Шестиугольник'];
class ShapeClip extends CustomClipper<Path> {
  ShapeClip(this.kind);
  final String kind;
  @override
  Path getClip(Size z) {
    final w = z.width, h = z.height;
    if (kind == 'Круг') return Path()..addOval(Offset.zero & z);
    if (kind == 'Треугольник') {
      return Path()..addPolygon([Offset(w / 2, 0), Offset(w, h), Offset(0, h)], true);
    }
    if (kind == 'Сердце') {
      return Path()
        ..moveTo(w / 2, h * .95)
        ..cubicTo(-w * .35, h * .4, w * .2, -h * .2, w / 2, h * .25)
        ..cubicTo(w * .8, -h * .2, w * 1.35, h * .4, w / 2, h * .95);
    }
    if (kind == 'Звезда' || kind == 'Шестиугольник') {
      final n = kind == 'Звезда' ? 10 : 6;
      return Path()
        ..addPolygon([
          for (var i = 0; i < n; i++)
            Offset(w / 2, h / 2) +
                Offset.fromDirection(i * 2 * pi / n - pi / 2,
                    w / 2 * (kind == 'Звезда' && i.isOdd ? .45 : 1))
        ], true);
    }
    return Path()..addRect(Offset.zero & z);
  }

  @override
  bool shouldReclip(ShapeClip o) => o.kind != kind;
}

void main() => runApp(MaterialApp(
      title: 'dobrik motion',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: bg,
          colorScheme: const ColorScheme.dark(primary: coral, secondary: violet, surface: panel)),
      home: const Home(),
    ));

class Pose {
  double x, y, s, r, o;
  Pose([this.x = 0, this.y = 0, this.s = 1, this.r = 0, this.o = 1]);
  Pose copy() => Pose(x, y, s, r, o);
  static Pose mix(Pose a, Pose b, double k) {
    double l(double p, double q) => p + (q - p) * k;
    return Pose(l(a.x, b.x), l(a.y, b.y), l(a.s, b.s), l(a.r, b.r), l(a.o, b.o));
  }
}

class Layer {
  Layer(this.name, this.kind, this.color);
  String name, kind;
  Color color;
  String? path;
  VideoPlayerController? video;
  RangeValues span = const RangeValues(0, total);
  Pose base = Pose();
  final keys = <double, Pose>{};
  final effects = <String, double>{};
  bool hidden = false;

  Layer clone() => Layer(name, kind, color)
    ..path = path
    ..video = video
    ..span = span
    ..hidden = hidden
    ..base = base.copy()
    ..keys.addAll({for (final k in keys.entries) k.key: k.value.copy()})
    ..effects.addAll(effects);

  Pose at(double t) {
    if (keys.isEmpty) return base;
    final ts = keys.keys.toList()..sort();
    if (t <= ts.first) return keys[ts.first]!;
    for (var i = 1; i < ts.length; i++) {
      if (t <= ts[i]) {
        final k = (t - ts[i - 1]) / (ts[i] - ts[i - 1]);
        return Pose.mix(keys[ts[i - 1]]!, keys[ts[i]]!, Curves.easeInOut.transform(k));
      }
    }
    return keys[ts.last]!;
  }
}

class Project {
  Project(this.name);
  final String name;
  final layers = <Layer>[];
}

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext c) => CustomPaint(size: Size.square(size), painter: LogoPainter());
}

class LogoPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size z) {
    c.scale(z.width / 100);
    const box = Rect.fromLTWH(0, 0, 100, 100);
    c.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(24)),
        Paint()..shader = const LinearGradient(colors: [violet, coral]).createShader(box));
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    c.drawCircle(const Offset(43, 61), 19, line);
    c.drawLine(const Offset(65, 22), const Offset(65, 80), line);
    final d = Path()
      ..moveTo(31, 16)
      ..lineTo(42, 27)
      ..lineTo(31, 38)
      ..lineTo(20, 27)
      ..close();
    c.drawPath(d, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(LogoPainter o) => false;
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> {
  final projects = <Project>[];
  int tab = 0;
  bool plus = true;

  Future<void> open([List<Layer> layers = const [], Project? old]) async {
    final p = old ?? Project('Проект ${projects.length + 1}')
      ..layers.addAll(layers);
    if (old == null) projects.add(p);
    await Navigator.push(context, MaterialPageRoute(builder: (_) => Editor(p)));
    setState(() {});
  }

  Widget card(String title, String text, [VoidCallback? tap]) => Card(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: ListTile(contentPadding: const EdgeInsets.all(14), title: Text(title), subtitle: Text(text), onTap: tap));

  List<Widget> page() => switch (tab) {
        0 => [
            card('Новые эффекты', 'Процедурные, повторы, маски и текст. Открой слой и нажми «Эффекты».'),
            card('Как начать?', 'Нажми «+», создай проект и добавь фото, видео или фигуру.'),
          ],
        1 => [
            card('Анимация', 'Поставь ключ, передвинь линию времени и измени слой в «Движении».'),
            card('Эффекты', 'У большинства эффектов сила меняется ползунком.'),
            card('Таймлайн', 'Листай его пальцем. Глаз скрывает слой.'),
          ],
        2 => projects.isEmpty
            ? [card('Пока нет проектов', 'Нажми «+», чтобы создать первый.')]
            : [for (final p in projects) card(p.name, 'Слоёв: ${p.layers.length}', () => open(const [], p))],
        _ => [
            card('Глитч-текст', 'Текст с глитчем и печатью', () => open([Layer('dobrik', 'Текст', Colors.white)..effects.addAll({'Глитч': .5, 'Печать': .3})])),
            card('Снежное сердце', 'Пульс и снег', () => open([Layer('Сердце', 'Сердце', coral)..effects.addAll({'Пульс': .6, 'Снег': .6})])),
          ],
      };

  Widget nav(int i, IconData icon, String name) => Expanded(
      child: InkWell(
          onTap: () => setState(() {
                tab = i;
                plus = true;
              }),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: tab == i ? coral : null),
            Text(name, style: TextStyle(fontSize: 11, color: tab == i ? coral : null))
          ])));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Row(children: [Logo(size: 34), SizedBox(width: 10), Text('dobrik motion')])),
        body: NotificationListener<UserScrollNotification>(
            onNotification: (n) {
              if (n.direction != ScrollDirection.idle) setState(() => plus = n.direction == ScrollDirection.forward);
              return false;
            },
            child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: ListView(key: ValueKey(tab), children: page()))),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: AnimatedScale(
            scale: plus ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            child: FloatingActionButton(shape: const CircleBorder(), onPressed: open, child: const Icon(Icons.add))),
        bottomNavigationBar: BottomAppBar(
            color: panel,
            padding: EdgeInsets.zero,
            height: 68,
            child: Row(children: [
              nav(0, Icons.home, 'Главная'),
              nav(1, Icons.school, 'Туториалы'),
              const SizedBox(width: 72),
              nav(2, Icons.video_library, 'Проекты'),
              nav(3, Icons.dashboard, 'Шаблоны'),
            ])),
      );
}

class Editor extends StatefulWidget {
  const Editor(this.project, {super.key});
  final Project project;
  @override
  State<Editor> createState() => _Editor();
}

class _Editor extends State<Editor> with SingleTickerProviderStateMixin {
  late final time = AnimationController(vsync: this, duration: const Duration(seconds: 10))
    ..addListener(() {
      sync();
      setState(() {});
    });
  Layer? sel;
  bool full = false;
  final undo = <List<Layer>>[], redo = <List<Layer>>[];
  static const pps = 60.0;
  double get t => time.value * total;
  List<Layer> get layers => widget.project.layers;

  @override
  void dispose() {
    for (final l in layers) {
      l.video?.pause();
    }
    time.dispose();
    super.dispose();
  }

  void sync() {
    for (final l in layers) {
      final v = l.video;
      if (v == null) continue;
      final pos = Duration(milliseconds: max(0, ((t - l.span.start) * 1000).round()));
      final play = time.isAnimating && !l.hidden && t >= l.span.start && t <= l.span.end;
      if (!play || (pos - v.value.position).inMilliseconds.abs() > 400) v.seekTo(pos);
      if (play && !v.value.isPlaying) v.play();
      if (!play && v.value.isPlaying) v.pause();
    }
  }

  void stop() {
    time.stop();
    sync();
  }

  List<Layer> snapshot() => [for (final l in layers) l.clone()];

  void save() {
    undo.add(snapshot());
    if (undo.length > 40) undo.removeAt(0);
    redo.clear();
  }

  void restore(List<List<Layer>> from, List<List<Layer>> to) {
    stop();
    to.add(snapshot());
    final i = sel == null ? -1 : layers.indexOf(sel!);
    setState(() {
      layers
        ..clear()
        ..addAll(from.removeLast());
      sel = i >= 0 && i < layers.length ? layers[i] : null;
    });
    sync();
  }

  Future<VideoPlayerController> load(String path) async {
    final v = VideoPlayerController.file(File(path));
    await v.initialize();
    return v;
  }

  Future<void> add(String kind) async {
    stop();
    XFile? file;
    final media = kind == 'Фото' || kind == 'Видео';
    if (kind == 'Фото') file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (kind == 'Видео') file = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (media && file == null) return;
    final l = Layer('$kind ${layers.length + 1}', kind, layers.length.isEven ? coral : violet)
      ..path = file?.path;
    if (kind == 'Видео') l.video = await load(file!.path);
    if (!mounted) return;
    setState(() {
      save();
      layers.add(l);
      sel = l;
    });
    sync();
  }

  Future<void> duplicate() async {
    final src = sel;
    if (src == null) return;
    stop();
    final l = src.clone()..name = src.kind == 'Текст' ? src.name : '${src.name} копия';
    if (l.video != null) l.video = await load(l.path!);
    if (!mounted) return;
    setState(() {
      save();
      layers.add(l);
      sel = l;
    });
    sync();
  }

  void sheet(List<Widget> Function(void Function(VoidCallback) up) body) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      barrierColor: Colors.transparent,
      builder: (c) => SafeArea(
          child: SizedBox(
              height: MediaQuery.of(c).size.height * .42,
              child: StatefulBuilder(builder: (c, refresh) {
                void up(VoidCallback f) {
                  setState(f);
                  refresh(() {});
                }

                return ListView(padding: const EdgeInsets.all(12), children: body(up));
              }))));

  void addMenu() => sheet((up) => [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final k in ['Фото', 'Видео', 'Текст', ...shapes])
            ActionChip(
                label: Text(k),
                onPressed: () {
                  Navigator.pop(context);
                  add(k);
                })
        ])
      ]);

  Widget row(String label, double v, double min, double max, ValueChanged<double> set) =>
      Row(children: [
        SizedBox(width: 100, child: Text(label)),
        Expanded(
            child: Slider(
                value: v.clamp(min, max),
                min: min,
                max: max,
                onChangeStart: (_) {
                  stop();
                  save();
                },
                onChanged: set))
      ]);

  void moveMenu(Layer l) => sheet((up) {
        final p = l.at(t);
        Widget s(String n, double v, double a, double b, void Function(Pose, double) f) =>
            row(n, v, a, b, (x) => up(() {
                  final q = l.keys.isEmpty ? l.base : l.at(t).copy();
                  f(q, x);
                  if (l.keys.isNotEmpty) l.keys[t] = q;
                }));
        return [
          s('По X', p.x, -1, 1, (q, n) => q.x = n),
          s('По Y', p.y, -1, 1, (q, n) => q.y = n),
          s('Размер', p.s, .1, 3, (q, n) => q.s = n),
          s('Поворот', p.r, -pi, pi, (q, n) => q.r = n),
          s('Видимость', p.o, 0, 1, (q, n) => q.o = n),
          const Text('Когда слой на экране'),
          RangeSlider(
              values: l.span,
              min: 0,
              max: total,
              onChangeStart: (_) => save(),
              onChanged: (v) => up(() => l.span = v)),
        ];
      });

  void effectMenu(Layer l) => sheet((up) => [
        for (final e in l.effects.keys.toList()) ...[
          Row(children: [
            Expanded(child: Text(e)),
            IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => up(() {
                      save();
                      l.effects.remove(e);
                    }))
          ]),
          if (e != 'Отразить' && e != 'Зеркало')
            row('Сила', l.effects[e]!, 0, 1, (v) => up(() => l.effects[e] = v)),
        ],
        FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Добавить эффект'),
            onPressed: () {
              Navigator.pop(context);
              browse(l);
            }),
      ]);

  Future<void> browse(Layer l) async {
    final name = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => Browser((n) {
      final text = fx['Текст']!.contains(n);
      return draw(Layer('dobrik', text ? 'Текст' : 'Звезда', coral)..effects[n] = .6);
    })));
    if (name == null || !mounted) return;
    setState(() {
      save();
      l.effects[name] = .5;
    });
    effectMenu(l);
  }

  void colorMenu(Layer l) => sheet((up) => [
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final col in [coral, violet, Colors.white, ...Colors.primaries])
            GestureDetector(
                onTap: () => up(() {
                      save();
                      l.color = col;
                    }),
                child: CircleAvatar(backgroundColor: col))
        ])
      ]);

  void textMenu(Layer l) => sheet((up) => [
        TextFormField(
            initialValue: l.name,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Текст'),
            onChanged: (v) => up(() => l.name = v)),
        SizedBox(height: MediaQuery.of(context).viewInsets.bottom + 120),
      ]);

  List<double> sat(double s) {
    final r = .21 * (1 - s), g = .72 * (1 - s), b = .07 * (1 - s);
    return [r + s, g, b, 0, 0, r, g + s, b, 0, 0, r, g, b + s, 0, 0, 0, 0, 0, 1, 0];
  }

  List<double> hue(double a) {
    final c = cos(a), s = sin(a);
    return [
      .213 + .787 * c - .213 * s, .715 - .715 * c - .715 * s, .072 - .072 * c + .928 * s, 0, 0,
      .213 - .213 * c + .143 * s, .715 + .285 * c + .14 * s, .072 - .072 * c - .283 * s, 0, 0,
      .213 - .213 * c - .787 * s, .715 - .715 * c + .715 * s, .072 + .928 * c + .072 * s, 0, 0,
      0, 0, 0, 1, 0
    ];
  }

  Widget draw(Layer l) {
    final p = l.at(t);
    final e = l.effects;
    Widget w = l.kind == 'Текст'
        ? Text(textFx(l.name, e, max(0.0, t - l.span.start)),
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: l.color, letterSpacing: (e['Интервал'] ?? 0) * 30))
        : l.kind == 'Фото'
            ? Image.file(File(l.path!), width: 200)
            : l.kind == 'Видео'
                ? SizedBox(
                    width: 220,
                    child: AspectRatio(
                        aspectRatio: l.video!.value.aspectRatio, child: VideoPlayer(l.video!)))
                : ClipPath(
                    clipper: ShapeClip(l.kind),
                    child: Container(width: 100, height: 100, color: l.color));

    void filter(String n, List<double> Function(double v) m) {
      final v = e[n];
      if (v != null) w = ColorFiltered(colorFilter: ColorFilter.matrix(m(v)), child: w);
    }

    filter('Ч/Б', (v) => sat(1 - v));
    filter('Насыщенность', (v) => sat(1 + v * 3));
    filter('Оттенок', (v) => hue(v * 2 * pi));
    filter('Инверсия', (v) {
      final d = 1 - 2 * v, o = 255 * v;
      return [d, 0, 0, 0, o, 0, d, 0, 0, o, 0, 0, d, 0, o, 0, 0, 0, 1, 0];
    });
    filter('Яркость', (v) {
      final o = v * 150;
      return [1, 0, 0, 0, o, 0, 1, 0, 0, o, 0, 0, 1, 0, o, 0, 0, 0, 1, 0];
    });
    filter('Контраст', (v) {
      final c = 1 + v * 2, o = 128 * (1 - c);
      return [c, 0, 0, 0, o, 0, c, 0, 0, o, 0, 0, c, 0, o, 0, 0, 0, 1, 0];
    });
    filter('Сепия', (v) {
      double m(double id, double s) => id + (s - id) * v;
      return [
        m(1, .39), m(0, .77), m(0, .19), 0, 0, m(0, .35), m(1, .69), m(0, .17), 0, 0,
        m(0, .27), m(0, .53), m(1, .13), 0, 0, 0, 0, 0, 1, 0
      ];
    });

    double? v;
    if ((v = e['Тонировка']) != null) {
      w = ColorFiltered(
          colorFilter: ColorFilter.mode(violet.withOpacity(v!), BlendMode.srcATop), child: w);
    }
    if (e.containsKey('Отразить')) w = Transform.flip(flipX: true, child: w);
    if ((v = e['Скругление']) != null) {
      w = ClipRRect(borderRadius: BorderRadius.circular(v! * 120), child: w);
    }
    if ((v = e['Виньетка']) != null) {
      final edge = 1 - v! * .9;
      w = ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (r) => RadialGradient(
              colors: const [Colors.white, Colors.white, Colors.transparent],
              stops: [0, edge, 1]).createShader(r),
          child: w);
    }
    if (e.containsKey('Зеркало')) {
      w = Row(mainAxisSize: MainAxisSize.min, children: [w, Transform.flip(flipX: true, child: w)]);
    }
    if ((v = e['Плитка']) != null) {
      final n = 2 + (v! * 3).round();
      final one = SizedBox(width: 240 / n, height: 240 / n, child: FittedBox(child: w));
      w = Column(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < n; i++)
          Row(mainAxisSize: MainAxisSize.min, children: [for (var j = 0; j < n; j++) one])
      ]);
    }
    if ((v = e['Глитч']) != null) {
      final d = v! * 20 * sin(t * 37).abs();
      final src = w;
      Widget ghost(Color col, double dx) => Transform.translate(
          offset: Offset(dx, 0),
          child: ColorFiltered(colorFilter: ColorFilter.mode(col, BlendMode.srcIn), child: src));
      w = Stack(children: [ghost(Colors.cyanAccent, -d), ghost(Colors.redAccent, d), src]);
    }
    if ((v = e['Эхо']) != null) {
      final src = w;
      w = Stack(clipBehavior: Clip.none, children: [
        for (var i = 3; i > 0; i--)
          Transform.translate(
              offset: Offset(i * v! * 40, -i * v * 25),
              child: Opacity(opacity: .5 / i, child: src)),
        src
      ]);
    }
    if ((v = e['Свечение']) != null) {
      w = Stack(clipBehavior: Clip.none, children: [
        ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: v! * 30, sigmaY: v * 30), child: w),
        w
      ]);
    }
    if ((v = e['Блюр']) != null) {
      w = ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: v! * 16, sigmaY: v * 16), child: w);
    }
    if ((v = e['Размытие в движении']) != null) {
      w = ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: v! * 30, sigmaY: 0), child: w);
    }
    if ((v = e['Наклон']) != null) w = Transform(transform: Matrix4.skewX(v! * .8), child: w);
    if ((v = e['3D-переворот']) != null) {
      w = Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .002)
            ..rotateY(t * v! * 2 * pi),
          child: w);
    }

    final since = max(0.0, t - l.span.start);
    w = extraFx(w, e, t, since);
    var angle = p.r + (e['Вращение'] ?? 0) * 4 * pi * t;
    angle += (e['Качание'] ?? 0) * .8 * sin(t * 2 * pi);
    var scale = p.s * (1 + (e['Пульс'] ?? 0) * .4 * sin(t * 4 * pi));
    scale *= 1 + (e['Зум'] ?? 0) * 2 * since / total;
    final k = (e['Тряска'] ?? 0) * 24;
    final move = Offset(sin(t * 71) * k,
        cos(t * 53) * k - sin(t * 2 * pi).abs() * (e['Прыжки'] ?? 0) * 80);
    var opacity = p.o;
    if ((t * 6).floor().isOdd) opacity *= 1 - (e['Вспышка'] ?? 0);
    if ((v = e['Появление']) != null && v! > 0) opacity *= min(1.0, since / (v * 3));
    return Align(
        alignment: Alignment(p.x, p.y),
        child: Transform.translate(
            offset: move,
            child: Transform.rotate(
                angle: angle,
                child: Transform.scale(
                    scale: scale, child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: w)))));
  }

  Widget button(IconData i, VoidCallback? f) => IconButton(icon: Icon(i), onPressed: f);

  Widget tile(IconData i, String n, VoidCallback f) => Expanded(
      child: InkWell(
          onTap: f,
          child: Container(
              height: 64,
              margin: const EdgeInsets.all(3),
              color: panel,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(i),
                FittedBox(child: Text(n, style: const TextStyle(fontSize: 11)))
              ]))));

  Widget timeline() {
    String two(num n) => n.floor().toString().padLeft(2, '0');
    return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => stop(),
        onHorizontalDragUpdate: (d) => time.value -= d.delta.dx / pps / total,
        child: LayoutBuilder(builder: (_, b) {
          final mid = b.maxWidth / 2;
          return Stack(children: [
            ListView(padding: const EdgeInsets.only(top: 32, bottom: 80), children: [
              for (final l in layers.reversed)
                GestureDetector(
                    onTap: () => setState(() => sel = sel == l ? null : l),
                    child: SizedBox(
                        height: 40,
                        child: Stack(children: [
                          Positioned(
                              left: mid + (l.span.start - t) * pps,
                              width: (l.span.end - l.span.start) * pps,
                              top: 2,
                              bottom: 2,
                              child: Container(
                                  decoration: BoxDecoration(
                                      color: l.color.withOpacity(sel == l ? .9 : .4),
                                      borderRadius: BorderRadius.circular(6)),
                                  padding: const EdgeInsets.all(8),
                                  child: Text(l.name, maxLines: 1))),
                          for (final k in l.keys.keys)
                            Positioned(
                                left: mid + (k - t) * pps - 6,
                                top: 26,
                                child: const Icon(Icons.diamond, size: 12)),
                          Positioned(
                              left: 4,
                              child: CircleAvatar(
                                  backgroundColor: panel,
                                  child: button(
                                      l.hidden ? Icons.visibility_off : Icons.visibility, () {
                                    setState(() {
                                      save();
                                      l.hidden = !l.hidden;
                                    });
                                    sync();
                                  })))
                        ])))
            ]),
            Positioned(
                left: mid - 1,
                width: 2,
                top: 0,
                bottom: 0,
                child: const IgnorePointer(child: ColoredBox(color: coral))),
            Positioned(
                left: mid - 45,
                width: 90,
                top: 4,
                child: Container(
                    color: bg,
                    alignment: Alignment.center,
                    child: Text('${two(t / 60)}:${two(t % 60)}:${two((t % 1) * 30)}'))),
            Positioned(
                right: 16,
                bottom: 16,
                child: IgnorePointer(
                    ignoring: sel != null || time.isAnimating,
                    child: AnimatedScale(
                        scale: sel != null || time.isAnimating ? 0 : 1,
                        duration: const Duration(milliseconds: 250),
                        child: FloatingActionButton(
                            shape: const CircleBorder(), onPressed: addMenu, child: const Icon(Icons.add))))),
          ]);
        }));
  }

  @override
  Widget build(BuildContext c) {
    final l = sel;
    return Scaffold(
      appBar: AppBar(title: Text(widget.project.name)),
      body: SafeArea(
          child: Column(children: [
        Expanded(
            flex: 5,
            child: Center(
                child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRect(
                        child: ColoredBox(
                            color: Colors.black,
                            child: Stack(fit: StackFit.expand, children: [
                              for (final x in layers)
                                if (!x.hidden && t >= x.span.start && t <= x.span.end) draw(x)
                            ])))))),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          button(Icons.undo, undo.isEmpty ? null : () => restore(undo, redo)),
          button(Icons.redo, redo.isEmpty ? null : () => restore(redo, undo)),
          button(Icons.first_page, () {
            stop();
            time.value = 0;
          }),
          button(time.isAnimating ? Icons.pause : Icons.play_arrow, () {
            setState(() {
              time.isAnimating ? time.stop() : time.repeat();
            });
            sync();
          }),
          button(Icons.last_page, () {
            stop();
            time.value = 1;
          }),
          button(Icons.control_point_duplicate, l == null ? null : duplicate),
          button(full ? Icons.fullscreen_exit : Icons.fullscreen,
              () => setState(() => full = !full)),
        ]),
        if (!full) Expanded(flex: 4, child: timeline()),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: full || l == null ? const SizedBox(width: double.infinity) : Row(children: [
            tile(Icons.open_with, 'Движение', () => moveMenu(l)),
            tile(Icons.auto_awesome, 'Эффекты', () => effectMenu(l)),
            tile(Icons.diamond, 'Ключ', () {
              stop();
              setState(() {
                save();
                l.keys[t] = l.at(t).copy();
              });
            }),
            if (l.kind == 'Текст') tile(Icons.text_fields, 'Текст', () => textMenu(l)),
            if (l.kind != 'Фото' && l.kind != 'Видео')
              tile(Icons.palette, 'Цвет', () => colorMenu(l)),
            tile(Icons.delete, 'Удалить', () {
              stop();
              l.video?.pause();
              setState(() {
                save();
                layers.remove(l);
                sel = null;
              });
            }),
          ]),
        ),
      ])),
    );
  }
}

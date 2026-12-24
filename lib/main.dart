import 'dart:io';
import 'dart:math';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

const bg = Color(0xFF17131F), panel = Color(0xFF231D30);
const coral = Color(0xFFFF6B4A), violet = Color(0xFF8B6CFF);
const total = 10.0;
const fx = {
  'Цвет и свет': ['Ч/Б', 'Инверсия', 'Сепия', 'Яркость'],
  'Размытие': ['Блюр', 'Размытие в движении'],
  'Искажение': ['Глитч', 'Отразить'],
  'Перемещение': ['Тряска', 'Пульс', 'Вращение', 'Качание'],
  '3D': ['3D-переворот'],
  'Повтор': ['Эхо'],
  'Маска': ['Виньетка', 'Круглая маска'],
  'Прозрачность': ['Вспышка', 'Появление'],
};
const shapes = ['Квадрат', 'Круг', 'Треугольник', 'Звезда', 'Сердце', 'Шестиугольник'];
const matrices = <String, List<double>>{
  'Ч/Б': [.21,.72,.07,0,0, .21,.72,.07,0,0, .21,.72,.07,0,0, 0,0,0,1,0],
  'Инверсия': [-1,0,0,0,255, 0,-1,0,0,255, 0,0,-1,0,255, 0,0,0,1,0],
  'Сепия': [.39,.77,.19,0,0, .35,.69,.17,0,0, .27,.53,.13,0,0, 0,0,0,1,0],
  'Яркость': [1,0,0,0,50, 0,1,0,0,50, 0,0,1,0,50, 0,0,0,1,0],
};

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
  final effects = <String>{};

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

  Future<void> open(Project p) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => Editor(p)));
    setState(() {});
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(
            title: const Row(children: [Logo(size: 34), SizedBox(width: 10), Text('dobrik motion')])),
        body: projects.isEmpty
            ? const Center(child: Text('Пока нет проектов. Нажми «Новый проект».'))
            : ListView(children: [
                for (final p in projects)
                  ListTile(
                      leading: const Logo(),
                      title: Text(p.name),
                      subtitle: Text('Слоёв: ${p.layers.length}'),
                      onTap: () => open(p))
              ]),
        floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: const Text('Новый проект'),
            onPressed: () {
              final p = Project('Проект ${projects.length + 1}');
              projects.add(p);
              open(p);
            }),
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
      final play = time.isAnimating && t >= l.span.start && t <= l.span.end;
      if (!play || (pos - v.value.position).inMilliseconds.abs() > 400) v.seekTo(pos);
      if (play && !v.value.isPlaying) v.play();
      if (!play && v.value.isPlaying) v.pause();
    }
  }

  Future<void> add(String kind) async {
    time.stop();
    sync();
    XFile? file;
    if (kind == 'Фото') file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (kind == 'Видео') file = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if ((kind == 'Фото' || kind == 'Видео') && file == null) return;
    final l = Layer('$kind ${layers.length + 1}', kind, layers.length.isEven ? coral : violet)
      ..path = file?.path;
    if (kind == 'Видео') {
      l.video = VideoPlayerController.file(File(file!.path));
      await l.video!.initialize();
    }
    if (!mounted) return;
    setState(() {
      layers.add(l);
      sel = l;
    });
    sync();
  }

  void addMenu() => showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in ['Фото', 'Видео', 'Текст', ...shapes])
                  ActionChip(
                      label: Text(k),
                      onPressed: () {
                        Navigator.pop(c);
                        add(k);
                      })
              ]))));

  void effectMenu(Layer l) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
          child: SizedBox(
              height: MediaQuery.of(c).size.height * .6,
              child: StatefulBuilder(
                  builder: (c, refresh) => ListView(children: [
                        for (final g in fx.entries)
                          ExpansionTile(title: Text(g.key), children: [
                            for (final e in g.value)
                              SwitchListTile(
                                  title: Text(e),
                                  value: l.effects.contains(e),
                                  onChanged: (on) {
                                    setState(() => on ? l.effects.add(e) : l.effects.remove(e));
                                    refresh(() {});
                                  })
                          ])
                      ])))));

  Widget draw(Layer l) {
    var p = l.at(t);
    Widget w = l.kind == 'Текст'
        ? Text(l.name, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: l.color))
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
    for (final m in matrices.entries) {
      if (l.effects.contains(m.key)) {
        w = ColorFiltered(colorFilter: ColorFilter.matrix(m.value), child: w);
      }
    }
    if (l.effects.contains('Отразить')) w = Transform.flip(flipX: true, child: w);
    if (l.effects.contains('Круглая маска')) w = ClipOval(child: w);
    if (l.effects.contains('Виньетка')) {
      w = ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (r) => const RadialGradient(
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0, .5, 1]).createShader(r),
          child: w);
    }
    if (l.effects.contains('Эхо')) {
      final one = w;
      w = Stack(clipBehavior: Clip.none, children: [
        for (var i = 3; i > 0; i--)
          Transform.translate(
              offset: Offset(i * 18.0, i * -12.0), child: Opacity(opacity: .5 / i, child: one)),
        one
      ]);
    }
    if (l.effects.contains('Глитч')) {
      final d = 4 + 5 * sin(t * 37).abs();
      Widget ghost(Color col, double dx) => Transform.translate(
          offset: Offset(dx, 0),
          child: ColorFiltered(colorFilter: ColorFilter.mode(col, BlendMode.srcIn), child: w));
      w = Stack(children: [ghost(Colors.cyanAccent, -d), ghost(Colors.redAccent, d), w]);
    }
    if (l.effects.contains('Блюр')) {
      w = ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 4, sigmaY: 4), child: w);
    }
    if (l.effects.contains('Размытие в движении')) {
      w = ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 12, sigmaY: 0), child: w);
    }
    if (l.effects.contains('3D-переворот')) {
      w = Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .002)
            ..rotateY(t * pi),
          child: w);
    }
    var angle = p.r;
    if (l.effects.contains('Вращение')) angle += t * pi;
    if (l.effects.contains('Качание')) angle += .25 * sin(t * 2 * pi);
    var scale = p.s;
    if (l.effects.contains('Пульс')) scale *= 1 + .15 * sin(t * 2 * pi * 2);
    var shake = Offset.zero;
    if (l.effects.contains('Тряска')) shake = Offset(sin(t * 71) * 7, cos(t * 53) * 7);
    var opacity = p.o;
    if (l.effects.contains('Вспышка') && (t * 6).floor().isOdd) opacity *= .25;
    if (l.effects.contains('Появление')) opacity *= (t - l.span.start).clamp(0.0, 1.0);
    return Align(
        alignment: Alignment(p.x, p.y),
        child: Transform.translate(
            offset: shake,
            child: Transform.rotate(
                angle: angle,
                child: Transform.scale(
                    scale: scale, child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: w)))));
  }

  Widget slider(String label, double v, double min, double max, void Function(Pose, double) set) =>
      Row(children: [
        SizedBox(width: 90, child: Text(label)),
        Expanded(
            child: Slider(
                value: v,
                min: min,
                max: max,
                onChanged: (n) => setState(() {
                      time.stop();
                      final l = sel!;
                      final p = l.keys.isEmpty ? l.base : l.at(t).copy();
                      set(p, n);
                      if (l.keys.isNotEmpty) l.keys[t] = p;
                    })))
      ]);

  Widget inspector() {
    final l = sel;
    if (l == null) return const Center(child: Text('Добавь слой кнопкой + и выбери его'));
    final p = l.at(t);
    return ListView(padding: const EdgeInsets.all(8), children: [
      Wrap(spacing: 6, children: [
        ActionChip(
            avatar: const Icon(Icons.diamond, size: 16),
            label: Text('Ключ (${l.keys.length})'),
            onPressed: () => setState(() => l.keys[t] = l.at(t).copy())),
        ActionChip(
            avatar: const Icon(Icons.auto_awesome, size: 16),
            label: Text('Эффекты (${l.effects.length})'),
            onPressed: () => effectMenu(l)),
        ActionChip(
            label: const Text('Удалить слой'),
            onPressed: () => setState(() {
                  l.video?.dispose();
                  layers.remove(l);
                  sel = null;
                })),
      ]),
      if (l.kind == 'Текст')
        TextFormField(
            key: ObjectKey(l),
            initialValue: l.name,
            decoration: const InputDecoration(labelText: 'Текст'),
            onChanged: (v) => setState(() => l.name = v)),
      slider('По X', p.x, -1, 1, (q, n) => q.x = n),
      slider('По Y', p.y, -1, 1, (q, n) => q.y = n),
      slider('Размер', p.s, .1, 3, (q, n) => q.s = n),
      slider('Поворот', p.r, -pi, pi, (q, n) => q.r = n),
      slider('Видимость', p.o, 0, 1, (q, n) => q.o = n),
      const Text('Когда слой на экране'),
      RangeSlider(
          values: l.span, min: 0, max: total, onChanged: (v) => setState(() => l.span = v)),
    ]);
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(widget.project.name), actions: [
          IconButton(icon: const Icon(Icons.add_circle, color: coral), onPressed: addMenu)
        ]),
        body: SafeArea(
          child: Column(children: [
            AspectRatio(
                aspectRatio: 1.25,
                child: ClipRect(
                    child: ColoredBox(
                        color: Colors.black,
                        child: Stack(fit: StackFit.expand, children: [
                          for (final l in layers)
                            if (t >= l.span.start && t <= l.span.end) draw(l)
                        ])))),
            Row(children: [
              IconButton(
                  icon: Icon(time.isAnimating ? Icons.pause : Icons.play_arrow),
                  onPressed: () => setState(() {
                        time.isAnimating ? time.stop() : time.repeat();
                        sync();
                      })),
              Expanded(
                  child: Slider(
                      value: time.value,
                      onChanged: (v) {
                        time.stop();
                        time.value = v;
                      })),
              Text('${t.toStringAsFixed(1)} с  '),
            ]),
            SizedBox(
                height: 110,
                child: ListView(children: [
                  for (final l in layers.reversed)
                    GestureDetector(
                        onTap: () => setState(() => sel = l),
                        child: Container(
                            height: 30,
                            margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 12),
                            color: panel,
                            child: LayoutBuilder(
                                builder: (_, b) => Stack(children: [
                                      Positioned(
                                          left: b.maxWidth * l.span.start / total,
                                          width: b.maxWidth * (l.span.end - l.span.start) / total,
                                          top: 0,
                                          bottom: 0,
                                          child: ColoredBox(
                                              color: l.color.withOpacity(sel == l ? .9 : .4))),
                                      for (final k in l.keys.keys)
                                        Positioned(
                                            left: b.maxWidth * k / total - 6,
                                            top: 9,
                                            child: const Icon(Icons.diamond, size: 12)),
                                      Positioned(
                                          left: b.maxWidth * time.value,
                                          width: 2,
                                          top: 0,
                                          bottom: 0,
                                          child: const ColoredBox(color: Colors.white)),
                                      Padding(padding: const EdgeInsets.all(6), child: Text(l.name)),
                                    ]))))
                ])),
            Expanded(child: inspector()),
          ]),
        ),
      );
}

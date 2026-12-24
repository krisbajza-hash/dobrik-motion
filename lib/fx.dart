import 'dart:math';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';

const fx = {
  'Цвет и свет': ['Ч/Б', 'Инверсия', 'Сепия', 'Яркость', 'Контраст', 'Насыщенность', 'Оттенок', 'Тонировка', 'Свечение', 'Экспозиция', 'Температура', 'Колоризация', 'Порог', 'RGB-сплит', 'Градиент', 'Тень', 'Длинная тень'],
  'Размытие': ['Блюр', 'Размытие в движении', 'Зум-размытие', 'Круговое размытие'],
  'Искажение': ['Глитч', 'Глитч-блоки', 'Волна', 'Растяжение', 'Отразить', 'Наклон'],
  'Процедурные': ['Снег', 'Дождь', 'Звёзды', 'Полосы', 'Сетка', 'Шахматы', 'Лучи', 'Шум', 'Сканлайны', 'Молния'],
  '3D': ['3D-переворот'],
  'Перемещение': ['Тряска', 'Пульс', 'Вращение', 'Качание', 'Прыжки', 'Зум', 'Дрожание', 'Колебание', 'Свинг', 'Восьмёрка'],
  'Повтор': ['Эхо', 'Зеркало', 'Плитка', 'Линейный повтор', 'Радиальный повтор', 'Разброс', 'Повтор сердцем'],
  'Маска и ключ': ['Виньетка', 'Скругление', 'Стирание', 'Радиальное стирание', 'Круговое стирание', 'Хромакей'],
  'Прозрачность': ['Вспышка', 'Появление', 'Мерцание', 'Мигание', 'Пульс прозрачности', 'Растворение блоками', 'Выцветание'],
  'Текст': ['Печать', 'Интервал', 'Счётчик', 'Рандомизатор', 'Таймкод'],
};

double rnd(num i) => (sin(i * 12.9898) * 43758.5453).abs() % 1;

String textFx(String s, Map<String, double> e, double since) {
  if (e['Счётчик'] != null) s = '${(since * e['Счётчик']! * 100).floor()}';
  if (e['Таймкод'] != null) s = since.toStringAsFixed(2);
  if (e['Рандомизатор'] != null) {
    final step = (since * 12).floor();
    s = [for (var i = 0; i < s.length; i++) rnd(i + step) < e['Рандомизатор']! ? '#*%&@'[(rnd(i * 7 + step) * 5).floor()] : s[i]].join();
  }
  if (e['Печать'] != null) s = s.substring(0, min(s.length, (since * (1 + e['Печать']! * 12)).floor()));
  return s;
}

class Cut extends CustomClipper<Path> {
  Cut(this.f);
  final Path Function(Size) f;
  @override
  Path getClip(Size size) => f(size);
  @override
  bool shouldReclip(Cut old) => true;
}

Widget strips(Widget w, double Function(int) dx) => Column(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < 14; i++)
        Transform.translate(
            offset: Offset(dx(i), 0),
            child: ClipRect(child: Align(alignment: Alignment(0, -1 + 2 * i / 13), widthFactor: 1, heightFactor: 1 / 14, child: w)))
    ]);

Widget copies(Widget w, int n, Offset Function(int) at, {double Function(int)? scale, double Function(int)? turn, double Function(int)? alpha}) =>
    Stack(clipBehavior: Clip.none, children: [
      for (var i = n; i > 0; i--)
        Transform.translate(
            offset: at(i),
            child: Transform.rotate(
                angle: turn?.call(i) ?? 0,
                child: Transform.scale(scale: scale?.call(i) ?? 1, child: Opacity(opacity: alpha?.call(i) ?? 1, child: w)))),
      w
    ]);

Widget extraFx(Widget w, Map<String, double> e, double t, double since) {
  void on(String n, Widget Function(double v, Widget c) f) {
    final v = e[n];
    if (v != null) w = f(v, w);
  }

  Widget mat(Widget c, List<double> m) => ColorFiltered(colorFilter: ColorFilter.matrix(m), child: c);
  Widget tint(Widget c, Color col) => ColorFiltered(colorFilter: ColorFilter.mode(col, BlendMode.srcIn), child: c);

  on('Хромакей', (v, c) => mat(c, [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 2 * v, -4 * v, 2 * v, 1, 0]));
  on('Экспозиция', (v, c) {
    final k = 1 + v * 1.5;
    return mat(c, [k, 0, 0, 0, 0, 0, k, 0, 0, 0, 0, 0, k, 0, 0, 0, 0, 0, 1, 0]);
  });
  on('Температура', (v, c) => mat(c, [1, 0, 0, 0, v * 90, 0, 1, 0, 0, 0, 0, 0, 1, 0, -v * 90, 0, 0, 0, 1, 0]));
  on('Колоризация', (v, c) {
    final r = 1 - .45 * v, g = 1 - .58 * v;
    return mat(c, [.21 * r, .72 * r, .07 * r, 0, 0, .21 * g, .72 * g, .07 * g, 0, 0, .21, .72, .07, 0, 0, 0, 0, 0, 1, 0]);
  });
  on('Порог', (v, c) {
    final row = [4.2, 14.4, 1.4, 0.0, -20 * 255 * v];
    return mat(c, [...row, ...row, ...row, 0, 0, 0, 1, 0]);
  });
  on('Градиент', (v, c) => ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (r) => LinearGradient(colors: [const Color(0xFF8B6CFF).withOpacity(v), const Color(0xFFFF6B4A).withOpacity(v)]).createShader(r),
      child: c));
  on('RGB-сплит', (v, c) => Stack(children: [
        Transform.translate(offset: Offset(-v * 14, 0), child: Opacity(opacity: .7, child: tint(c, Colors.blue))),
        Transform.translate(offset: Offset(v * 14, 0), child: Opacity(opacity: .7, child: tint(c, Colors.red))),
        Opacity(opacity: .75, child: c)
      ]));

  final over = [for (final n in fx['Процедурные']!) if (e[n] != null) n];
  for (final n in over) {
    w = Stack(children: [w, Positioned.fill(child: CustomPaint(painter: Over(n, e[n]!, t)))]);
  }

  on('Волна', (v, c) => strips(c, (i) => sin(i * .8 + t * 6) * v * 30));
  on('Глитч-блоки', (v, c) => strips(c, (i) {
        final s = (t * 10).floor() + i * 17;
        return rnd(s) > .65 ? (rnd(s + 3) - .5) * v * 90 : 0;
      }));
  on('Растяжение', (v, c) => Transform.scale(scaleX: 1 + v, scaleY: 1 - v * .5, child: c));
  on('Зум-размытие', (v, c) => copies(c, 6, (i) => Offset.zero, scale: (i) => 1 + i * v * .09, alpha: (i) => .22));
  on('Круговое размытие', (v, c) => copies(c, 6, (i) => Offset.zero, turn: (i) => (i - 3.5) * v * .14, alpha: (i) => .25));
  on('Длинная тень', (v, c) => copies(c, 14, (i) => Offset(i * v * 5, i * v * 5), alpha: (i) => .18));
  on('Тень', (v, c) => Stack(clipBehavior: Clip.none, children: [
        Transform.translate(offset: Offset(v * 24, v * 24), child: ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6), child: tint(c, Colors.white38))),
        c
      ]));

  on('Стирание', (v, c) => ClipPath(clipper: Cut((z) => Path()..addRect(Rect.fromLTWH(0, 0, z.width * (1 - v), z.height))), child: c));
  on('Радиальное стирание', (v, c) => ClipPath(
      clipper: Cut((z) => Path()
        ..moveTo(z.width / 2, z.height / 2)
        ..arcTo((Offset.zero & z).inflate(z.longestSide), -pi / 2, max(.01, (1 - v) * 1.99 * pi), false)
        ..close()),
      child: c));
  on('Круговое стирание', (v, c) => ClipPath(
      clipper: Cut((z) => Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & z)
        ..addOval(Rect.fromCircle(center: z.center(Offset.zero), radius: v * z.shortestSide * .7))),
      child: c));
  on('Растворение блоками', (v, c) => ClipPath(
      clipper: Cut((z) {
        final p = Path();
        for (var i = 0; i < 100; i++) {
          if (rnd(i + 1) > v) p.addRect(Rect.fromLTWH(i % 10 * z.width / 10, i ~/ 10 * z.height / 10, z.width / 10 + 1, z.height / 10 + 1));
        }
        return p;
      }),
      child: c));

  on('Линейный повтор', (v, c) => copies(c, 4, (i) => Offset(i * v * 90, i * v * 60)));
  on('Радиальный повтор', (v, c) => copies(c, 8, (i) => Offset.fromDirection(i * pi / 4, 40 + v * 100), scale: (i) => .4));
  on('Разброс', (v, c) => copies(c, 16, (i) => Offset(rnd(i) - .5, rnd(i + 40) - .5) * (120 + v * 300), scale: (i) => .15 + rnd(i + 9) * .25));
  on('Повтор сердцем', (v, c) => copies(c, 18, (i) {
        final a = i * pi / 9;
        return Offset(16 * pow(sin(a), 3).toDouble(), -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a))) * (3 + v * 7);
      }, scale: (i) => .2));

  on('Дрожание', (v, c) {
    final s = (t * 20).floor();
    return Transform.translate(offset: Offset(rnd(s) - .5, rnd(s + 7) - .5) * v * 50, child: c);
  });
  on('Колебание', (v, c) => Transform.translate(offset: Offset(sin(t * 4) * v * 100, 0), child: c));
  on('Свинг', (v, c) => Transform.rotate(alignment: Alignment.topCenter, angle: sin(t * 4) * v, child: c));
  on('Восьмёрка', (v, c) => Transform.translate(offset: Offset(sin(t * 2) * v * 120, sin(t * 4) * v * 60), child: c));

  on('Мерцание', (v, c) => Opacity(opacity: 1 - rnd((t * 24).floor()) * v, child: c));
  on('Мигание', (v, c) => Opacity(opacity: (t * (1 + v * 8)).floor().isOdd ? 0 : 1, child: c));
  on('Пульс прозрачности', (v, c) => Opacity(opacity: 1 - v * (.5 + .5 * sin(t * 5)), child: c));
  on('Выцветание', (v, c) => Opacity(opacity: (1 - since * v / 3).clamp(0.0, 1.0), child: c));
  return w;
}

class Over extends CustomPainter {
  Over(this.n, this.v, this.t);
  final String n;
  final double v, t;
  @override
  void paint(Canvas c, Size z) {
    final w = z.width, h = z.height;
    final p = Paint()
      ..color = Colors.white.withOpacity(.75)
      ..strokeWidth = 1.5;
    c.clipRect(Offset.zero & z);
    final count = (v * 90).round();
    final gap = 6 + (1 - v) * 24;
    if (n == 'Снег' || n == 'Звёзды') {
      for (var i = 0; i < count; i++) {
        final y = (rnd(i + 99) * h + (n == 'Снег' ? t * 30 : 0)) % h;
        c.drawCircle(Offset(rnd(i) * w, y), n == 'Снег' ? 2 : rnd(i + t.floor()) * 2, p);
      }
    } else if (n == 'Дождь' || n == 'Шум') {
      for (var i = 0; i < count * 3; i++) {
        final s = n == 'Шум' ? (t * 24).floor() * 31 : 0;
        final o = Offset(rnd(i + s) * w, (rnd(i + s + 99) * h + (n == 'Дождь' ? t * 250 : 0)) % h);
        c.drawLine(o, o + (n == 'Дождь' ? const Offset(-2, 9) : const Offset(1.5, 0)), p);
      }
    } else if (n == 'Полосы') {
      p.strokeWidth = gap / 2;
      for (var x = -h; x < w; x += gap) {
        c.drawLine(Offset(x, h), Offset(x + h, 0), p);
      }
    } else if (n == 'Сетка' || n == 'Сканлайны') {
      for (var y = 0.0; y < h; y += gap) {
        c.drawLine(Offset(0, y), Offset(w, y), p..color = n == 'Сетка' ? Colors.white70 : Colors.black87);
      }
      for (var x = 0.0; n == 'Сетка' && x < w; x += gap) {
        c.drawLine(Offset(x, 0), Offset(x, h), p);
      }
    } else if (n == 'Шахматы') {
      for (var i = 0; i * gap < w; i++) {
        for (var j = i % 2; j * gap < h; j += 2) {
          c.drawRect(Rect.fromLTWH(i * gap, j * gap, gap, gap), p);
        }
      }
    } else if (n == 'Лучи') {
      final r = Rect.fromCircle(center: z.center(Offset.zero), radius: z.longestSide);
      for (var i = 0; i < 12; i++) {
        c.drawArc(r, i * pi / 6 + t, v * pi / 8, true, p);
      }
    } else if (n == 'Молния') {
      final s = (t * 12).floor();
      var a = Offset(w / 2, 0);
      for (var i = 1; i <= 8; i++) {
        final b = Offset(w / 2 + (rnd(s + i) - .5) * w * v, h * i / 8);
        c.drawLine(a, b, p..color = Colors.cyanAccent..strokeWidth = 3);
        a = b;
      }
    }
  }

  @override
  bool shouldRepaint(Over old) => true;
}

class Browser extends StatefulWidget {
  const Browser(this.preview, {super.key});
  final Widget Function(String) preview;
  @override
  State<Browser> createState() => _Browser();
}

class _Browser extends State<Browser> {
  String? cat;
  @override
  Widget build(BuildContext context) => PopScope(
      canPop: cat == null,
      onPopInvokedWithResult: (did, _) {
        if (!did) setState(() => cat = null);
      },
      child: Scaffold(
          appBar: AppBar(title: Text(cat ?? 'Эффекты'), centerTitle: true),
          body: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: cat == null
                  ? GridView.count(key: const ValueKey(0), crossAxisCount: 2, childAspectRatio: 2.6, mainAxisSpacing: 4, crossAxisSpacing: 4, padding: const EdgeInsets.all(4), children: [
                      for (final (i, g) in fx.keys.indexed)
                        InkWell(
                            onTap: () => setState(() => cat = g),
                            child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.primaries[i % 18].shade900, const Color(0xFF231D30)])),
                                child: Text(g, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))))
                    ])
                  : GridView.count(key: ValueKey(cat), crossAxisCount: 4, childAspectRatio: .72, padding: const EdgeInsets.all(8), children: [
                      for (final n in fx[cat]!)
                        InkWell(
                            onTap: () => Navigator.pop(context, n),
                            child: Column(children: [
                              AspectRatio(aspectRatio: 1, child: Padding(padding: const EdgeInsets.all(4), child: ClipRect(child: ColoredBox(color: Colors.black, child: FittedBox(child: SizedBox(width: 180, height: 180, child: widget.preview(n))))))),
                              Text(n, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 11))
                            ]))
                    ]))));
}

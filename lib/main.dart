import 'package:flutter/material.dart';

void main() => runApp(const DobrikMotionApp());

const bg = Color(0xFF0B0D13);
const panel = Color(0xFF151925);
const panel2 = Color(0xFF1D2433);
const accent = Color(0xFF8B5CF6);
const cyan = Color(0xFF32D6C5);

class DobrikMotionApp extends StatelessWidget {
  const DobrikMotionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'dobrik motion',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(
          primary: accent, secondary: cyan, surface: panel,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const EditorScreen(),
    );
  }
}

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key});
  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  int selectedTool = 0;
  int selectedTrack = 0;
  int playhead = 22;
  bool playing = false;
  bool keyframe = false;
  final List<Track> tracks = [
    Track('Видео 1', Icons.videocam_rounded, const Color(0xFF8065F5), 4, 66),
    Track('Текст', Icons.title_rounded, const Color(0xFF24BFB1), 18, 42),
    Track('Аудио', Icons.graphic_eq_rounded, const Color(0xFFE7A34B), 0, 88),
  ];

  void addTrack() => setState(() {
    tracks.add(Track('Слой ${tracks.length + 1}', Icons.layers_rounded,
        const Color(0xFFDA6CA8), 12, 48));
  });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 720;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          _topBar(),
          Expanded(
            child: wide
                ? Row(children: [
                    SizedBox(width: 76, child: _toolRail()),
                    Expanded(child: Column(children: [
                      Expanded(flex: 6, child: _previewArea()),
                      Expanded(flex: 5, child: _timelineArea()),
                    ])),
                    SizedBox(width: 240, child: _inspector()),
                  ])
                : Column(children: [
                    Expanded(flex: 5, child: _previewArea()),
                    _mobileTools(),
                    Expanded(flex: 5, child: _timelineArea()),
                  ]),
          ),
          _bottomBar(),
        ]),
      ),
    );
  }

  Widget _topBar() => Container(
    height: 58, padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: const BoxDecoration(
      color: panel, border: Border(bottom: BorderSide(color: Colors.white10))),
    child: Row(children: [
      const Icon(Icons.blur_on_rounded, color: accent, size: 27),
      const SizedBox(width: 9),
      const Text('dobrik motion', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      const SizedBox(width: 10),
      const Text('BETA', style: TextStyle(fontSize: 9, color: cyan, letterSpacing: 1.4)),
      const Spacer(),
      IconButton(onPressed: () {}, icon: const Icon(Icons.undo_rounded, size: 20)),
      IconButton(onPressed: () {}, icon: const Icon(Icons.redo_rounded, size: 20)),
      const SizedBox(width: 5),
      FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: accent, padding: const EdgeInsets.symmetric(horizontal: 13)),
        onPressed: _showExportInfo,
        icon: const Icon(Icons.ios_share_rounded, size: 17),
        label: const Text('Экспорт'),
      ),
    ]),
  );

  Widget _previewArea() => Container(
    margin: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFF050609), borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white10)),
    child: Stack(children: [
      const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.movie_creation_outlined, size: 48, color: Colors.white24),
        SizedBox(height: 10),
        Text('Предпросмотр проекта', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
        SizedBox(height: 4),
        Text('Добавь медиа, чтобы начать монтаж', style: TextStyle(color: Colors.white38, fontSize: 12)),
      ])),
      Positioned(left: 12, top: 12, child: _pill('16:9  •  1080p')),
      Positioned(right: 12, top: 8, child: IconButton(
        onPressed: () {}, icon: const Icon(Icons.fullscreen_rounded, color: Colors.white70))),
      Positioned(bottom: 12, left: 12, right: 12, child: Row(children: [
        IconButton(onPressed: () => setState(() => playing = !playing),
          icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 30)),
        Text('00:${(playhead * 2).toString().padLeft(2, '0')}', style: const TextStyle(fontFeatures: [])),
        const Spacer(),
        const Text('00:10:00', style: TextStyle(color: Colors.white54, fontSize: 12)),
      ])),
    ]),
  );

  Widget _mobileTools() => SizedBox(height: 62, child: _toolRail(horizontal: true));

  Widget _toolRail({bool horizontal = false}) {
    final items = [
      (Icons.layers_rounded, 'Слои'),
      (Icons.key_rounded, 'Кадры'),
      (Icons.auto_awesome_rounded, 'Эффекты'),
      (Icons.crop_free_rounded, 'Маска'),
      (Icons.graphic_eq_rounded, 'Звук'),
    ];
    return Container(
      color: panel,
      child: ListView.builder(
        scrollDirection: horizontal ? Axis.horizontal : Axis.vertical,
        itemCount: items.length,
        itemBuilder: (context, i) => InkWell(
          onTap: () => setState(() => selectedTool = i),
          child: Container(
            width: horizontal ? 76 : null, height: horizontal ? 62 : 66,
            margin: const EdgeInsets.all(4), decoration: BoxDecoration(
              color: selectedTool == i ? accent.withOpacity(.18) : Colors.transparent,
              borderRadius: BorderRadius.circular(12)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(items[i].$1, color: selectedTool == i ? accent : Colors.white60, size: 21),
              const SizedBox(height: 4),
              Text(items[i].$2, style: TextStyle(fontSize: 10,
                color: selectedTool == i ? Colors.white : Colors.white54)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _timelineArea() => Container(
    margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white10)),
    child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(12, 8, 8, 8), child: Row(children: [
        const Text('ТАЙМЛАЙН', style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: Colors.white60, fontWeight: FontWeight.bold)),
        const Spacer(),
        IconButton(tooltip: 'Добавить слой', onPressed: addTrack,
          icon: const Icon(Icons.add_circle_outline_rounded, color: cyan, size: 21)),
        IconButton(tooltip: 'Масштаб', onPressed: () {},
          icon: const Icon(Icons.zoom_in_rounded, size: 21)),
      ])),
      const Divider(height: 1, color: Colors.white10),
      Expanded(child: Row(children: [
        SizedBox(width: 94, child: ListView.builder(
          itemCount: tracks.length,
          itemBuilder: (context, i) => InkWell(
            onTap: () => setState(() => selectedTrack = i),
            child: Container(height: 58, padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(color: selectedTrack == i ? accent.withOpacity(.13) : null,
                border: const Border(bottom: BorderSide(color: Colors.white10))),
              child: Row(children: [
                Icon(tracks[i].icon, size: 15, color: tracks[i].color),
                const SizedBox(width: 5),
                Expanded(child: Text(tracks[i].name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10))),
              ]),
            ),
          ),
        )),
        Expanded(child: LayoutBuilder(builder: (context, c) => GestureDetector(
          onHorizontalDragUpdate: (d) => setState(() =>
            playhead = (playhead + (d.delta.dx / 4).round()).clamp(0, 100)),
          onTapDown: (d) => setState(() => playhead = (d.localPosition.dx / c.maxWidth * 100).round().clamp(0, 100)),
          child: Stack(children: [
            Column(children: [
              SizedBox(height: 26, child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(6, (i) => Text('${i * 2}s',
                  style: const TextStyle(fontSize: 9, color: Colors.white38))))),
              Expanded(child: ListView.builder(
                itemCount: tracks.length,
                itemBuilder: (context, i) => SizedBox(height: 58, child: Stack(children: [
                  Container(decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white10)))),
                  Positioned(left: tracks[i].start.toDouble() * c.maxWidth / 100,
                    top: 9, bottom: 9, width: tracks[i].length.toDouble() * c.maxWidth / 100,
                    child: Container(decoration: BoxDecoration(
                      color: tracks[i].color.withOpacity(.28), borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: tracks[i].color.withOpacity(.8))),
                      child: i == 2 ? const Center(child: Icon(Icons.graphic_eq, size: 16, color: Colors.white70)) : null)),
                  if (i == selectedTrack && keyframe)
                    Positioned(left: c.maxWidth * .42, top: 20,
                      child: Transform.rotate(angle: .785, child: Container(width: 10, height: 10, color: cyan))),
                ])),
              )),
            ]),
            Positioned(left: c.maxWidth * playhead / 100, top: 0, bottom: 0,
              child: Container(width: 2, color: cyan)),
          ]),
        ))),
      ])),
      Padding(padding: const EdgeInsets.fromLTRB(10, 4, 10, 8), child: Row(children: [
        Text('Кадр ${playhead * 2}', style: const TextStyle(fontSize: 10, color: Colors.white54)),
        const Spacer(),
        TextButton.icon(onPressed: () => setState(() => keyframe = !keyframe),
          icon: Icon(keyframe ? Icons.key : Icons.add, size: 16),
          label: Text(keyframe ? 'Ключевой кадр ✓' : 'Добавить keyframe'),
          style: TextButton.styleFrom(foregroundColor: cyan, textStyle: const TextStyle(fontSize: 11))),
      ])),
    ]),
  );

  Widget _inspector() => Container(
    color: panel, padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('СВОЙСТВА', style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: Colors.white60, fontWeight: FontWeight.bold)),
      const SizedBox(height: 18),
      Text(tracks[selectedTrack.clamp(0, tracks.length - 1)].name,
        style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 16),
      _property('Позиция X', '0.0'),
      _property('Позиция Y', '0.0'),
      _property('Масштаб', '100%'),
      _property('Поворот', '0°'),
      const SizedBox(height: 12),
      const Text('БЫСТРЫЕ ДЕЙСТВИЯ', style: TextStyle(fontSize: 10, color: Colors.white54)),
      const SizedBox(height: 8),
      OutlinedButton.icon(onPressed: () => setState(() => keyframe = true),
        icon: const Icon(Icons.key, size: 16), label: const Text('Создать keyframe')),
      OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.auto_awesome, size: 16),
        label: const Text('Добавить эффект')),
      OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.crop_free, size: 16),
        label: const Text('Настроить маску')),
    ]),
  );

  Widget _property(String name, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: Row(children: [
      Expanded(child: Text(name, style: const TextStyle(fontSize: 12, color: Colors.white60))),
      Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ]),
  );

  Widget _bottomBar() => Container(height: 28, padding: const EdgeInsets.symmetric(horizontal: 12),
    color: const Color(0xFF080A0F), child: const Row(children: [
      Icon(Icons.circle, size: 7, color: cyan), SizedBox(width: 6),
      Text('Проект готов к редактированию', style: TextStyle(fontSize: 9, color: Colors.white54)),
      Spacer(), Text('dobrik motion  •  v0.1.0', style: TextStyle(fontSize: 9, color: Colors.white38)),
    ]));

  Widget _pill(String text) => Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: const TextStyle(fontSize: 10, color: Colors.white70)));

  void _showExportInfo() => showDialog(context: context, builder: (context) => AlertDialog(
    title: const Text('Экспорт MP4'),
    content: const Text('Интерфейс экспорта будет подключён к видеорендереру на следующем этапе. Сейчас это стартовый UI-прототип редактора.'),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Понятно'))],
  ));
}

class Track {
  Track(this.name, this.icon, this.color, this.start, this.length);
  final String name;
  final IconData icon;
  final Color color;
  final int start;
  final int length;
}

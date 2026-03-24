import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const TinyStepsApp());
}

class TinyStepsApp extends StatelessWidget {
  const TinyStepsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tiny Steps',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFFCFA8)),
        scaffoldBackgroundColor: const Color(0xFFFFF7E9),
        useMaterial3: true,
      ),
      home: const TinyStepsFlow(),
    );
  }
}

enum FlowStage { intro, ready, choose, waiting, result }

enum BlobShapeStyle {
  softPebble,
  wideCloud,
  tallDrop,
  bean,
  wonkyHeart,
  leanPebble,
}

enum BlobFaceStyle { smile, smallSmile, gentle, sleepy, excited, crying }

class CharacterSpec {
  const CharacterSpec({
    required this.label,
    required this.fallbackMessage,
    required this.moods,
    required this.color,
    required this.labelColor,
    required this.shapeStyle,
    required this.faceStyle,
    required this.widthFactor,
    required this.heightFactor,
    required this.anchor,
  });

  final String label;
  final String fallbackMessage;
  final List<String> moods;
  final Color color;
  final Color labelColor;
  final BlobShapeStyle shapeStyle;
  final BlobFaceStyle faceStyle;
  final double widthFactor;
  final double heightFactor;
  final Alignment anchor;
}

const List<CharacterSpec> kCharacters = [
  CharacterSpec(
    label: 'Tired',
    fallbackMessage: 'Take one tiny rest.',
    moods: ['tired'],
    color: Color(0xFFFFD48B),
    labelColor: Color(0xFF5D4330),
    shapeStyle: BlobShapeStyle.softPebble,
    faceStyle: BlobFaceStyle.crying,
    widthFactor: 0.22,
    heightFactor: 0.18,
    anchor: Alignment(-0.52, -0.10),
  ),
  CharacterSpec(
    label: 'Love',
    fallbackMessage: 'Send one warm heart.',
    moods: ['love'],
    color: Color(0xFFF1A6C7),
    labelColor: Color(0xFF5A2C41),
    shapeStyle: BlobShapeStyle.bean,
    faceStyle: BlobFaceStyle.smallSmile,
    widthFactor: 0.22,
    heightFactor: 0.18,
    anchor: Alignment(0.36, -0.14),
  ),
  CharacterSpec(
    label: 'Support',
    fallbackMessage: 'Ask for one small help.',
    moods: ['healing', 'love'],
    color: Color(0xFFFFA08F),
    labelColor: Color(0xFF6A4139),
    shapeStyle: BlobShapeStyle.bean,
    faceStyle: BlobFaceStyle.gentle,
    widthFactor: 0.15,
    heightFactor: 0.14,
    anchor: Alignment(-0.82, 0.26),
  ),
  CharacterSpec(
    label: 'Like',
    fallbackMessage: 'Start with one little like.',
    moods: ['motivation', 'love'],
    color: Color(0xFFA6B8E8),
    labelColor: Color(0xFF3D4468),
    shapeStyle: BlobShapeStyle.tallDrop,
    faceStyle: BlobFaceStyle.smile,
    widthFactor: 0.28,
    heightFactor: 0.24,
    anchor: Alignment(0.02, 0.22),
  ),
  CharacterSpec(
    label: 'Confused',
    fallbackMessage: 'Pick only one next step.',
    moods: ['confused'],
    color: Color(0xFFB8C8F2),
    labelColor: Color(0xFF44506E),
    shapeStyle: BlobShapeStyle.softPebble,
    faceStyle: BlobFaceStyle.gentle,
    widthFactor: 0.20,
    heightFactor: 0.18,
    anchor: Alignment(0.78, 0.20),
  ),
  CharacterSpec(
    label: 'Lonely',
    fallbackMessage: 'Text one kind person.',
    moods: ['lonely'],
    color: Color(0xFFD7B0ED),
    labelColor: Color(0xFF5D4A75),
    shapeStyle: BlobShapeStyle.leanPebble,
    faceStyle: BlobFaceStyle.sleepy,
    widthFactor: 0.15,
    heightFactor: 0.14,
    anchor: Alignment(0.10, 0.52),
  ),
  CharacterSpec(
    label: 'Inspiration',
    fallbackMessage: 'Make one tiny sketch.',
    moods: ['motivation', 'growth'],
    color: Color(0xFFFFA055),
    labelColor: Color(0xFF6A3E1F),
    shapeStyle: BlobShapeStyle.wonkyHeart,
    faceStyle: BlobFaceStyle.excited,
    widthFactor: 0.30,
    heightFactor: 0.23,
    anchor: Alignment(-0.54, 0.82),
  ),
  CharacterSpec(
    label: 'Growth',
    fallbackMessage: 'Just do it, one step.',
    moods: ['growth'],
    color: Color(0xFF8D68D0),
    labelColor: Color(0xFFF7EDFF),
    shapeStyle: BlobShapeStyle.tallDrop,
    faceStyle: BlobFaceStyle.smile,
    widthFactor: 0.24,
    heightFactor: 0.24,
    anchor: Alignment(0.60, 0.84),
  ),
];

class TipEntry {
  const TipEntry({
    required this.actionTip,
    required this.moods,
  });

  factory TipEntry.fromJson(Map<String, dynamic> json) {
    return TipEntry(
      actionTip: json['action_tip'] as String,
      moods: (json['mood'] as List<dynamic>).cast<String>(),
    );
  }

  final String actionTip;
  final List<String> moods;
}

class TinyStepsFlow extends StatefulWidget {
  const TinyStepsFlow({super.key});

  @override
  State<TinyStepsFlow> createState() => _TinyStepsFlowState();
}

class _TinyStepsFlowState extends State<TinyStepsFlow>
    with TickerProviderStateMixin {
  late final AnimationController _orbitController;
  late final AnimationController _floatController;
  late final AnimationController _emojiController;
  List<TipEntry> _tips = const [];
  FlowStage _stage = FlowStage.intro;
  CharacterSpec? _selected;
  Timer? _waitTimer;

  final List<String> _emojis = ['*', 'o', ':)', '<3', '!', 'zZ', '+', 'yay'];

  @override
  void initState() {
    super.initState();
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
    _emojiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _loadTips();
  }

  @override
  void dispose() {
    _waitTimer?.cancel();
    _orbitController.dispose();
    _floatController.dispose();
    _emojiController.dispose();
    super.dispose();
  }

  void _goToReady() {
    setState(() {
      _stage = FlowStage.ready;
    });
  }

  void _goToChoose() {
    setState(() {
      _stage = FlowStage.choose;
    });
  }

  void _selectCharacter(CharacterSpec spec) {
    _waitTimer?.cancel();
    setState(() {
      _selected = spec;
      _stage = FlowStage.waiting;
    });
    _waitTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _stage = FlowStage.result;
      });
    });
  }

  void _backToHome() {
    _waitTimer?.cancel();
    setState(() {
      _selected = null;
      _stage = FlowStage.intro;
    });
  }

  Future<void> _loadTips() async {
    final raw = await rootBundle.loadString('assets/tinysteps.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    if (!mounted) {
      return;
    }
    setState(() {
      _tips = decoded
          .cast<Map<String, dynamic>>()
          .map(TipEntry.fromJson)
          .toList();
    });
  }

  String _resolveActionTip(CharacterSpec spec) {
    for (final mood in spec.moods) {
      for (final tip in _tips) {
        if (tip.moods.contains(mood)) {
          return tip.actionTip;
        }
      }
    }
    return spec.fallbackMessage;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF9EE), Color(0xFFFFF5E4), Color(0xFFFFEFD9)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              const Positioned.fill(child: _PaperDots()),
              Positioned(
                left: -70,
                top: 10,
                child: _BackgroundBlob(
                  width: 220,
                  height: 180,
                  color: const Color(0xFFFFD797),
                ),
              ),
              Positioned(
                right: -50,
                top: 40,
                child: _BackgroundBlob(
                  width: 190,
                  height: 210,
                  color: const Color(0xFFF6BCD3),
                ),
              ),
              Positioned(
                left: -30,
                bottom: -10,
                child: _BackgroundBlob(
                  width: 170,
                  height: 150,
                  color: const Color(0xFFFFB085),
                ),
              ),
              Positioned(
                right: -45,
                bottom: -28,
                child: _BackgroundBlob(
                  width: 190,
                  height: 210,
                  color: const Color(0xFF9C7AE3),
                ),
              ),
              Positioned.fill(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 600),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeIn,
                  child: _buildStage(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStage() {
    return switch (_stage) {
      FlowStage.intro => _IntroStage(
        key: const ValueKey('intro'),
        controller: _orbitController,
        onTapCircle: _goToReady,
      ),
      FlowStage.ready => _ReadyStage(
        key: const ValueKey('ready'),
        onReady: _goToChoose,
      ),
      FlowStage.choose => _ChooseStage(
        key: const ValueKey('choose'),
        controller: _floatController,
        onSelect: _selectCharacter,
      ),
      FlowStage.waiting => _WaitingStage(
        key: const ValueKey('waiting'),
        controller: _emojiController,
        selected: _selected!,
        emojis: _emojis,
      ),
      FlowStage.result => _ResultStage(
          key: const ValueKey('result'),
          selected: _selected!,
          actionTip: _resolveActionTip(_selected!),
          onBackHome: _backToHome,
        ),
    };
  }
}

class _IntroStage extends StatelessWidget {
  const _IntroStage({
    super.key,
    required this.controller,
    required this.onTapCircle,
  });

  final Animation<double> controller;
  final VoidCallback onTapCircle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final center = Offset(size.width / 2, size.height / 2);
        final radius = min(size.width, size.height) * 0.34;
        final circleSize = min(size.width, size.height) * 0.42;

        return AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            return Stack(
              children: [
                for (int i = 0; i < kCharacters.length; i++)
                  _buildOrbitCharacter(
                    size: size,
                    center: center,
                    index: i,
                    radius: radius,
                  ),
                Center(
                  child: GestureDetector(
                    onTap: onTapCircle,
                    child: Container(
                      width: circleSize,
                      height: circleSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.75),
                        border: Border.all(
                          color: const Color(
                            0xFF57453C,
                          ).withValues(alpha: 0.22),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFFFFD9AE,
                            ).withValues(alpha: 0.48),
                            blurRadius: 30,
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'tiny',
                              style: _handStyle(
                                size: 34,
                                weight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'steps',
                              style: _handStyle(
                                size: 42,
                                weight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'tap the circle',
                              style: _handStyle(
                                size: 15,
                                color: const Color(0xFF826B5D),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildOrbitCharacter({
    required Size size,
    required Offset center,
    required int index,
    required double radius,
  }) {
    final spec = kCharacters[index];
    final angle =
        controller.value * pi * 2 + ((pi * 2) / kCharacters.length) * index;
    final dx = center.dx + cos(angle) * radius;
    final dy = center.dy + sin(angle) * (radius * 0.82);
    final blobWidth = size.width * 0.14;
    final blobHeight = size.height * 0.11;

    return Positioned(
      left: dx - blobWidth / 2,
      top: dy - blobHeight / 2,
      child: Transform.rotate(
        angle: sin(angle) * 0.12,
        child: _BlobCharacter(
          spec: spec,
          width: blobWidth,
          height: blobHeight,
          showLabel: false,
        ),
      ),
    );
  }
}

class _ReadyStage extends StatelessWidget {
  const _ReadyStage({super.key, required this.onReady});

  final VoidCallback onReady;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Text(
            'All you need\nis tiny baby step!',
            textAlign: TextAlign.center,
            style: _handStyle(size: 36, weight: FontWeight.w700, height: 1.35),
          ),
          const SizedBox(height: 42),
          Center(
            child: InkWell(
              onTap: onReady,
              borderRadius: BorderRadius.circular(999),
              child: Ink(
                padding: const EdgeInsets.symmetric(
                  horizontal: 34,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFF483A33).withValues(alpha: 0.18),
                    width: 2,
                  ),
                ),
                child: Text(
                  'Ready?',
                  style: _handStyle(size: 34, weight: FontWeight.w700),
                ),
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _ChooseStage extends StatelessWidget {
  const _ChooseStage({
    super.key,
    required this.controller,
    required this.onSelect,
  });

  final Animation<double> controller;
  final ValueChanged<CharacterSpec> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        children: [
          Text(
            'Choose one that you need help!',
            textAlign: TextAlign.center,
            style: _handStyle(size: 28, weight: FontWeight.w700, height: 1.35),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap one floating friend.',
            style: _handStyle(size: 16, color: const Color(0xFF8B7466)),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, constraints.maxHeight);
                return AnimatedBuilder(
                  animation: controller,
                  builder: (context, child) {
                    return Stack(
                      children: [
                        for (int i = 0; i < kCharacters.length; i++)
                          _buildFloatingCharacter(size, kCharacters[i], i),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingCharacter(Size size, CharacterSpec spec, int index) {
    final phase = controller.value * pi * 2 + index * 0.8;
    final baseX = (spec.anchor.x + 1) / 2 * size.width;
    final baseY = (spec.anchor.y + 1) / 2 * size.height;
    final x = baseX + sin(phase) * 14;
    final y = baseY + cos(phase * 1.2) * 16;
    final width = size.width * spec.widthFactor;
    final height = size.height * spec.heightFactor;

    return Positioned(
      left: x - width / 2,
      top: y - height / 2,
      child: Transform.rotate(
        angle: sin(phase) * 0.05,
        child: GestureDetector(
          onTap: () => onSelect(spec),
          child: _BlobCharacter(
            spec: spec,
            width: width,
            height: height,
            showLabel: true,
          ),
        ),
      ),
    );
  }
}

class _WaitingStage extends StatelessWidget {
  const _WaitingStage({
    super.key,
    required this.controller,
    required this.selected,
    required this.emojis,
  });

  final Animation<double> controller;
  final CharacterSpec selected;
  final List<String> emojis;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final progress = controller.value;
        return Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 180,
                    height: 180,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Center(
                          child: _BlobCharacter(
                            spec: selected,
                            width: 112,
                            height: 112,
                            showLabel: false,
                          ),
                        ),
                        for (int i = 0; i < emojis.length; i++)
                          _EmojiBurst(
                            text: emojis[i],
                            index: i,
                            progress: progress,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'wait...',
                    style: _handStyle(size: 30, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: 100,
                    child: LinearProgressIndicator(
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(999),
                      valueColor: AlwaysStoppedAnimation<Color>(selected.color),
                      backgroundColor: Colors.white.withValues(alpha: 0.7),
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

class _ResultStage extends StatelessWidget {
  const _ResultStage({
    super.key,
    required this.selected,
    required this.actionTip,
    required this.onBackHome,
  });

  final CharacterSpec selected;
  final String actionTip;
  final VoidCallback onBackHome;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 38, 26, 28),
      child: Column(
        children: [
          const Spacer(),
          SizedBox(
            width: 280,
            height: 250,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 4,
                  top: 8,
                  child: Transform.rotate(
                    angle: -0.35,
                    child: Container(
                      width: 78,
                      height: 5,
                      decoration: BoxDecoration(
                        color: const Color(0xFF8A7768),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 44,
                  top: 12,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      border: Border.all(
                        color: const Color(0xFF8A7768),
                        width: 3,
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned.fill(
                  top: 20,
                  child: CustomPaint(
                    painter: _TagPainter(
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(38, 54, 38, 34),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _BlobCharacter(
                            spec: selected,
                            width: 88,
                            height: 88,
                            showLabel: false,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            actionTip,
                            textAlign: TextAlign.center,
                            style: _handStyle(
                              size: 28,
                              weight: FontWeight.w700,
                              color: const Color(0xFF2F2A28),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: onBackHome,
            child: Text(
              'Back to home',
              style: _handStyle(size: 22, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _BlobCharacter extends StatelessWidget {
  const _BlobCharacter({
    required this.spec,
    required this.width,
    required this.height,
    required this.showLabel,
  });

  final CharacterSpec spec;
  final double width;
  final double height;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final child = SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _BlobPainter(color: spec.color, shapeStyle: spec.shapeStyle),
        child: Padding(
          padding: EdgeInsets.all(min(width, height) * 0.16),
          child: CustomPaint(
            painter: _FacePainter(
              style: spec.faceStyle,
              color: const Color(0xFF3A322E).withValues(alpha: 0.65),
              strokeWidth: max(2, min(width, height) * 0.025),
            ),
            child:
                showLabel
                    ? Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: height * 0.28),
                        child: Text(
                          spec.label,
                          textAlign: TextAlign.center,
                          style: _handStyle(
                            size: min(width, height) * 0.16,
                            weight: FontWeight.w700,
                            color: spec.labelColor,
                          ),
                        ),
                      ),
                    )
                    : null,
          ),
        ),
      ),
    );

    return Material(color: Colors.transparent, child: child);
  }
}

class _EmojiBurst extends StatelessWidget {
  const _EmojiBurst({
    required this.text,
    required this.index,
    required this.progress,
  });

  final String text;
  final int index;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final angle = (pi * 2 / 8) * index + progress * pi * 2;
    final distance = 48 + sin(progress * pi * 2 + index) * 14;
    final dx = cos(angle) * distance;
    final dy = sin(angle) * distance;
    return Positioned(
      left: 90 + dx,
      top: 90 + dy,
      child: Opacity(
        opacity: 0.55 + ((sin(progress * pi * 2 + index) + 1) / 2) * 0.45,
        child: Transform.scale(
          scale: 0.8 + ((cos(progress * pi * 2 + index) + 1) / 2) * 0.4,
          child: Text(
            text,
            style: _handStyle(
              size: 18,
              weight: FontWeight.w700,
              color: const Color(0xFF6D5C52),
            ),
          ),
        ),
      ),
    );
  }
}

class _BackgroundBlob extends StatelessWidget {
  const _BackgroundBlob({
    required this.width,
    required this.height,
    required this.color,
  });

  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(120),
      ),
    );
  }
}

class _PaperDots extends StatelessWidget {
  const _PaperDots();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DottedPaperPainter(color: const Color(0xFFDCCFB8)),
    );
  }
}

TextStyle _handStyle({
  required double size,
  FontWeight weight = FontWeight.w600,
  Color color = const Color(0xFF2F2825),
  double letterSpacing = 0.6,
  double? height,
}) {
  return TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}

class _BlobPainter extends CustomPainter {
  const _BlobPainter({required this.color, required this.shapeStyle});

  final Color color;
  final BlobShapeStyle shapeStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final path = switch (shapeStyle) {
      BlobShapeStyle.softPebble => _buildSoftPebble(size),
      BlobShapeStyle.wideCloud => _buildWideCloud(size),
      BlobShapeStyle.tallDrop => _buildTallDrop(size),
      BlobShapeStyle.bean => _buildBean(size),
      BlobShapeStyle.wonkyHeart => _buildWonkyHeart(size),
      BlobShapeStyle.leanPebble => _buildLeanPebble(size),
    };

    canvas.drawPath(path, Paint()..color = color);
  }

  Path _buildSoftPebble(Size size) {
    return Path()
      ..moveTo(size.width * 0.18, size.height * 0.10)
      ..quadraticBezierTo(
        size.width * 0.56,
        0,
        size.width * 0.88,
        size.height * 0.16,
      )
      ..quadraticBezierTo(
        size.width,
        size.height * 0.38,
        size.width * 0.90,
        size.height * 0.82,
      )
      ..quadraticBezierTo(
        size.width * 0.64,
        size.height,
        size.width * 0.18,
        size.height * 0.90,
      )
      ..quadraticBezierTo(
        0,
        size.height * 0.58,
        size.width * 0.18,
        size.height * 0.10,
      )
      ..close();
  }

  Path _buildWideCloud(Size size) {
    return Path()
      ..moveTo(size.width * 0.12, size.height * 0.22)
      ..quadraticBezierTo(
        size.width * 0.40,
        size.height * -0.02,
        size.width * 0.74,
        size.height * 0.08,
      )
      ..quadraticBezierTo(
        size.width * 1.02,
        size.height * 0.24,
        size.width * 0.94,
        size.height * 0.56,
      )
      ..quadraticBezierTo(
        size.width * 0.96,
        size.height * 0.90,
        size.width * 0.62,
        size.height * 0.92,
      )
      ..quadraticBezierTo(
        size.width * 0.34,
        size.height * 1.04,
        size.width * 0.10,
        size.height * 0.76,
      )
      ..quadraticBezierTo(
        size.width * -0.02,
        size.height * 0.46,
        size.width * 0.12,
        size.height * 0.22,
      )
      ..close();
  }

  Path _buildTallDrop(Size size) {
    return Path()
      ..moveTo(size.width * 0.28, size.height * 0.06)
      ..quadraticBezierTo(
        size.width * 0.52,
        size.height * -0.02,
        size.width * 0.80,
        size.height * 0.12,
      )
      ..quadraticBezierTo(
        size.width * 1.02,
        size.height * 0.36,
        size.width * 0.88,
        size.height * 0.84,
      )
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 1.02,
        size.width * 0.40,
        size.height * 0.95,
      )
      ..quadraticBezierTo(
        size.width * 0.02,
        size.height * 0.80,
        size.width * 0.10,
        size.height * 0.34,
      )
      ..quadraticBezierTo(
        size.width * 0.14,
        size.height * 0.14,
        size.width * 0.28,
        size.height * 0.06,
      )
      ..close();
  }

  Path _buildBean(Size size) {
    return Path()
      ..moveTo(size.width * 0.22, size.height * 0.16)
      ..quadraticBezierTo(
        size.width * 0.54,
        0,
        size.width * 0.82,
        size.height * 0.18,
      )
      ..quadraticBezierTo(
        size.width * 0.98,
        size.height * 0.40,
        size.width * 0.80,
        size.height * 0.68,
      )
      ..quadraticBezierTo(
        size.width * 0.64,
        size.height * 0.98,
        size.width * 0.26,
        size.height * 0.90,
      )
      ..quadraticBezierTo(
        size.width * -0.02,
        size.height * 0.72,
        size.width * 0.08,
        size.height * 0.42,
      )
      ..quadraticBezierTo(
        size.width * 0.10,
        size.height * 0.24,
        size.width * 0.22,
        size.height * 0.16,
      )
      ..close();
  }

  Path _buildWonkyHeart(Size size) {
    return Path()
      ..moveTo(size.width * 0.20, size.height * 0.30)
      ..quadraticBezierTo(
        size.width * 0.16,
        size.height * 0.02,
        size.width * 0.40,
        size.height * 0.08,
      )
      ..quadraticBezierTo(
        size.width * 0.54,
        size.height * 0.12,
        size.width * 0.58,
        size.height * 0.26,
      )
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.02,
        size.width * 0.90,
        size.height * 0.18,
      )
      ..quadraticBezierTo(
        size.width * 1.02,
        size.height * 0.40,
        size.width * 0.82,
        size.height * 0.68,
      )
      ..quadraticBezierTo(
        size.width * 0.68,
        size.height * 0.90,
        size.width * 0.54,
        size.height * 0.98,
      )
      ..quadraticBezierTo(
        size.width * 0.34,
        size.height * 0.90,
        size.width * 0.16,
        size.height * 0.68,
      )
      ..quadraticBezierTo(
        0,
        size.height * 0.50,
        size.width * 0.20,
        size.height * 0.30,
      )
      ..close();
  }

  Path _buildLeanPebble(Size size) {
    return Path()
      ..moveTo(size.width * 0.22, size.height * 0.08)
      ..quadraticBezierTo(
        size.width * 0.62,
        size.height * -0.02,
        size.width * 0.88,
        size.height * 0.20,
      )
      ..quadraticBezierTo(
        size.width,
        size.height * 0.46,
        size.width * 0.90,
        size.height * 0.84,
      )
      ..quadraticBezierTo(
        size.width * 0.70,
        size.height * 1.02,
        size.width * 0.24,
        size.height * 0.92,
      )
      ..quadraticBezierTo(
        size.width * 0.06,
        size.height * 0.74,
        size.width * 0.10,
        size.height * 0.42,
      )
      ..quadraticBezierTo(
        size.width * 0.12,
        size.height * 0.18,
        size.width * 0.22,
        size.height * 0.08,
      )
      ..close();
  }

  @override
  bool shouldRepaint(covariant _BlobPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.shapeStyle != shapeStyle;
  }
}

class _FacePainter extends CustomPainter {
  const _FacePainter({
    required this.style,
    required this.color,
    required this.strokeWidth,
  });

  final BlobFaceStyle style;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint =
        Paint()
          ..color = color
          ..strokeCap = StrokeCap.round
          ..strokeWidth = strokeWidth
          ..style = PaintingStyle.stroke;
    final fillPaint = Paint()..color = color;
    final eyeRadius = max(2.0, size.shortestSide * 0.045);
    final leftEye = Offset(size.width * 0.35, size.height * 0.36);
    final rightEye = Offset(size.width * 0.65, size.height * 0.36);

    switch (style) {
      case BlobFaceStyle.sleepy:
        canvas.drawLine(
          Offset(size.width * 0.27, size.height * 0.36),
          Offset(size.width * 0.41, size.height * 0.36),
          linePaint,
        );
        canvas.drawLine(
          Offset(size.width * 0.59, size.height * 0.36),
          Offset(size.width * 0.73, size.height * 0.36),
          linePaint,
        );
      case BlobFaceStyle.excited:
        canvas.drawLine(
          Offset(size.width * 0.27, size.height * 0.34),
          Offset(size.width * 0.39, size.height * 0.40),
          linePaint,
        );
        canvas.drawLine(
          Offset(size.width * 0.39, size.height * 0.34),
          Offset(size.width * 0.27, size.height * 0.40),
          linePaint,
        );
        canvas.drawLine(
          Offset(size.width * 0.61, size.height * 0.34),
          Offset(size.width * 0.73, size.height * 0.40),
          linePaint,
        );
        canvas.drawLine(
          Offset(size.width * 0.73, size.height * 0.34),
          Offset(size.width * 0.61, size.height * 0.40),
          linePaint,
        );
      default:
        canvas.drawCircle(leftEye, eyeRadius, fillPaint);
        canvas.drawCircle(rightEye, eyeRadius, fillPaint);
    }

    final mouth = Path();
    switch (style) {
      case BlobFaceStyle.smile:
        mouth.moveTo(size.width * 0.24, size.height * 0.62);
        mouth.quadraticBezierTo(
          size.width * 0.50,
          size.height * 0.78,
          size.width * 0.76,
          size.height * 0.62,
        );
      case BlobFaceStyle.smallSmile:
        mouth.moveTo(size.width * 0.34, size.height * 0.62);
        mouth.quadraticBezierTo(
          size.width * 0.50,
          size.height * 0.72,
          size.width * 0.66,
          size.height * 0.62,
        );
      case BlobFaceStyle.gentle:
        mouth.moveTo(size.width * 0.40, size.height * 0.60);
        mouth.quadraticBezierTo(
          size.width * 0.50,
          size.height * 0.67,
          size.width * 0.60,
          size.height * 0.60,
        );
      case BlobFaceStyle.sleepy:
        mouth.moveTo(size.width * 0.32, size.height * 0.66);
        mouth.quadraticBezierTo(
          size.width * 0.50,
          size.height * 0.76,
          size.width * 0.68,
          size.height * 0.66,
        );
      case BlobFaceStyle.excited:
        final rect = Rect.fromCenter(
          center: Offset(size.width * 0.50, size.height * 0.68),
          width: size.width * 0.18,
          height: size.height * 0.18,
        );
        canvas.drawArc(rect, 0, pi, false, linePaint);
        final blushPaint =
            Paint()
              ..color = color.withValues(alpha: 0.7)
              ..strokeWidth = strokeWidth * 0.8
              ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(size.width * 0.15, size.height * 0.68),
          Offset(size.width * 0.18, size.height * 0.76),
          blushPaint,
        );
        canvas.drawLine(
          Offset(size.width * 0.19, size.height * 0.67),
          Offset(size.width * 0.22, size.height * 0.75),
          blushPaint,
        );
        canvas.drawLine(
          Offset(size.width * 0.78, size.height * 0.68),
          Offset(size.width * 0.81, size.height * 0.76),
          blushPaint,
        );
        canvas.drawLine(
          Offset(size.width * 0.82, size.height * 0.67),
          Offset(size.width * 0.85, size.height * 0.75),
          blushPaint,
        );
        return;
      case BlobFaceStyle.crying:
        mouth.moveTo(size.width * 0.30, size.height * 0.70);
        mouth.quadraticBezierTo(
          size.width * 0.50,
          size.height * 0.58,
          size.width * 0.70,
          size.height * 0.70,
        );
        canvas.drawLine(
          Offset(leftEye.dx, leftEye.dy + eyeRadius * 1.5),
          Offset(leftEye.dx - eyeRadius * 0.4, leftEye.dy + eyeRadius * 3),
          linePaint..strokeWidth = strokeWidth * 0.75,
        );
    }

    canvas.drawPath(mouth, linePaint);
  }

  @override
  bool shouldRepaint(covariant _FacePainter oldDelegate) {
    return oldDelegate.style != style ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class _DottedPaperPainter extends CustomPainter {
  const _DottedPaperPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.55);
    const gap = 24.0;
    for (double y = 18; y < size.height; y += gap) {
      for (double x = 18; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DottedPaperPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _TagPainter extends CustomPainter {
  const _TagPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path =
        Path()
          ..moveTo(size.width * 0.18, size.height * 0.10)
          ..lineTo(size.width * 0.90, size.height * 0.10)
          ..quadraticBezierTo(
            size.width * 0.96,
            size.height * 0.10,
            size.width * 0.96,
            size.height * 0.18,
          )
          ..lineTo(size.width * 0.96, size.height * 0.82)
          ..quadraticBezierTo(
            size.width * 0.96,
            size.height * 0.90,
            size.width * 0.88,
            size.height * 0.90,
          )
          ..lineTo(size.width * 0.18, size.height * 0.90)
          ..quadraticBezierTo(
            size.width * 0.10,
            size.height * 0.90,
            size.width * 0.10,
            size.height * 0.82,
          )
          ..lineTo(size.width * 0.10, size.height * 0.33)
          ..quadraticBezierTo(
            size.width * 0.10,
            size.height * 0.24,
            size.width * 0.18,
            size.height * 0.10,
          )
          ..close();

    final paint = Paint()..color = color;
    final border =
        Paint()
          ..color = const Color(0xFF7D6A5C).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;

    canvas.drawShadow(path, const Color(0x22000000), 10, false);
    canvas.drawPath(path, paint);
    canvas.drawPath(path, border);
  }

  @override
  bool shouldRepaint(covariant _TagPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

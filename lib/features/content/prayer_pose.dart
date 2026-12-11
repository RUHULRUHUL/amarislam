import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Side view of one prayer position, drawn as a simple figure facing right.
///
/// It moves into place from standing once, and again when tapped. With reduced
/// motion switched on, in the app or on the phone, it is a still picture.
class PrayerPose extends StatefulWidget {
  const PrayerPose({super.key, required this.pose});

  /// `stand`, `takbir`, `bow`, `prostrate` or `sit`.
  final String pose;

  static const names = ['stand', 'takbir', 'bow', 'prostrate', 'sit'];

  @override
  State<PrayerPose> createState() => _PrayerPoseState();
}

class _PrayerPoseState extends State<PrayerPose>
    with SingleTickerProviderStateMixin {
  late final _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  bool get _still =>
      Get.find<SettingsController>().reduceMotion.value ||
      MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _play();
  }

  void _play() {
    if (_still) {
      _move.value = 1;
    } else {
      _move.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'pose_${widget.pose}'.tr,
    child: GestureDetector(
      onTap: _play,
      child: Center(
        child: SizedBox.square(
          dimension: 160,
          child: AnimatedBuilder(
            animation: _move,
            builder: (context, _) => CustomPaint(
              painter: _FigurePainter(
                pose: widget.pose,
                progress: Curves.easeInOut.transform(_move.value),
                color: Theme.of(context).colorScheme.primary,
                floor: Theme.of(context).colorScheme.outline,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Joints in a 100×100 square: head, neck, hip, knee, foot, elbow, hand.
const _poses = <String, List<Offset>>{
  'stand': [
    Offset(50, 15),
    Offset(50, 27),
    Offset(50, 56),
    Offset(51, 74),
    Offset(50, 92),
    Offset(45, 42),
    Offset(56, 49),
  ],
  'takbir': [
    Offset(50, 15),
    Offset(50, 27),
    Offset(50, 56),
    Offset(51, 74),
    Offset(50, 92),
    Offset(65, 34),
    Offset(60, 17),
  ],
  'bow': [
    Offset(82, 52),
    Offset(70, 53),
    Offset(40, 55),
    Offset(43, 74),
    Offset(42, 92),
    Offset(56, 64),
    Offset(45, 73),
  ],
  'prostrate': [
    Offset(82, 86),
    Offset(70, 80),
    Offset(40, 70),
    Offset(50, 91),
    Offset(24, 90),
    Offset(66, 87),
    Offset(77, 92),
  ],
  'sit': [
    Offset(43, 36),
    Offset(42, 48),
    Offset(40, 78),
    Offset(65, 90),
    Offset(33, 91),
    Offset(47, 66),
    Offset(59, 82),
  ],
};

class _FigurePainter extends CustomPainter {
  const _FigurePainter({
    required this.pose,
    required this.progress,
    required this.color,
    required this.floor,
  });

  final String pose;
  final double progress;
  final Color color;
  final Color floor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final from = _poses['stand']!;
    final to = _poses[pose] ?? from;
    final p = [
      for (var i = 0; i < from.length; i++)
        Offset.lerp(from[i], to[i], progress)!,
    ];
    final [head, neck, hip, knee, foot, elbow, hand] = p;

    final line = Paint()
      ..color = color
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      const Offset(8, 96),
      const Offset(92, 96),
      Paint()
        ..color = floor
        ..strokeWidth = 1.5,
    );
    canvas.drawPath(
      Path()
        ..moveTo(neck.dx, neck.dy)
        ..lineTo(hip.dx, hip.dy)
        ..lineTo(knee.dx, knee.dy)
        ..lineTo(foot.dx, foot.dy),
      line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(neck.dx, neck.dy)
        ..lineTo(elbow.dx, elbow.dy)
        ..lineTo(hand.dx, hand.dy),
      line..strokeWidth = 4,
    );
    canvas.drawCircle(head, 7, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_FigurePainter old) =>
      old.progress != progress || old.pose != pose || old.color != color;
}

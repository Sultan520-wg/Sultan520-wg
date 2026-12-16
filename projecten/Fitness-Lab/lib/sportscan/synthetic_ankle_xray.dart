import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A project-authored, synthetic AP ankle teaching illustration.
/// It contains no patient image, identifiers, or external licensed material.
class SyntheticAnkleXrayPainter extends CustomPainter {
  const SyntheticAnkleXrayPainter({required this.caseId});

  final String caseId;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1200, size.height / 900);
    const film = Rect.fromLTWH(0, 0, 1200, 900);
    canvas.drawRect(
      film,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, 0.1),
          radius: 0.8,
          colors: [Color(0xFF202B32), Color(0xFF071017), Color(0xFF03080C)],
          stops: [0, 0.65, 1],
        ).createShader(film),
    );
    _drawGrain(canvas, caseId == 'subtleFinding' ? 71 : 93);
    _drawSoftTissue(canvas);
    _drawTibia(canvas);
    _drawFibula(canvas);
    _drawTalusAndFoot(canvas);
    _drawJointSpaces(canvas);
    if (caseId == 'subtleFinding') {
      _drawAvulsionChip(canvas, subtle: false);
    } else {
      _drawAvulsionChip(canvas, subtle: true);
    }
    canvas.restore();
  }

  void _drawGrain(Canvas canvas, int seed) {
    final random = math.Random(seed);
    final paint = Paint()..style = PaintingStyle.fill;
    for (var index = 0; index < 460; index++) {
      final x = random.nextDouble() * 1200;
      final y = random.nextDouble() * 900;
      final alpha = 14 + random.nextInt(35);
      paint.color = Color.fromARGB(alpha, 203, 224, 232);
      final radius = random.nextDouble() * 1.5 + 0.25;
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
    final frame = Paint()
      ..color = const Color(0x1BDBEDF5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(28, 28, 1144, 844),
        const Radius.circular(9),
      ),
      frame,
    );
  }

  void _drawSoftTissue(Canvas canvas) {
    final haze = Paint()
      ..color = const Color(0x145B7888)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 42);
    canvas.drawOval(const Rect.fromLTWH(340, 125, 515, 650), haze);
    final lateral = Paint()
      ..color = caseId == 'subtleFinding'
          ? const Color(0x1EAFD1DB)
          : const Color(0x0F9AB7C2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 31);
    canvas.drawOval(const Rect.fromLTWH(698, 490, 190, 185), lateral);
  }

  void _drawTibia(Canvas canvas) {
    final tibia = Path()
      ..moveTo(435, 72)
      ..cubicTo(463, 53, 558, 53, 585, 73)
      ..lineTo(576, 442)
      ..cubicTo(580, 505, 625, 543, 665, 578)
      ..cubicTo(671, 594, 658, 615, 639, 629)
      ..cubicTo(600, 655, 550, 661, 504, 657)
      ..cubicTo(458, 664, 407, 653, 367, 629)
      ..cubicTo(348, 617, 337, 597, 346, 582)
      ..cubicTo(390, 543, 431, 505, 435, 442)
      ..close();
    _drawBone(canvas, tibia, const Rect.fromLTWH(330, 48, 350, 640));
    final marrow = Path()
      ..moveTo(476, 93)
      ..cubicTo(492, 83, 527, 83, 545, 93)
      ..lineTo(539, 448)
      ..cubicTo(535, 500, 568, 545, 605, 588)
      ..cubicTo(555, 613, 462, 614, 400, 589)
      ..cubicTo(439, 544, 468, 499, 471, 448)
      ..close();
    canvas.drawPath(
      marrow,
      Paint()
        ..color = const Color(0xFF0B151B)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11),
    );
    _drawBoneEdge(canvas, tibia);
  }

  void _drawFibula(Canvas canvas) {
    final fibula = Path()
      ..moveTo(711, 112)
      ..cubicTo(737, 99, 777, 105, 791, 124)
      ..cubicTo(784, 290, 779, 420, 777, 526)
      ..cubicTo(781, 572, 801, 612, 811, 652)
      ..cubicTo(817, 680, 799, 698, 779, 699)
      ..cubicTo(758, 694, 747, 672, 745, 645)
      ..cubicTo(739, 590, 718, 562, 697, 530)
      ..cubicTo(699, 394, 704, 241, 711, 112)
      ..close();
    _drawBone(canvas, fibula, const Rect.fromLTWH(685, 92, 150, 625));
    _drawBoneEdge(canvas, fibula);
    final marrow = Paint()
      ..color = const Color(0xFF0B1419)
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawLine(const Offset(751, 151), const Offset(741, 505), marrow);
  }

  void _drawTalusAndFoot(Canvas canvas) {
    final talus = Path()
      ..moveTo(389, 651)
      ..cubicTo(405, 606, 456, 588, 506, 592)
      ..cubicTo(561, 585, 616, 600, 644, 642)
      ..cubicTo(654, 672, 630, 708, 595, 721)
      ..cubicTo(534, 739, 453, 733, 408, 706)
      ..cubicTo(387, 693, 380, 672, 389, 651)
      ..close();
    _drawBone(canvas, talus, const Rect.fromLTWH(373, 578, 290, 166));
    _drawBoneEdge(canvas, talus);

    final calcaneus = Path()
      ..moveTo(472, 721)
      ..cubicTo(510, 696, 566, 705, 605, 735)
      ..cubicTo(652, 768, 674, 812, 650, 841)
      ..cubicTo(623, 870, 540, 863, 492, 840)
      ..cubicTo(454, 823, 432, 793, 442, 759)
      ..cubicTo(446, 742, 456, 729, 472, 721)
      ..close();
    _drawBone(canvas, calcaneus, const Rect.fromLTWH(427, 691, 255, 180));
    _drawBoneEdge(canvas, calcaneus);

    final footline = Paint()
      ..color = const Color(0x83EAF4F6)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
    canvas.drawLine(const Offset(617, 765), const Offset(842, 795), footline);
    canvas.drawLine(const Offset(611, 778), const Offset(835, 816), footline);
  }

  void _drawJointSpaces(Canvas canvas) {
    final joint = Paint()
      ..color = const Color(0xFF071016)
      ..strokeWidth = 19
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(367, 638), const Offset(505, 660), joint);
    canvas.drawLine(const Offset(644, 638), const Offset(780, 655), joint);
    final tibiofibular = Paint()
      ..color = const Color(0xFF091117)
      ..strokeWidth = 24;
    canvas.drawLine(
      const Offset(643, 178),
      const Offset(679, 481),
      tibiofibular,
    );
  }

  void _drawAvulsionChip(Canvas canvas, {required bool subtle}) {
    final chip = Path()
      ..moveTo(805, 681)
      ..lineTo(832, 676)
      ..lineTo(842, 692)
      ..lineTo(820, 705)
      ..close();
    final glow = Paint()
      ..color = subtle ? const Color(0x2596A8B1) : const Color(0x95EFF7F8)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, subtle ? 10 : 4);
    canvas.drawPath(chip, glow);
    canvas.drawPath(
      chip,
      Paint()
        ..color = subtle ? const Color(0x7E9EABB1) : const Color(0xFFDCE8EB),
    );
    if (subtle) {
      final hairline = Paint()
        ..color = const Color(0x6593A3AA)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(773, 660), const Offset(785, 673), hairline);
    }
  }

  void _drawBone(Canvas canvas, Path path, Rect bounds) {
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x708BA4AF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 19),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF526670),
            Color(0xFFD2DEE1),
            Color(0xFF8499A2),
            Color(0xFFCBD8DC),
          ],
          stops: [0, 0.3, 0.62, 1],
        ).createShader(bounds),
    );
  }

  void _drawBoneEdge(Canvas canvas, Path path) {
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xBCE7F1F3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
  }

  @override
  bool shouldRepaint(covariant SyntheticAnkleXrayPainter oldDelegate) =>
      oldDelegate.caseId != caseId;
}

Future<Uint8List> renderSyntheticAnklePng(String caseId) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const size = Size(1200, 900);
  SyntheticAnkleXrayPainter(caseId: caseId).paint(canvas, size);
  final picture = recorder.endRecording();
  final image = await picture.toImage(1200, 900);
  picture.dispose();
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('Could not render the teaching image.');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
  }
}

import 'package:flutter/material.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';

class TrackPreview extends StatelessWidget {
  const TrackPreview({required this.points, super.key});

  final List<TrackPoint> points;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      height: 260,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _GridPainter(color: colors.outlineVariant)),
          if (points.isEmpty)
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.route_outlined, size: 48),
                  SizedBox(height: 8),
                  Text('Нажмите «Старт», чтобы построить трек'),
                ],
              ),
            )
          else
            CustomPaint(
              painter: _TrackPainter(points: points, color: colors.primary),
            ),
        ],
      ),
    );
  }
}

class _TrackPainter extends CustomPainter {
  const _TrackPainter({required this.points, required this.color});

  final List<TrackPoint> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const padding = 28.0;
    final drawingSize = Size(
      size.width - padding * 2,
      size.height - padding * 2,
    );

    if (points.length == 1) {
      canvas.drawCircle(
        Offset(size.width / 2, size.height / 2),
        6,
        Paint()..color = color,
      );
      return;
    }

    final latitudes = points.map((point) => point.latitude);
    final longitudes = points.map((point) => point.longitude);
    final minLatitude = latitudes.reduce((a, b) => a < b ? a : b);
    final maxLatitude = latitudes.reduce((a, b) => a > b ? a : b);
    final minLongitude = longitudes.reduce((a, b) => a < b ? a : b);
    final maxLongitude = longitudes.reduce((a, b) => a > b ? a : b);
    final latitudeRange = maxLatitude - minLatitude;
    final longitudeRange = maxLongitude - minLongitude;

    Offset positionFor(TrackPoint point) {
      final x = longitudeRange == 0
          ? drawingSize.width / 2
          : (point.longitude - minLongitude) /
                longitudeRange *
                drawingSize.width;
      final y = latitudeRange == 0
          ? drawingSize.height / 2
          : drawingSize.height -
                (point.latitude - minLatitude) /
                    latitudeRange *
                    drawingSize.height;

      return Offset(x + padding, y + padding);
    }

    final path = Path()
      ..moveTo(positionFor(points.first).dx, positionFor(points.first).dy);

    for (final point in points.skip(1)) {
      final position = positionFor(point);
      path.lineTo(position.dx, position.dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );

    canvas.drawCircle(positionFor(points.last), 7, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TrackPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.color != color;
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;

    for (var x = 24.0; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    for (var y = 24.0; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => oldDelegate.color != color;
}

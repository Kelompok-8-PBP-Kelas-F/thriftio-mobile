import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';

class EventMap extends StatefulWidget {
  const EventMap({super.key});

  @override
  State<EventMap> createState() => _EventMapState();
}

class _EventMapState extends State<EventMap> {
  int _selectedMarker = 1;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final gridColor = Color.lerp(c.surfaceAlt, c.textSecondary, 0.18)!;

    return AspectRatio(
      aspectRatio: 1.8,
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.border, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: c.shadow,
              offset: const Offset(2, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _MapGridPainter(
                        backgroundColor: c.surfaceAlt,
                        gridColor: gridColor,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: _LocationLabel(
                      backgroundColor: c.surface,
                      foregroundColor: c.textPrimary,
                      borderColor: c.border,
                    ),
                  ),
                  for (var index = 0; index < _markers.length; index++)
                    Positioned(
                      left: constraints.maxWidth * _markers[index].dx - 12,
                      top: constraints.maxHeight * _markers[index].dy - 12,
                      child: _EventMarker(
                        number: index + 1,
                        selected: _selectedMarker == index,
                        onTap: () => setState(() => _selectedMarker = index),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

const _markers = [
  Offset(0.25, 0.52),
  Offset(0.56, 0.67),
  Offset(0.81, 0.42),
];

class _LocationLabel extends StatelessWidget {
  const _LocationLabel({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_rounded, size: 14, color: foregroundColor),
          const SizedBox(width: 4),
          Text(
            'Depok & Jabodetabek',
            style: TextStyle(
              color: foregroundColor,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EventMarker extends StatelessWidget {
  const _EventMarker({
    required this.number,
    required this.selected,
    required this.onTap,
  });

  final int number;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Tooltip(
      message: 'Pilih event $number',
      child: Semantics(
        button: true,
        selected: selected,
        label: 'Lokasi event $number',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? c.hero : c.accent,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.ink, width: 1.2),
              ),
              child: Text(
                '$number',
                style: TextStyle(
                  color: selected ? c.textOnHero : c.textOnAccent,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  const _MapGridPainter({
    required this.backgroundColor,
    required this.gridColor,
  });

  final Color backgroundColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(backgroundColor, BlendMode.src);
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.5;

    for (var division = 1; division <= 2; division++) {
      final x = size.width * division / 3;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    final middleY = size.height / 2;
    canvas.drawLine(Offset(0, middleY), Offset(size.width, middleY), paint);
  }

  @override
  bool shouldRepaint(_MapGridPainter oldDelegate) =>
      backgroundColor != oldDelegate.backgroundColor ||
      gridColor != oldDelegate.gridColor;
}

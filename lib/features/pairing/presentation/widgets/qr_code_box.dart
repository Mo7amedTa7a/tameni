import 'package:flutter/material.dart';
import 'package:qr/qr.dart';
import 'package:tameni/core/theme/app_dimensions.dart';

/// Pure-Dart QR code renderer styled with theme color tokens.
class QrCodeBox extends StatelessWidget {
  const QrCodeBox({
    super.key,
    required this.data,
    this.size = AppDimensions.qrCodeSize,
  });

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qrCode = QrCode.fromData(
      data: data,
      errorCorrectLevel: QrErrorCorrectLevel.M,
    );
    final qrImage = QrImage(qrCode);

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsetsDirectional.all(AppDimensions.spaceMd),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(
          color: theme.colorScheme.outline,
          width: AppDimensions.borderEmphasis,
        ),
      ),
      child: CustomPaint(
        painter: _QrPainter(
          qrImage: qrImage,
          foregroundColor: theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  const _QrPainter({
    required this.qrImage,
    required this.foregroundColor,
  });

  final QrImage qrImage;
  final Color foregroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill;

    final moduleCount = qrImage.moduleCount;
    const quiet = AppDimensions.qrQuietZoneModules;
    final totalModules = moduleCount + quiet * 2;
    final cellSize = size.shortestSide / totalModules;

    for (var row = 0; row < moduleCount; row++) {
      for (var col = 0; col < moduleCount; col++) {
        if (qrImage.isDark(row, col)) {
          final rect = Rect.fromLTWH(
            (col + quiet) * cellSize,
            (row + quiet) * cellSize,
            cellSize,
            cellSize,
          );
          canvas.drawRect(rect, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) {
    return oldDelegate.qrImage != qrImage ||
        oldDelegate.foregroundColor != foregroundColor;
  }
}

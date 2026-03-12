import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/app_theme.dart';

class BarcodeScannerWidget extends StatefulWidget {
  final void Function(String barcode) onDetected;
  final String hint;

  const BarcodeScannerWidget({
    super.key,
    required this.onDetected,
    this.hint = 'Point camera at barcode',
  });

  @override
  State<BarcodeScannerWidget> createState() => _BarcodeScannerWidgetState();
}

class _BarcodeScannerWidgetState extends State<BarcodeScannerWidget> {
  final MobileScannerController _controller = MobileScannerController();
  bool _hasScanned = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_hasScanned) return;
    final barcode = capture.barcodes.firstOrNull?.rawValue;
    if (barcode == null || barcode.isEmpty) return;

    setState(() => _hasScanned = true);
    widget.onDetected(barcode);

    // Re-enable scanning after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _hasScanned = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        MobileScanner(
          controller: _controller,
          onDetect: _onDetect,
        ),
        // Overlay
        Container(
          decoration: const ShapeDecoration(
            shape: _ScannerOverlayShape(),
          ),
        ),
        // Top controls
        Positioned(
          top: 16,
          right: 16,
          child: Row(
            children: [
              IconButton(
                onPressed: () => _controller.toggleTorch(),
                icon: const Icon(Icons.flash_on, color: Colors.white),
                style: IconButton.styleFrom(backgroundColor: Colors.black38),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => _controller.switchCamera(),
                icon: const Icon(Icons.flip_camera_ios, color: Colors.white),
                style: IconButton.styleFrom(backgroundColor: Colors.black38),
              ),
            ],
          ),
        ),
        // Hint text
        Positioned(
          bottom: 80,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _hasScanned ? 'Scanned!' : widget.hint,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ScannerOverlayShape extends ShapeBorder {
  const _ScannerOverlayShape();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => Path();

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()
    ..addRect(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    const cutoutSize = 260.0;
    final cutoutRect = Rect.fromCenter(
      center: rect.center,
      width: cutoutSize,
      height: cutoutSize * 0.6,
    );

    final paint = Paint()..color = Colors.black54;
    final path = Path()
      ..addRect(rect)
      ..addRRect(RRect.fromRectAndRadius(cutoutRect, const Radius.circular(12)))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, paint);

    // Draw corner brackets
    final cornerPaint = Paint()
      ..color = AppTheme.primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    const cornerLen = 24.0;
    final corners = [
      // Top-left
      [
        Offset(cutoutRect.left, cutoutRect.top + cornerLen),
        Offset(cutoutRect.left, cutoutRect.top),
        Offset(cutoutRect.left + cornerLen, cutoutRect.top),
      ],
      // Top-right
      [
        Offset(cutoutRect.right - cornerLen, cutoutRect.top),
        Offset(cutoutRect.right, cutoutRect.top),
        Offset(cutoutRect.right, cutoutRect.top + cornerLen),
      ],
      // Bottom-right
      [
        Offset(cutoutRect.right, cutoutRect.bottom - cornerLen),
        Offset(cutoutRect.right, cutoutRect.bottom),
        Offset(cutoutRect.right - cornerLen, cutoutRect.bottom),
      ],
      // Bottom-left
      [
        Offset(cutoutRect.left + cornerLen, cutoutRect.bottom),
        Offset(cutoutRect.left, cutoutRect.bottom),
        Offset(cutoutRect.left, cutoutRect.bottom - cornerLen),
      ],
    ];

    for (final corner in corners) {
      final path = Path()
        ..moveTo(corner[0].dx, corner[0].dy)
        ..lineTo(corner[1].dx, corner[1].dy)
        ..lineTo(corner[2].dx, corner[2].dy);
      canvas.drawPath(path, cornerPaint);
    }
  }

  @override
  ShapeBorder scale(double t) => this;
}

// Full-screen scanner dialog
class ScannerDialog extends StatelessWidget {
  final String title;
  final void Function(String barcode) onDetected;

  const ScannerDialog({
    super.key,
    required this.title,
    required this.onDetected,
  });

  static Future<String?> show(
    BuildContext context, {
    required String title,
  }) async {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: ScannerDialog(
            title: title,
            onDetected: (barcode) => Navigator.of(ctx).pop(barcode),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: BarcodeScannerWidget(
        onDetected: onDetected,
        hint: 'Align barcode within the frame',
      ),
    );
  }
}

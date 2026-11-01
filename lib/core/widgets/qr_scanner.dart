import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Opens the camera and resolves the first QR code read (null when the user backs out).
typedef QrScan =
    Future<String?> Function(BuildContext context, {required String title, required String hint});

/// Camera QR scanning. Codes stay in memory: they are never logged, stored or shown as text.
abstract final class QrScanner {
  /// Test seam: widget tests replace the camera with a canned value.
  static QrScan scan = camera;

  static Future<String?> camera(
    BuildContext context, {
    required String title,
    required String hint,
  }) => Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (_) => QrScannerPage(title: title, hint: hint),
    ),
  );
}

class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key, required this.title, required this.hint});
  final String title;
  final String hint;

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _detect(BarcodeCapture capture) {
    if (_done) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty) {
        _done = true;
        Navigator.of(context).pop(value);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.title),
      actions: [
        IconButton(
          tooltip: 'Đèn flash',
          onPressed: _controller.toggleTorch,
          icon: const Icon(Icons.flashlight_on_outlined),
        ),
      ],
    ),
    body: Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          controller: _controller,
          onDetect: _detect,
          errorBuilder: (context, error) => _ScannerError(error),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            color: const Color(0xB3000000),
            padding: const EdgeInsets.all(AppSpacing.s4),
            child: SafeArea(
              top: false,
              child: Text(
                widget.hint,
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(color: AppColors.textInverse),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ScannerError extends StatelessWidget {
  const _ScannerError(this.error);
  final MobileScannerException error;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.surface,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Text(
          error.errorCode == MobileScannerErrorCode.permissionDenied
              ? 'Ứng dụng chưa được cấp quyền camera. Hãy cho phép BizConnect dùng camera trong Cài đặt rồi thử lại.'
              : 'Không mở được camera trên thiết bị này. Vui lòng thử lại.',
          textAlign: TextAlign.center,
          style: AppTypography.bodyMedium,
        ),
      ),
    ),
  );
}

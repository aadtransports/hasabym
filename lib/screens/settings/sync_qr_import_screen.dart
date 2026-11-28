import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../services/qr_sync_service.dart';
import '../../theme/app_theme.dart';

class SyncQrImportScreen extends StatefulWidget {
  const SyncQrImportScreen({super.key});

  @override
  State<SyncQrImportScreen> createState() => _SyncQrImportScreenState();
}

class _SyncQrImportScreenState extends State<SyncQrImportScreen> {
  bool _processing = false;

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing) return;
    final code = capture.barcodes.first.rawValue;
    if (code == null) return;

    setState(() => _processing = true);

    try {
      final count = await QrSyncService.importFromQrString(code);
      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Üstünlikli!'),
          content: Text('$count ýazgy ýüklendi.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // закрыть диалог
                Navigator.pop(context, true); // вернуться назад
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _processing = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ýalňyşlyk: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR IMPORT')),
      body: MobileScanner(
        onDetect: _onDetect,
        errorBuilder: (context, error) => Center(
          child: Text(
            'Kamera näsazlygy: $error',
            style: const TextStyle(color: AppColors.expense),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../services/qr_sync_service.dart';
import '../../theme/app_theme.dart';

class SyncQrExportScreen extends StatefulWidget {
  const SyncQrExportScreen({super.key});

  @override
  State<SyncQrExportScreen> createState() => _SyncQrExportScreenState();
}

class _SyncQrExportScreenState extends State<SyncQrExportScreen> {
  String? _qrData;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  Future<void> _generate() async {
    final data = await QrSyncService.exportToQrString();
    if (!mounted) return;
    setState(() {
      _qrData = data;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR EKSPORT')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _qrData == null
          ? const Center(child: Text('Ýalňyşlyk'))
          : Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Beýleki telefonda "QR IMPORT" saýlaň we şu kody skanirläň.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      color: Colors.white,
                      child: QrImageView(
                        data: _qrData!,
                        version: QrVersions.auto,
                        size: 280.0,
                        backgroundColor: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

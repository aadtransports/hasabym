import 'package:flutter/material.dart';

import '../services/backup_service.dart';
import '../services/pin_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'settings/sync_qr_export_screen.dart';
import 'settings/sync_qr_import_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _settings = SettingsService();
  final _pinService = PinService();
  final _usdCtrl = TextEditingController();
  bool _loading = true;
  bool _pinEnabled = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rate = await _settings.getUsdRate();
    final pinOn = await _pinService.isEnabled();
    if (!mounted) return;
    setState(() {
      _usdCtrl.text = rate.toStringAsFixed(0);
      _loading = false;
      _pinEnabled = pinOn;
    });
  }

  @override
  void dispose() {
    _usdCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveRate() async {
    final v = double.tryParse(_usdCtrl.text.replaceAll(',', '.'));
    if (v == null || v <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Dogry kurs giriziň')));
      return;
    }
    await _settings.setUsdRate(v);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Kurs saklandy')));
    Navigator.pop(context, true);
  }

  Future<void> _togglePin(bool enable) async {
    if (enable) {
      final pin = await showDialog<String>(
        context: context,
        builder: (_) => const _PinDialog(title: 'Täze pinkod giriziň (4 sifr)'),
      );
      if (pin == null || pin.length != 4) return;

      final confirm = await showDialog<String>(
        context: context,
        builder: (_) => const _PinDialog(title: 'Pinkody tassyklaň'),
      );
      if (confirm != pin) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Kodlar gabat gelmedi')));
        }
        return;
      }
      await _pinService.setPin(pin);
      if (!mounted) return;
      setState(() => _pinEnabled = true);
    } else {
      await _pinService.clearPin();
      if (!mounted) return;
      setState(() => _pinEnabled = false);
    }
  }

  Future<void> _changePin() async {
    final old = await showDialog<String>(
      context: context,
      builder: (_) => const _PinDialog(title: 'Köne pinkody giriziň'),
    );
    if (old == null) return;
    final saved = await _pinService.getPin();
    if (old != saved) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Nädogry kod')));
      }
      return;
    }
    final pin = await showDialog<String>(
      context: context,
      builder: (_) => const _PinDialog(title: 'Täze pinkod giriziň (4 sifr)'),
    );
    if (pin == null || pin.length != 4) return;
    await _pinService.setPin(pin);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pinkod üýtgedildi')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SAZLAMALAR')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const _SectionLabel('Dollar - Manat kursy'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '1 USD näçe TMT?',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Bu kurs Balans we statistika hasaplamalarynda ulanylýar.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _usdCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Kurs (TMT)',
                          prefixIcon: Icon(Icons.attach_money),
                          suffixText: 'TMT',
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _saveRate,
                          child: const Text('SAKLAMAK'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const _SectionLabel('Parol goýmak'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.lock_outline, color: AppColors.gold),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Pinkod',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          Switch(
                            value: _pinEnabled,
                            activeThumbColor: AppColors.gold,
                            onChanged: _togglePin,
                          ),
                        ],
                      ),
                      if (_pinEnabled) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.password),
                            label: const Text('Kody üýtgetmek'),
                            onPressed: _changePin,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.gold,
                              side: const BorderSide(color: AppColors.gold),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const _SectionLabel('Başga telefona göçürmek (QR)'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.qr_code),
                              label: const Text('Eksport'),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const SyncQrExportScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.qr_code_scanner),
                              label: const Text('Import'),
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const SyncQrImportScreen(),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.gold,
                                side: const BorderSide(color: AppColors.gold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const _SectionLabel('Baza maglumatlar'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Maglumatlary başga telefony geçirmek üçin JSON faýl dörediň.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.upload),
                          label: const Text('EKSPORT'),
                          onPressed: () async {
                            try {
                              await BackupService.exportAndShare();
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Ýalňyşlyk: $e')),
                                );
                              }
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.download),
                          label: const Text('IMPORT'),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                backgroundColor: AppColors.surface,
                                title: const Text('Import?'),
                                content: const Text(
                                  'Ähli häzirki maglumatlar pozular we faýldan täzelenir. Dowam etmelimi?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text('Ýok'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: const Text('Hawa'),
                                  ),
                                ],
                              ),
                            );
                            if (ok != true) return;
                            try {
                              final count =
                                  await BackupService.importFromFile();
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('$count ýazgy ýüklendi'),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Ýalňyşlyk: $e')),
                                );
                              }
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.gold,
                            side: const BorderSide(color: AppColors.gold),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    '2026 © AGALY',
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.7),
                      fontSize: 12,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
        letterSpacing: 1,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Безопасный диалог для ввода пин-кода.
/// Управляет контроллером сам и корректно очищает его при закрытии.
class _PinDialog extends StatefulWidget {
  final String title;
  const _PinDialog({required this.title});

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        keyboardType: TextInputType.number,
        obscureText: true,
        maxLength: 4,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Pinkod'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Ýok'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _ctrl.text),
          child: const Text('OK'),
        ),
      ],
    );
  }
}

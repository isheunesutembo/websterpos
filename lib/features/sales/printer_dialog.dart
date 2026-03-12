import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/sale_model.dart';
import '../../data/models/user_model.dart';
import '../../services/printer_service.dart';
import '../auth/viewmodel/auth_viewmodel.dart';

class PrintReceiptButton extends ConsumerWidget {
  final SaleModel sale;

  const PrintReceiptButton({super.key, required this.sale});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final business = ref.watch(currentBusinessProvider).valueOrNull;

    return OutlinedButton.icon(
      onPressed: () => _showPrinterSheet(context, business),
      icon: const Icon(Icons.print_outlined),
      label: const Text('Print Receipt'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 48),
      ),
    );
  }

  void _showPrinterSheet(BuildContext context, Business? business) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _PrinterSheet(
        sale: sale,
        businessName: business?.name ?? 'MediaPOS',
        currency: business?.currency ?? 'USD',
      ),
    );
  }
}

class _PrinterSheet extends StatefulWidget {
  final SaleModel sale;
  final String businessName;
  final String currency;

  const _PrinterSheet({
    required this.sale,
    required this.businessName,
    required this.currency,
  });

  @override
  State<_PrinterSheet> createState() => _PrinterSheetState();
}

class _PrinterSheetState extends State<_PrinterSheet> {
  final _printer = PrinterService();
  List<BluetoothInfo> _devices = [];
  bool _loadingDevices = true;
  String? _connectedMac;
  bool _printing = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Future<void> _loadDevices() async {
    setState(() => _loadingDevices = true);
    try {
      final devices = await _printer.getPairedDevices();
      if (mounted) setState(() => _devices = devices);
    } catch (e) {
      if (mounted) setState(() => _status = 'Could not load devices: $e');
    } finally {
      if (mounted) setState(() => _loadingDevices = false);
    }
  }

  Future<void> _connectAndPrint(BluetoothInfo device) async {
    setState(() {
      _printing = true;
      _status = 'Connecting to ${device.name}...';
    });

    try {
      final connected = await _printer.connect(device.macAdress);
      if (!connected) {
        setState(() => _status = 'Failed to connect to ${device.name}');
        return;
      }

      setState(() {
        _connectedMac = device.macAdress;
        _status = 'Printing...';
      });

      final success = await _printer.printReceipt(
        businessName: widget.businessName,
        sale: widget.sale,
        currency: widget.currency,
      );

      await _printer.disconnect();

      setState(() {
        _connectedMac = null;
        _status = success ? 'Receipt printed!' : 'Print failed. Try again.';
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: 16,
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.print, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Text('Select Printer',
                  style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadingDevices ? null : _loadDevices,
                tooltip: 'Refresh',
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Make sure your printer is paired in Bluetooth settings.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
          const SizedBox(height: 12),

          if (_status != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: _status!.contains('printed')
                    ? AppTheme.successColor.withValues(alpha: 0.1)
                    : _status!.contains('failed') || _status!.contains('Error')
                        ? AppTheme.errorColor.withValues(alpha: 0.1)
                        : AppTheme.primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    _status!.contains('printed')
                        ? Icons.check_circle_outline
                        : _status!.contains('failed') ||
                                _status!.contains('Error')
                            ? Icons.error_outline
                            : Icons.info_outline,
                    size: 16,
                    color: _status!.contains('printed')
                        ? AppTheme.successColor
                        : _status!.contains('failed') ||
                                _status!.contains('Error')
                            ? AppTheme.errorColor
                            : AppTheme.primaryColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_status!, style: const TextStyle(fontSize: 13))),
                ],
              ),
            ),

          if (_loadingDevices)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_devices.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.bluetooth_disabled,
                        size: 48, color: Colors.grey.shade400),
                    const SizedBox(height: 12),
                    const Text('No paired printers found.'),
                    const SizedBox(height: 4),
                    Text(
                      'Pair your printer in iOS Settings → Bluetooth first.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _devices.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final device = _devices[i];
                final isConnecting =
                    _printing && _connectedMac == device.macAdress;
                return ListTile(
                  leading: const Icon(Icons.print, color: AppTheme.primaryColor),
                  title: Text(device.name,
                      style: const TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: Text(device.macAdress,
                      style: const TextStyle(fontSize: 12)),
                  trailing: isConnecting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: _printing ? null : () => _connectAndPrint(device),
                );
              },
            ),
        ],
      ),
    );
  }
}

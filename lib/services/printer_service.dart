import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../data/models/sale_model.dart';

class PrinterService {
  static const int _lineWidth = 32; // 58mm printer = 32 chars per line

  // ── Device management ──────────────────────────────────────────────────────

  Future<List<BluetoothInfo>> getPairedDevices() async {
    return await PrintBluetoothThermal.pairedBluetooths;
  }

  Future<bool> connect(String macAddress) async {
    return await PrintBluetoothThermal.connect(
        macPrinterAddress: macAddress);
  }

  Future<bool> get isConnected => PrintBluetoothThermal.connectionStatus;

  Future<void> disconnect() async {
    await PrintBluetoothThermal.disconnect;
  }

  // ── Receipt printing ───────────────────────────────────────────────────────

  Future<bool> printReceipt({
    required String businessName,
    required SaleModel sale,
    required String currency,
  }) async {
    final bytes = _buildReceipt(
      businessName: businessName,
      sale: sale,
      currency: currency,
    );
    return await PrintBluetoothThermal.writeBytes(bytes);
  }

  // ── ESC/POS byte builder ───────────────────────────────────────────────────

  Uint8List _buildReceipt({
    required String businessName,
    required SaleModel sale,
    required String currency,
  }) {
    final fmt = NumberFormat.currency(symbol: '$currency ', decimalDigits: 2);
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');
    final buf = BytesBuilder();

    // Init printer
    buf.add([0x1B, 0x40]);

    // Header
    _addCenter(buf);
    _addBold(buf, on: true);
    _addDoubleSizeText(buf);
    _addText(buf, businessName);
    _addBold(buf, on: false);
    _addNormalSize(buf);
    _addLeft(buf);
    _addNewline(buf);

    // Date & cashier
    _addCenter(buf);
    _addText(buf, dateFmt.format(sale.createdAt));
    _addNewline(buf);
    if (sale.cashierName != null) {
      _addText(buf, 'Cashier: ${sale.cashierName}');
      _addNewline(buf);
    }
    _addText(buf, 'Payment: ${sale.paymentMethod.toUpperCase()}');
    _addNewline(buf);
    _addLeft(buf);

    _addDivider(buf);

    // Items
    for (final item in sale.items) {
      // Product name (truncated if long)
      final name = item.productName.length > _lineWidth
          ? '${item.productName.substring(0, _lineWidth - 3)}...'
          : item.productName;
      _addText(buf, name);
      _addNewline(buf);

      // Qty x price = subtotal (right-aligned)
      final qtyPrice =
          '  ${item.quantity}x ${fmt.format(item.unitPrice)}';
      final subtotalStr = fmt.format(item.subtotal);
      _addTwoColumns(buf, qtyPrice, subtotalStr);

      if (item.discount > 0) {
        _addTwoColumns(
            buf, '  Discount', '- ${fmt.format(item.discount)}');
      }
    }

    _addDivider(buf);

    // Totals
    _addTwoColumns(buf, 'Subtotal', fmt.format(sale.subtotal));
    if (sale.discount > 0) {
      _addTwoColumns(buf, 'Discount', '- ${fmt.format(sale.discount)}');
    }
    _addDivider(buf);
    _addBold(buf, on: true);
    _addTwoColumns(buf, 'TOTAL', fmt.format(sale.total));
    _addBold(buf, on: false);
    _addDivider(buf);

    // Footer
    _addCenter(buf);
    _addNewline(buf);
    _addText(buf, 'Thank you!');
    _addNewline(buf);
    _addText(buf, 'Receipt #${sale.id.substring(0, 8).toUpperCase()}');
    _addNewline(buf);
    _addLeft(buf);

    // Feed & cut
    buf.add([0x1B, 0x64, 0x03]); // feed 3 lines
    buf.add([0x1D, 0x56, 0x41, 0x10]); // partial cut

    return buf.toBytes();
  }

  // ── ESC/POS helpers ────────────────────────────────────────────────────────

  void _addText(BytesBuilder buf, String text) {
    buf.add(text.codeUnits);
  }

  void _addNewline(BytesBuilder buf) {
    buf.add([0x0A]);
  }

  void _addCenter(BytesBuilder buf) {
    buf.add([0x1B, 0x61, 0x01]);
  }

  void _addLeft(BytesBuilder buf) {
    buf.add([0x1B, 0x61, 0x00]);
  }

  void _addBold(BytesBuilder buf, {required bool on}) {
    buf.add([0x1B, 0x45, on ? 0x01 : 0x00]);
  }

  void _addDoubleSizeText(BytesBuilder buf) {
    buf.add([0x1B, 0x21, 0x30]); // double width + height
  }

  void _addNormalSize(BytesBuilder buf) {
    buf.add([0x1B, 0x21, 0x00]);
  }

  void _addDivider(BytesBuilder buf) {
    _addText(buf, '-' * _lineWidth);
    _addNewline(buf);
  }

  void _addTwoColumns(BytesBuilder buf, String left, String right) {
    final gap = _lineWidth - left.length - right.length;
    if (gap <= 0) {
      _addText(buf, '$left $right');
    } else {
      _addText(buf, '$left${' ' * gap}$right');
    }
    _addNewline(buf);
  }
}

final printerServiceProvider = PrinterService();

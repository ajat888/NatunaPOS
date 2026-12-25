import 'dart:io';
import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:intl/intl.dart'; // <-- TAMBAHAN
import 'package:image/image.dart' as img; // <-- TAMBAHAN
import 'package:permission_handler/permission_handler.dart';
import '../models/daily_closing.dart';
import '../models/transaction.dart';
import '../core/auto_discount_math.dart';
import 'app_settings.dart';

part 'printer_receipt.dart'; // Pastikan file ini ada di folder yang sama
part 'printer_closing_receipt.dart';

class PrinterService {
  PrinterService._();
  static final PrinterService instance = PrinterService._();

  Future<bool> get isConnected => PrintBluetoothThermal.connectionStatus
      .timeout(const Duration(seconds: 8), onTimeout: () => false);

  Future<bool> ensureBluetoothPermission() async {
    if (!Platform.isAndroid) return true;
    final connect = await Permission.bluetoothConnect.status;
    final scan = await Permission.bluetoothScan.status;
    if (connect.isGranted && scan.isGranted) return true;
    final results = await [
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
    ].request();
    return results.values.every((s) => s.isGranted);
  }

  Future<List<BluetoothInfo>> getBondedDevices() async {
    await ensureBluetoothPermission();
    return await PrintBluetoothThermal.pairedBluetooths;
  }

  Future<bool> connect(String macAddress) async {
    try {
      return await PrintBluetoothThermal.connect(macPrinterAddress: macAddress)
          .timeout(const Duration(seconds: 8), onTimeout: () {
        debugPrint('Connect Bluetooth timeout');
        return false;
      });
    } catch (e) {
      debugPrint('Connect Bluetooth failed: $e');
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      await PrintBluetoothThermal.disconnect;
    } catch (e) {
      debugPrint('Disconnect Bluetooth failed: $e');
    }
  }

Future<bool> printReceipt(Transaction tx) {
  return _printBytesOf((generator) => _generateReceiptBytes(tx, generator));
}

  Future<bool> _printBytesOf(
      Future<List<int>> Function(Generator generator) build) async {
  try {
    if (!await ensureBluetoothPermission()) {
      debugPrint('Print failed: Bluetooth permission denied');
      return false;
    }
    final bool isBluetoothOn = await PrintBluetoothThermal.bluetoothEnabled
        .timeout(const Duration(seconds: 8), onTimeout: () => false);
    if (!isBluetoothOn) {
      debugPrint('Print failed: Bluetooth is disabled');
      return false;
    }

    final isConn = await isConnected;
    if (!isConn) {
      final mac = AppSettings.instance.printerMac.value;
      if (mac != null && mac.isNotEmpty) {
        final success = await connect(mac);
        if (!success) {
          debugPrint('Print failed: Could not connect to printer');
          return false;
        }
      } else {
        debugPrint('Print failed: No printer MAC address saved');
        return false;
      }
    }

    final profile = await CapabilityProfile.load()
        .timeout(const Duration(seconds: 8));
    final generator = Generator(PaperSize.mm58, profile);
    final bytes = await build(generator);

    if (Platform.isAndroid) {
      final res = await PrintBluetoothThermal.writeBytes(bytes)
          .timeout(const Duration(seconds: 10), onTimeout: () {
        debugPrint('Print failed: Timeout while writing bytes');
        return false;
      });
      return res;
    }
    return false;
  } catch (e) {
    debugPrint('Print receipt failed: $e');
    try {
      await PrintBluetoothThermal.disconnect;
    } catch (_) {}
    return false;
  }
}

  Future<bool> printTest() async {
    final now = DateTime.now();
    final dummyTx = Transaction(
      id: 9999,
      total: 35000,
      subtotal: 35000,
      billDiscount: 0,
      discountType: 'nominal',
      discountValue: 0,
      taxRate: 0,
      taxAmount: 0,
      createdAt: now,
      isSynced: true,
      items: [
        TransactionItem(
          id: 1,
          transactionId: 9999,
          productId: 1,
          productName: 'Ayam Bakar Lalapan',
          price: 35000,
          hpp: 15000,
          qty: 1,
        )
      ],
      cashReceived: 50000,
      changeAmount: 15000,
      tableNumber: 'M-08',
      orderType: 'dine_in',
    );
    return printReceipt(dummyTx);
  }
}
// lib/services/printer_receipt.dart
part of 'printer_service.dart';

extension _ReceiptGenerator on PrinterService {
  Future<List<int>> _generateReceiptBytes(
      Transaction tx, Generator generator) async {
    final settings = AppSettings.instance;
    final List<int> bytes = [];

    bytes.addAll(generator.reset());

    if (tx.isVoided) {
      bytes.addAll(generator.text(
        '*** VOID ***',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      ));
      if (tx.voidReason != null && tx.voidReason!.isNotEmpty) {
        bytes.addAll(generator.text(
          'Alasan: ${tx.voidReason}',
          styles: const PosStyles(align: PosAlign.center),
        ));
      }
      bytes.addAll(generator.feed(1));
    }

    final logoPath = settings.logoPath.value;
if (logoPath != null && File(logoPath).existsSync()) {
  try {
    final imageBytes = File(logoPath).readAsBytesSync();
    final rawImage = img.decodeImage(imageBytes);
    
    if (rawImage != null) {
      // 1. Resize gambar agar pas di kertas thermal
final resized = img.copyResize(rawImage, width: 240);
      
      // 2. Buat kanvas putih murni (RGB, tanpa alpha)
      final whiteBg = img.Image(
        width: resized.width, 
        height: resized.height, 
        numChannels: 3,
      );
      img.fill(whiteBg, color: img.ColorRgb8(255, 255, 255));
      
      // 3. Tempelkan gambar logo ke kanvas putih
      // Ini akan mengubah area transparan menjadi putih
      final flattened = img.compositeImage(whiteBg, resized);
      
      // 4. Konversi ke Grayscale (Hitam-Putih)
      final grayscale = img.grayscale(flattened);
      
      // 5. Kirim ke printer
        bytes.addAll(generator.imageRaster(
    grayscale,
    align: PosAlign.center,
  ));
} else {
      debugPrint('Render logo gagal: Format gambar tidak didukung');
    }
  } catch (e) {
    debugPrint('Render logo gagal: $e');
  }
}

    bytes.addAll(generator.text(
  settings.storeName.value.toUpperCase(),
  styles: const PosStyles(
    align: PosAlign.center,
    bold: true,
    height: PosTextSize.size2,
    width: PosTextSize.size2,
  ),
));

    if (settings.storeSubtitle.value.isNotEmpty) {
      bytes.addAll(generator.text(
        settings.storeSubtitle.value,
        styles: const PosStyles(align: PosAlign.center, bold: false),
      ));
    }

    if (settings.storeAddress.value.isNotEmpty) {
      bytes.addAll(generator.text(
        settings.storeAddress.value,
        styles: const PosStyles(align: PosAlign.center),
      ));
    }

    if (settings.storePhone.value.isNotEmpty) {
      bytes.addAll(generator.text(
        'Telp: ${settings.storePhone.value}',
        styles: const PosStyles(align: PosAlign.center),
      ));
    }

    bytes.addAll(generator.hr());

    final dateFmt = DateFormat('yyyyMMdd').format(tx.createdAt);
    final timeFmt = DateFormat('dd/MM/yy HH:mm').format(tx.createdAt);
    final idDigits = tx.id.abs().toString();
    final seq = idDigits.length > 4
        ? idDigits.substring(idDigits.length - 4)
        : idDigits.padLeft(4, '0');
    final noNota = tx.notaNo ?? 'NTN-$dateFmt-$seq';
    final table = tx.tableNumber ?? '-';

    bytes.addAll(generator.row([
      PosColumn(text: 'No. Nota', width: 4),
      PosColumn(text: ': $noNota', width: 8),
    ]));
    bytes.addAll(generator.row([
      PosColumn(text: 'Meja', width: 4),
      PosColumn(text: ': $table', width: 8),
    ]));

    if (tx.parentOrderKey != null) {
      String splitLabel = tx.parentOrderKey!;
      if (splitLabel.startsWith('M-')) {
        final n = int.tryParse(splitLabel.substring(2));
        if (n != null) splitLabel = 'Meja $n';
      }
      bytes.addAll(generator.row([
        PosColumn(text: 'Split', width: 4),
        PosColumn(text: ': $splitLabel', width: 8),
      ]));
    }

    bytes.addAll(generator.row([
      PosColumn(text: 'Waktu', width: 4),
      PosColumn(text: ': $timeFmt', width: 8),
    ]));

    bytes.addAll(generator.hr());

    for (final item in tx.items) {
      bytes.addAll(
          generator.text(item.productName, styles: const PosStyles(bold: true)));
      final sub = NumberFormat.decimalPattern('id').format(item.subtotal);
      final prc = NumberFormat.decimalPattern('id').format(item.price);
      bytes.addAll(generator.row([
        PosColumn(text: '${item.qty} x Rp $prc', width: 6),
        PosColumn(
            text: 'Rp $sub',
            width: 6,
            styles: const PosStyles(align: PosAlign.right)),
      ]));
    }

    bytes.addAll(generator.hr());

    final fmt = NumberFormat.decimalPattern('id');
    bytes.addAll(generator.row([
      PosColumn(
          text: 'Subtotal', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
          text: 'Rp ${fmt.format(tx.subtotal)}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right)),
    ]));

    if (tx.billDiscount > 0) {
      bytes.addAll(generator.row([
        PosColumn(
            text: 'Diskon', width: 6, styles: const PosStyles(bold: true)),
        PosColumn(
            text: '-Rp ${fmt.format(tx.billDiscount)}',
            width: 6,
            styles: const PosStyles(align: PosAlign.right)),
      ]));
    }

    if (tx.taxAmount > 0) {
      bytes.addAll(generator.row([
        PosColumn(
            text: 'PPN ${tx.taxRate}%',
            width: 6,
            styles: const PosStyles(bold: true)),
        PosColumn(
            text: 'Rp ${fmt.format(tx.taxAmount)}',
            width: 6,
            styles: const PosStyles(align: PosAlign.right)),
      ]));
    }

    for (final ad in AutoDiscountMath.decodeDetail(tx.autoDiscountName)) {
      bytes.addAll(generator.row([
        PosColumn(
            text: 'Diskon ${ad.title}',
            width: 6,
            styles: const PosStyles(bold: true)),
        PosColumn(
            text: '-Rp ${fmt.format(ad.amount)}',
            width: 6,
            styles: const PosStyles(align: PosAlign.right)),
      ]));
    }

    bytes.addAll(generator.row([
      PosColumn(text: 'TOTAL', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
          text: 'Rp ${fmt.format(tx.total)}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right, bold: true)),
    ]));

    bytes.addAll(generator.row([
      PosColumn(text: 'BAYAR', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
          text: 'Rp ${fmt.format(tx.cashReceived)}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right)),
    ]));

    bytes.addAll(generator.row([
      PosColumn(
          text: 'KEMBALI', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
          text: 'Rp ${fmt.format(tx.changeAmount)}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right)),
    ]));

    bytes.addAll(generator.hr());

    if (settings.receiptFooter.value.isNotEmpty) {
  bytes.addAll(generator.text(
    settings.receiptFooter.value,
    styles: const PosStyles(align: PosAlign.center),
  ));
}

bytes.addAll(generator.feed(1));
bytes.addAll(generator.cut());

    return bytes;
  }
}
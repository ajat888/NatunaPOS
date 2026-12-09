import '../models/daily_closing.dart';

/// Angka closing yang dipakai bersama oleh struk 58 mm dan PDF arsip.
/// Semua dihitung dari DailyClosing dan target biaya tetap harian.
class ClosingFigures {
  final DailyClosing c;
  final int? target;

  const ClosingFigures(this.c, this.target);

  /// Uang masuk dikurangi modal bahan (sama dengan Laba Kotor di layar Closing).
  int get sisaBahan => c.totalSales - c.totalHpp;

  /// Sisa setelah bahan dikurangi belanja dan biaya lain.
  int get sisaUang => sisaBahan - c.totalExpenses;

  /// Sisa uang dikurangi target biaya tetap. Null jika target belum diisi.
  int? get hasil {
    final t = target;
    return t == null ? null : sisaUang - t;
  }

  /// Nilai positif kekurangan biaya tetap. Null jika tidak ada kekurangan.
  int? get kekurangan {
    final h = hasil;
    return (h != null && h < 0) ? -h : null;
  }

  /// Perkiraan uang masuk tambahan hari itu dengan margin yang sama.
  /// Rumus sama dengan Beranda (dashboard_target_card.dart).
  int? get tambahanUangMasuk {
    final k = kekurangan;
    if (k == null || c.totalSales <= 0) return null;
    final rasio = sisaBahan / c.totalSales;
    if (rasio <= 0) return null;
    return (k / rasio).round();
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:natunapos/core/sync_error_classifier.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

PostgrestException _e(String code) =>
    PostgrestException(message: 'test', code: code);

void main() {
  group('isPermanentSyncRejection', () {
    test('unique violation dan data tidak valid dianggap permanen', () {
      expect(isPermanentSyncRejection(_e('23505')), isTrue);
      expect(isPermanentSyncRejection(_e('22P02')), isTrue);
    });

    test('FK dan kesalahan skema/RLS tidak permanen (dicoba ulang)', () {
      expect(isPermanentSyncRejection(_e('23503')), isFalse);
      expect(isPermanentSyncRejection(_e('42703')), isFalse);
      expect(isPermanentSyncRejection(_e('42501')), isFalse);
    });

    test('error non-Postgrest (jaringan) tidak permanen', () {
      expect(isPermanentSyncRejection(Exception('socket')), isFalse);
    });
  });
}

import 'package:dompet_sync/app/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.email', () {
    test('menolak email kosong dan format salah', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('dimas@'), isNotNull);
      expect(Validators.email('dimas.com'), isNotNull);
    });

    test('menerima email valid', () {
      expect(Validators.email('dimas@untirta.ac.id'), isNull);
    });
  });

  group('Validators.password', () {
    test('minimal 6 karakter', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('konfirmasi harus sama', () {
      expect(Validators.confirmPassword('abcdef', 'abcdeg'), isNotNull);
      expect(Validators.confirmPassword('abcdef', 'abcdef'), isNull);
    });
  });

  group('Validators.amount', () {
    test('menerima format ribuan dengan titik', () {
      expect(Validators.amount('65.000'), isNull);
    });

    test('menolak nol dan kosong', () {
      expect(Validators.amount('0'), isNotNull);
      expect(Validators.amount(''), isNotNull);
    });
  });
}

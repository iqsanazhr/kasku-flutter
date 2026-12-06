import 'package:flutter_test/flutter_test.dart';
import 'package:kasku_flutter/core/utils/validators.dart';

void main() {
  group('Validators Unit Tests', () {
    test('email menolak kosong & format tidak valid, menerima email valid', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('bukan-email'), isNotNull);
      expect(Validators.email('andi@mhs.unsoed.ac.id'), isNull);
    });

    test('password menolak < 6 karakter, menerima >= 6 karakter', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('confirmPassword mendeteksi ketidakcocokan', () {
      expect(Validators.confirmPassword('', '123456'), isNotNull);
      expect(Validators.confirmPassword('654321', '123456'), isNotNull);
      expect(Validators.confirmPassword('123456', '123456'), isNull);
    });

    test('requiredText memvalidasi panjang minimal', () {
      expect(Validators.requiredText('   ', fieldName: 'Nama'), isNotNull);
      expect(Validators.requiredText('A', fieldName: 'Nama', minLength: 2), isNotNull);
      expect(Validators.requiredText('Iqsan', fieldName: 'Nama', minLength: 2), isNull);
    });

    test('positiveAmount memvalidasi nominal uang Indonesia dan angka negatif/nol', () {
      expect(Validators.positiveAmount(''), isNotNull);
      expect(Validators.positiveAmount('0'), isNotNull);
      expect(Validators.positiveAmount('0', allowZero: true), isNull);
      expect(Validators.positiveAmount('38.000'), isNull);
      expect(Validators.parseAmount('1.250.000'), 1250000.0);
    });
  });
}

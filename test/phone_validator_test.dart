import 'package:flutter_test/flutter_test.dart';
import 'package:studiopass/core/utils/phone_validator.dart';

void main() {
  group('PhoneValidator Tests', () {
    // 1. Bangladesh (+880, BD)
    test('Bangladesh (BD, +880) validation', () {
      // Valid with leading 0
      final r1 = PhoneValidator.validatePhoneNumber('01712345678', iso: 'BD', dialCode: '+880');
      expect(r1.isValid, isTrue);
      expect(r1.cleanNational, '1712345678');
      expect(r1.fullPhone, '+8801712345678');

      // Valid without leading 0
      final r2 = PhoneValidator.validatePhoneNumber('1812345678', iso: 'BD', dialCode: '+880');
      expect(r2.isValid, isTrue);
      expect(r2.fullPhone, '+8801812345678');

      // Pasted full number with dial code
      final r3 = PhoneValidator.validatePhoneNumber('+8801712345678', iso: 'BD', dialCode: '+880');
      expect(r3.isValid, isTrue);
      expect(r3.fullPhone, '+8801712345678');

      // Pasted full number with dial code and trunk 0
      final r4 = PhoneValidator.validatePhoneNumber('+880 017 1234 5678', iso: 'BD', dialCode: '+880');
      expect(r4.isValid, isTrue);
      expect(r4.fullPhone, '+8801712345678');

      // Invalid length (too short)
      final r5 = PhoneValidator.validatePhoneNumber('0171234', iso: 'BD', dialCode: '+880');
      expect(r5.isValid, isFalse);

      // Invalid length (too long)
      final r6 = PhoneValidator.validatePhoneNumber('0171234567899', iso: 'BD', dialCode: '+880');
      expect(r6.isValid, isFalse);

      // Invalid prefix (02...)
      final r7 = PhoneValidator.validatePhoneNumber('0212345678', iso: 'BD', dialCode: '+880');
      expect(r7.isValid, isFalse);
    });

    // 2. Kenya (+254, KE)
    test('Kenya (KE, +254) validation', () {
      final r1 = PhoneValidator.validatePhoneNumber('0712345678', iso: 'KE');
      expect(r1.isValid, isTrue);
      expect(r1.fullPhone, '+254712345678');

      final r2 = PhoneValidator.validatePhoneNumber('0110123456', iso: 'KE');
      expect(r2.isValid, isTrue);
      expect(r2.fullPhone, '+254110123456');

      final r3 = PhoneValidator.validatePhoneNumber('+254 712 345 678', dialCode: '+254');
      expect(r3.isValid, isTrue);
      expect(r3.fullPhone, '+254712345678');

      final r4 = PhoneValidator.validatePhoneNumber('0812345678', iso: 'KE');
      expect(r4.isValid, isFalse);
    });

    // 3. Uganda (+256, UG)
    test('Uganda (UG, +256) validation', () {
      final r1 = PhoneValidator.validatePhoneNumber('0771234567', iso: 'UG');
      expect(r1.isValid, isTrue);
      expect(r1.fullPhone, '+256771234567');

      final r2 = PhoneValidator.validatePhoneNumber('701234567', iso: 'UG');
      expect(r2.isValid, isTrue);
      expect(r2.fullPhone, '+256701234567');
    });

    // 4. Nigeria (+234, NG)
    test('Nigeria (NG, +234) validation', () {
      final r1 = PhoneValidator.validatePhoneNumber('08012345678', iso: 'NG');
      expect(r1.isValid, isTrue);
      expect(r1.fullPhone, '+2348012345678');

      final r2 = PhoneValidator.validatePhoneNumber('+234 901 234 5678', dialCode: '+234');
      expect(r2.isValid, isTrue);
      expect(r2.fullPhone, '+2349012345678');
    });

    // 5. Ghana (+233, GH)
    test('Ghana (GH, +233) validation', () {
      final r1 = PhoneValidator.validatePhoneNumber('0241234567', iso: 'GH');
      expect(r1.isValid, isTrue);
      expect(r1.fullPhone, '+233241234567');

      final r2 = PhoneValidator.validatePhoneNumber('0541234567', iso: 'GH');
      expect(r2.isValid, isTrue);
      expect(r2.fullPhone, '+233541234567');
    });

    // 6. Fallback Unlisted Country
    test('Fallback Country validation', () {
      final f1 = PhoneValidator.validatePhoneNumber('1234567890', dialCode: '+33');
      expect(f1.isValid, isTrue);
      expect(f1.fullPhone, '+331234567890');

      final f2 = PhoneValidator.validatePhoneNumber('+33 1234567890', dialCode: '+33');
      expect(f2.isValid, isTrue);
      expect(f2.fullPhone, '+331234567890');

      final f3 = PhoneValidator.validatePhoneNumber('123', dialCode: '+33');
      expect(f3.isValid, isFalse);
    });
  });
}

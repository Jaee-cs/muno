import 'package:flutter_test/flutter_test.dart';
import 'package:muno/src/features/auth/auth_repository.dart';

void main() {
  group('AuthRepository.normalizeEmail', () {
    test('trims surrounding spaces', () {
      expect(AuthRepository.normalizeEmail('  jay@gmail.com  '), 'jay@gmail.com');
    });

    test('lowercases the address', () {
      expect(AuthRepository.normalizeEmail('Jay@Gmail.COM'), 'jay@gmail.com');
    });

    test('same identity for differently-cased input', () {
      expect(
        AuthRepository.normalizeEmail(' JAY@GMAIL.COM'),
        AuthRepository.normalizeEmail('jay@gmail.com'),
      );
    });
  });
}

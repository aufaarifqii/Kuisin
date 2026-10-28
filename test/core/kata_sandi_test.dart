import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/core/constants/app_strings.dart';
import 'package:kuisin/core/utils/kata_sandi.dart';

void main() {
  test('validasiKataSandi mengikuti aturan Supabase: 8 karakter, huruf kecil, huruf besar & angka', () {
    expect(validasiKataSandi(''), AppStrings.errorRequired);
    expect(validasiKataSandi('ab12'), AppStrings.errorPasswordTooShort);
    expect(validasiKataSandi('rahasiaku'), AppStrings.errorPasswordWeak);
    expect(validasiKataSandi('12345678'), AppStrings.errorPasswordWeak);
    expect(validasiKataSandi('rahasia12'), AppStrings.errorPasswordWeak);
    expect(validasiKataSandi('RAHASIA12'), AppStrings.errorPasswordWeak);
    expect(validasiKataSandi('Rahasia12'), isNull);
  });
}

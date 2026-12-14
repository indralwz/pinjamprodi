import 'package:pinjamprodi/services/api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String resolve(String uri, {bool web = true, String custom = ''}) =>
      resolveApiOrigin(
        isWeb: web,
        platform: TargetPlatform.android,
        appUri: Uri.parse(uri),
        configured: custom,
      );

  test('Hosted web uses the serving origin even in an Android browser', () {
    expect(
      resolve('https://demo.example.org/detail/8'),
      'https://demo.example.org',
    );
  });
  test('Chrome development server uses the local API', () {
    expect(resolve('http://localhost:5173/'), 'http://127.0.0.1:8000');
  });
  test('Android respects an explicit server address', () {
    expect(
      resolve('file:///', web: false, custom: 'https://demo.example.org/'),
      'https://demo.example.org',
    );
  });
  test('Android emulator uses the host loopback alias', () {
    expect(resolve('file:///', web: false), 'http://10.0.2.2:8000');
  });
}

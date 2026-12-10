import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/api/client.dart';

void main() {
  test('default API base is the public API, not localhost', () {
    // Tests never pass --dart-define, so this is the default a forgetful build gets.
    expect(apiBase, 'https://papertok.dev-ahmedhany.workers.dev/v1');
  });
}

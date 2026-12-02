import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/utils/offline/offline_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('persists and removes structured offline data', () async {
    SharedPreferences.setMockInitialValues({});
    const key = 'offline-test';
    const value = {
      'id': 'operation-1',
      'payload': {'status': 'pending'},
    };

    await OfflineStore.write(key, value);
    expect(await OfflineStore.read(key), value);

    await OfflineStore.remove(key);
    expect(await OfflineStore.read(key), isNull);
  });
}

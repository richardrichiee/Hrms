import 'package:dream_team/core/network/app_urls.dart';
import 'package:dream_team/core/storage/local_storage_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('fresh install clears stale secure storage and marks hasRunBefore', () async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({
      LocalStorageService.keyAccessPoint: 'stale_ap',
      LocalStorageService.keyUserData: '{"UserID": 2}',
      LocalStorageService.keyBaseUrl: 'https://stale.example.com/',
    });

    await LocalStorageService.init();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(LocalStorageService.keyHasRunBefore), isTrue);
    expect(await LocalStorageService.getAccessPoint(), isNull);
    expect(await LocalStorageService.getUser(), isNull);
    expect(AppUrls.baseUrl, AppUrls.defaultBaseUrl);
  });

  test('app update with existing prefs preserves secure storage', () async {
    SharedPreferences.setMockInitialValues({
      LocalStorageService.keyIsLoggedIn: true,
    });
    FlutterSecureStorage.setMockInitialValues({
      LocalStorageService.keyAccessPoint: 'live_ap',
      LocalStorageService.keyBaseUrl: 'https://custom.example.com/api/',
    });

    await LocalStorageService.init();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(LocalStorageService.keyHasRunBefore), isTrue);
    expect(await LocalStorageService.getAccessPoint(), 'live_ap');
    expect(AppUrls.baseUrl, 'https://custom.example.com/api/');
  });
}

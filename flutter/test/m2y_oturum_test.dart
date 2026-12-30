// Oturum, kullanıcı çıkış yapana ya da sunucu 401 verene kadar açık kalır.
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/m2y_auth.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sahte_kopru.g.dart';

class _Kopru extends SahteKopru {
  final yerel = <String, String>{};
  bool? kapiKapali;

  @override
  String mainGetLocalOption({required String key, dynamic hint}) =>
      yerel[key] ?? '';

  @override
  Future<void> mainSetLocalOption(
      {required String key, required String value, dynamic hint}) async {
    yerel[key] = value;
  }

  @override
  Future<void> mainM2YSetConnectionGate(
      {required bool closed, dynamic hint}) async {
    kapiKapali = closed;
  }
}

Future<void> _bekle(bool Function() kosul) async {
  for (var i = 0; i < 100 && !kosul(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

void main() {
  test('sunucu hatası oturumu kapatmaz, 401 kapatır', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    var durum = 503;
    var istek = 0;
    SahteKopru.yanit['mainGetHttpStatus'] = (Map<Symbol, dynamic> b) {
      if ((b[#url] as String).endsWith('/api/currentUser')) istek++;
      return '{"status_code":$durum,"headers":{},"body":"{}"}';
    };
    final kopru = _Kopru()
      ..yerel.addAll({
        'access_token': 'belirtec',
        'user_info': '{"name":"ayse@ornek.com"}',
        // Eski sürümden kalan, 7 günü çoktan geçmiş damga artık önemsizdir.
        'm2y-last-auth-ok': '1',
      });
    SahteKopru.yanit['mainGetApiServer'] = 'https://ornek.test';
    platformFFI.ffiBind = kopru;
    for (final kanal in ['window_manager', 'mChannel']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(kanal), (_) async => null);
    }
    await initGlobalFFI();
    final oturum = M2yAuth.instance;
    addTearDown(oturum.dispose);

    await oturum.start();
    await _bekle(() => istek >= 1);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(istek, greaterThanOrEqualTo(1));
    expect(oturum.isReady, isTrue);
    expect(kopru.kapiKapali, isFalse, reason: 'cihaz çevrimiçi kalır');
    expect(kopru.yerel['access_token'], 'belirtec');

    durum = 401;
    await oturum.onLoggedIn();
    await _bekle(() => !oturum.isReady);
    expect(oturum.stage.value, M2yAuthStage.login);
    expect(kopru.kapiKapali, isTrue);
    expect(kopru.yerel['access_token'], isEmpty);
  });
}

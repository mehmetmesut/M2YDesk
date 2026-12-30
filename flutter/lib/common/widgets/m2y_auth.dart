// M2YDesk: zorunlu e-posta + kod oturumu — durum denetleyicisi.
//
// Akış: açılış → (oturum yoksa) giriş ekranı → ana pencere. Oturum, kullanıcı çıkış
// yapana ya da sunucu reddedene (401) kadar açık kalır; bilgisayarın kapanması,
// uzun süre çevrimdışı kalması kapatmaz. Oturum yokken bağlantı kapısı kapalıdır
// (`stop-service`; bkz. `ui_interface::m2y_set_connection_gate`).
// Tasarım: docs/eposta-kod-girisi.md.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:get/get.dart';

enum M2yAuthStage { checking, login, ready }

const kM2yOptLastEmail = 'm2y-last-email';
const kM2yOptAutostart = 'm2y-autostart';
const kM2yKvkkUrl = 'https://desk.mehmetmesut.com/kvkk';

/// Yetkili danışman olabilecek TEK hesap (kullanıcı kararı, sabit; sunucuda m2y-api `M2ySistemSahibiEposta`).
/// İstemcide yalnız görünüm (rozet) için kullanılır; yetki kararı sunucu ve imzalı belirteçtedir.
const kM2ySistemSahibiEposta = 'mehmetmesut@gmail.com';
const kM2yCodeLength = 6;
const _kGirisOnizleme = bool.fromEnvironment('M2Y_GIRIS_ONIZLEME');

final _codeRe = RegExp(r'^[0-9]{6}$');
final _emailRe = RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$');

bool m2yIsCode(String s) => _codeRe.hasMatch(s);

/// E-posta normalizasyonu: kırp + küçük harf.
String m2yNormalizeEmail(String s) => s.trim().toLowerCase();

/// İstemci tarafı biçim denetimi (sunucu ayrıca doğrular; yalnızca ASCII).
bool m2yIsValidEmail(String s) => s.length <= 254 && _emailRe.hasMatch(s);

class M2yAuth {
  M2yAuth._();
  static final M2yAuth instance = M2yAuth._();

  /// Arka planda oturumun yeniden doğrulanma aralığı.
  static const _recheckInterval = Duration(minutes: 30);

  final stage = M2yAuthStage.checking.obs;
  Timer? _timer;
  bool _started = false;

  bool get isReady => stage.value == M2yAuthStage.ready;

  /// Hızlı Destek (yalnızca gelen bağlantı) sürümü mü?
  bool get isQuickSupport => bind.isIncomingOnly();

  /// Ana pencere açılışında bir kez çağrılır.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    // Yalnız yerel ön izleme (ortam değişkeni M2Y_GIRIS_ONIZLEME=1): oturumu silmeden/kapıyı kapatmadan
    // giriş ekranını gösterir. Sürüm derlemesinde (kDebugMode=false) hiçbir etkisi yoktur.
    if (kDebugMode && (_kGirisOnizleme || Platform.environment['M2Y_GIRIS_ONIZLEME'] == '1')) {
      stage.value = M2yAuthStage.login;
      return;
    }
    // Çıkış ya da 401 (UserModel.reset) → giriş ekranı.
    ever<String>(gFFI.userModel.userName, (name) {
      if (name.isEmpty && isReady) unawaited(_toLogin());
    });
    // Kayıtlı oturum hemen açılır; sunucu arka planda denetlenir.
    _open();
    unawaited(_recheckSession());
    _timer = Timer.periodic(_recheckInterval, (_) => _recheckSession());
  }

  /// Yalnız sunucunun açık reddi (401: çıkış yapılmış, silinmiş ya da kapatılmış hesap)
  /// oturumu kapatır; ağ ve sunucu hataları kapatmaz.
  Future<void> _recheckSession() async {
    if (!isReady) return;
    try {
      // 401'de UserModel.reset belirteci siler.
      final status = await gFFI.userModel.m2yVerifySession();
      if (status == 401 && isReady) await _toLogin();
    } catch (e) {
      debugPrint('M2YDesk: oturum yeniden denetlenemedi: $e');
    }
  }

  Future<void> _toLogin() async {
    stage.value = M2yAuthStage.login;
    bind.mainM2YSetConnectionGate(closed: true);
  }

  /// Kod ya da Google ile oturum açıldıktan sonra.
  Future<void> onLoggedIn() async {
    // Üyelik kartındaki ad/e-posta hemen dolsun (yanıtta kullanıcı bilgisi olmayabilir).
    unawaited(gFFI.userModel.m2yVerifySession().catchError((Object e) {
      debugPrint('M2YDesk: kullanıcı bilgisi alınamadı: $e');
      return 0;
    }));
    _open();
  }

  bool _hasToken() => bind.mainGetLocalOption(key: 'access_token').isNotEmpty;

  void _open() {
    if (!_hasToken()) {
      unawaited(_toLogin());
      return;
    }
    bind.mainM2YSetConnectionGate(closed: false);
    stage.value = M2yAuthStage.ready;
  }

  Future<void> logout() async {
    await gFFI.userModel.logOut();
    await _toLogin();
  }

  @visibleForTesting
  void dispose() => _timer?.cancel();
}

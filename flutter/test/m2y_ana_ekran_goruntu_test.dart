// M2YDesk: tam sürüm ana ekranının görüntüsünü PNG olarak üretir (sahte köprüyle; kurulu uygulamaya
// ve hizmete dokunmaz). Çıktı: <depo>/yerel-onizleme/goruntuler/6-ana-ekran-*.png (git'e girmez).
// Önce sahte köprü üretilir:  python araclar/sahte-kopru-uret.py
// Çalıştırma:                 flutter test --no-pub test/m2y_ana_ekran_goruntu_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/m2y_auth.dart';
import 'package:flutter_hbb/common/widgets/m2y_zorunlu_guncelleme.dart';
import 'package:flutter_hbb/desktop/pages/desktop_home_page.dart';
import 'package:flutter_hbb/desktop/pages/desktop_setting_page.dart';
import 'package:flutter_hbb/main.dart' show m2yTextScale;
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import 'sahte_kopru.g.dart';

Future<void> _yaziTipi() async {
  for (final aile in ['Carlito', 'Calibri']) {
    final y = FontLoader(aile)
      ..addFont(rootBundle.load('assets/fonts/carlito/Carlito-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/carlito/Carlito-Bold.ttf'));
    await y.load();
  }
  // Simgeler karelere dönüşmesin: Material simge yazı tipi Flutter SDK'sından yüklenir.
  final sdk = Platform.environment['FLUTTER_ROOT'];
  final simge = File('$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (sdk != null && simge.existsSync()) {
    final y = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(simge.readAsBytesSync().buffer)));
    await y.load();
  }
}

Future<void> _kaydet(WidgetTester tester, GlobalKey key, String ad) async {
  await tester.runAsync(() async {
    final sinir = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image img = await sinir.toImage(pixelRatio: 2);
    final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!;
    final dir = Directory('../yerel-onizleme/goruntuler')..createSync(recursive: true);
    File('${dir.path}/$ad.png').writeAsBytesSync(bytes.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    SahteKopru.yanit.addAll({
      'mainGetAppNameSync': 'M2YDesk',
      'mainGetMyId': '123 456 789',
      'mainGetTemporaryPassword': 'a1b2c3',
      'mainIsInstalled': true,
      'mainIsInstalledDaemon': true,
      'mainGetOptions': '{}',
      // Oturum açık ve sabit parola belirlenmiş: ana ekran doğrudan görünür.
      'mainGetLocalOption': (Map<Symbol, dynamic> b) => switch (b[#key]) {
            'access_token' => 'test-belirteci',
            'user_info' => '{"name":"danisan@ornek.com","email":"danisan@ornek.com"}',
            _ => '',
          },
      'mainGetCommon': (Map<Symbol, dynamic> b) =>
          (b[#key] as String).contains('password-set') ? 'true' : '',
      'mainGetConnectStatus': '{"status_num":1,"key_confirmed":true,"video_conn_count":0}',
      'mainGetLoginDeviceInfo': '{}',
      'mainGetLangs': '[["tr","Türkçe"],["en","English"]]',
      'mainSupportedHwdecodings': '{}',
      'mainSupportedPrivacyModeImpls': '[]',
      'translate': (Map<Symbol, dynamic> b) => b[#name] as String,
    });
    platformFFI.ffiBind = SahteKopru();
    // Eklenti kanalları test ortamında yok: çağrılar boş yanıtlanır.
    for (final kanal in ['window_manager', 'uni_links/events', 'uni_links/messages', 'mChannel']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(kanal), (_) async => null);
    }
    await _yaziTipi();
    await initGlobalFFI();
    // Tekil denetimler burada (gerçek zaman bölgesinde) başlatılır; test içindeki sahte saatte
    // başlarlarsa süreli zamanlayıcıları test bitiminde "bekleyen zamanlayıcı" hatası verir.
    await M2yAuth.instance.start();
    M2yZorunluGuncelleme.instance.start();
  });

  final ekranlar = <String, Widget Function()>{
    '6-ana-ekran': () => const DesktopHomePage(),
    '7-ayarlar': () => DesktopSettingPage(initialTabkey: SettingsTabKey.general),
  };
  for (final ekran in ekranlar.entries)
  for (final koyu in [false, true]) {
    final ad = '${ekran.key}-${koyu ? 'koyu' : 'acik'}';
    testWidgets(ad, (tester) async {
      const genislik = 1000.0, yukseklik = 640.0;
      tester.view.physicalSize = const Size(genislik, yukseklik);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      // Ayarlar sayfası bu durumu ana ekrandan bekler (ana ekran kapanınca siler).
      if (!Get.isRegistered<RxBool>(tag: 'stop-service')) {
        Get.put<RxBool>(false.obs, tag: 'stop-service');
      }
      final key = GlobalKey();
      final tema = koyu ? MyTheme.darkTheme : MyTheme.lightTheme;
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: ChangeNotifierProvider.value(
          value: gFFI.peerTabModel,
          child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: tema.copyWith(textTheme: tema.textTheme.apply(fontFamily: 'Carlito')),
          builder: (context, c) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(m2yTextScale(genislik))),
            child: c!,
          ),
          home: Scaffold(body: ekran.value()),
          ),
        ),
      ));
      await tester.pump(const Duration(seconds: 3));
      await _kaydet(tester, key, ad);
      // Ana ekranın sürekli çalışan zamanlayıcıları kapanana kadar ağacı boşalt.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }
}

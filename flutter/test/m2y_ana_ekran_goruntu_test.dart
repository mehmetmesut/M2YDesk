// M2YDesk: tam sürüm ana ekranının görüntüsünü PNG olarak üretir (sahte köprüyle; kurulu uygulamaya
// ve hizmete dokunmaz). Çıktı: <depo>/yerel-onizleme/goruntuler/6-ana-ekran-*.png (git'e girmez).
// Önce sahte köprü üretilir:  python araclar/sahte-kopru-uret.py
// Çalıştırma:                 flutter test --no-pub test/m2y_ana_ekran_goruntu_test.dart
import 'dart:convert';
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
import 'package:flutter_hbb/desktop/widgets/tabbar_widget.dart';
import 'package:flutter_hbb/main.dart' show kBootArgs, m2yTextScale;
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:flutter_hbb/common/widgets/peers_view.dart' show LoadEvent;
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
    kBootArgs = const [];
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
    Get.put(DesktopTabController(tabType: DesktopTabType.main));
    await initGlobalFFI();
    // Tekil denetimler burada (gerçek zaman bölgesinde) başlatılır; test içindeki sahte saatte
    // başlarlarsa süreli zamanlayıcıları test bitiminde "bekleyen zamanlayıcı" hatası verir.
    await M2yAuth.instance.start();
    M2yZorunluGuncelleme.instance.start();
  });

  final ekranlar = <String, Widget Function()>{
    '6-ana-ekran': () => const DesktopHomePage(),
    '8-hizli-destek-ana': () => const DesktopHomePage(),
    '7-ayarlar': () => DesktopSettingPage(initialTabkey: SettingsTabKey.general),
    '7b-ayarlar-guvenlik': () => DesktopSettingPage(initialTabkey: SettingsTabKey.safety),
    '7c-ayarlar-ag': () => DesktopSettingPage(initialTabkey: SettingsTabKey.network),
    '7d-ayarlar-goruntu': () => DesktopSettingPage(initialTabkey: SettingsTabKey.display),
    '7e-ayarlar-hesap': () => DesktopSettingPage(initialTabkey: SettingsTabKey.account),
    '7f-ayarlar-hakkinda': () => DesktopSettingPage(initialTabkey: SettingsTabKey.about),
  };
  for (final ekran in ekranlar.entries)
  for (final koyu in [false, true]) {
    final ad = '${ekran.key}-${koyu ? 'koyu' : 'acik'}';
    testWidgets(ad, (tester) async {
      // Gerçek açılış penceresinin ölçüsü.
      final qs = ekran.key.startsWith('8-');
      SahteKopru.yanit['isIncomingOnly'] = qs;
      addTearDown(() => SahteKopru.yanit['isIncomingOnly'] = false);
      final genislik = qs ? m2yQsIcerikGenisligi() : kM2yAnaPencere.width;
      final yukseklik = qs ? 330.0 : kM2yAnaPencere.height;
      tester.view.physicalSize = Size(genislik, yukseklik);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      // Ayarlar sayfası bu durumu ana ekrandan bekler (ana ekran kapanınca siler).
      if (!Get.isRegistered<RxBool>(tag: 'stop-service')) {
        Get.put<RxBool>(false.obs, tag: 'stop-service');
      }
      final key = GlobalKey();
      final tema = koyu ? MyTheme.darkTheme : MyTheme.lightTheme;
      // Gerçek (yumuşak) gölgeler çizilsin; test bitmeden eski değere döner.
      debugDisableShadows = false;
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
      // Örnek cihazlar: tablo görünümü boş listeyle değil gerçekçi veriyle denetlenir.
      await platformFFI.tryHandle({
        'name': LoadEvent.recent,
        'peers': jsonEncode([
          for (final (i, c) in const [
            ('Muhasebe-PC', 'Windows', 'ayse'),
            ('MacBook-Tasarim', 'Mac OS', 'mehmet'),
            ('Depo-Terminal', 'Linux', 'depo'),
            ('Resepsiyon', 'Windows', 'onburo'),
            ('Sunucu-01', 'Linux', 'root'),
            ('Galaxy-Tab', 'Android', ''),
          ].indexed)
            {
              'id': '${412300100 + i * 7919}',
              'hostname': c.$1,
              'platform': c.$2,
              'username': c.$3,
              'alias': i == 1 ? 'Tasarım ofisi Mac' : '',
            },
        ]),
      });
      for (final (i, p) in gFFI.recentPeersModel.peers.indexed) {
        p.online = i % 3 != 2;
      }
      // Liste FutureBuilder ile gelir: sonucu çizmek için birkaç kare gerekir.
      for (var k = 0; k < 4; k++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 300));
      }
      await _kaydet(tester, key, ad);
      // Ana ekranın sürekli çalışan zamanlayıcıları kapanana kadar ağacı boşalt.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
      debugDisableShadows = true;
    });
  }
}

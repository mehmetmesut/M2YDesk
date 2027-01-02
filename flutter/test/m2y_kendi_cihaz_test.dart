// M2YDesk: kullanılan cihaz kendi listelerinde görünmez ve kendisine bağlanamaz.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/formatter/id_formatter.dart';
import 'package:flutter_hbb/common/widgets/autocomplete.dart';
import 'package:flutter_hbb/common/widgets/peers_view.dart';
import 'package:flutter_hbb/main.dart' show kBootArgs;
import 'package:flutter_hbb/models/peer_model.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import 'sahte_kopru.g.dart';

const _benim = '123456789';
const _baska = '987654321';

Future<void> _listeyiGoster(WidgetTester tester, List<String> idler) async {
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: gFFI.peerTabModel,
    child: MaterialApp(
      theme: MyTheme.lightTheme,
      home: Scaffold(body: RecentPeersView()),
    ),
  ));
  await platformFFI.tryHandle({
    'name': LoadEvent.recent,
    'peers': jsonEncode([
      for (final id in idler)
        {'id': id, 'hostname': 'pc-$id', 'platform': 'Windows', 'username': ''},
    ]),
  });
  for (var k = 0; k < 4; k++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _kapat(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    kBootArgs = const [];
    SahteKopru.yanit.addAll({
      'mainGetAppNameSync': 'M2YDesk',
      'mainGetMyId': _benim,
      'mainGetOptions': '{}',
      'mainGetConnectStatus': '{"status_num":1,"key_confirmed":true,"video_conn_count":0}',
      'mainGetLoginDeviceInfo': '{}',
      'mainGetLangs': '[["tr","Türkçe"]]',
      'mainSupportedHwdecodings': '{}',
      'mainSupportedPrivacyModeImpls': '[]',
      'mainHandleRelayId': (Map<Symbol, dynamic> b) => b[#id] as String,
      'translate': (Map<Symbol, dynamic> b) => b[#name] as String,
    });
    platformFFI.ffiBind = SahteKopru();
    for (final kanal in ['window_manager', 'mChannel']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(kanal), (_) async => null);
    }
    await initGlobalFFI();
  });

  test('kendi numarası her yazılışta tanınır', () {
    expect(m2yIsOwnId('123 456 789', _benim), isTrue);
    expect(m2yIsOwnId('$_benim/r', '123 456 789'), isTrue);
    expect(m2yIsOwnId('$_benim\\r', _benim), isTrue);
    expect(m2yIsOwnId(_baska, _benim), isFalse);
    expect(m2yIsOwnId('1234567890', _benim), isFalse);
    // Numara henüz bilinmiyorsa hiçbir cihaz gizlenmez.
    expect(m2yIsOwnId('', ''), isFalse);
  });

  test('arama önerilerinde kendi cihazı yoktur', () {
    final peers = mergeAutocompletePeers(
      groupPeers: [
        Peer.fromJson({'id': _benim}),
        Peer.fromJson({'id': _baska}),
      ],
      restRecentPeerIds: [_benim],
      myId: _benim,
    );
    expect(peers.map((p) => p.id), [_baska]);
  });

  testWidgets('listede yalnız öteki cihaz görünür', (tester) async {
    await _listeyiGoster(tester, [_benim, _baska]);
    expect(find.textContaining('pc-$_baska'), findsWidgets);
    expect(find.textContaining('pc-$_benim'), findsNothing);
    expect(gFFI.peerTabModel.currentTabCachedPeers.map((p) => p.id), [_baska]);
    await _kapat(tester);
  });

  testWidgets('listede yalnız kendisi varsa boş durum gösterilir',
      (tester) async {
    await _listeyiGoster(tester, [_benim]);
    expect(find.text('empty_recent_tip'), findsOneWidget);
    await _kapat(tester);
  });

  testWidgets('kendi numarasına bağlantı başlamaz ve neden söylenir',
      (tester) async {
    final alan = Get.put(IDTextEditingController());
    addTearDown(Get.delete<IDTextEditingController>);
    await tester.pumpWidget(MaterialApp(
      navigatorKey: globalKey,
      theme: MyTheme.lightTheme,
      home: const Scaffold(),
    ));
    await connect(globalKey.currentContext!, '123 456 789');
    await tester.pump();
    expect(alan.text, isEmpty);
    expect(find.textContaining('kendisine bağlanamaz'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });
}

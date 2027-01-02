// M2YDesk: kullanılan cihaz kendi listelerinde görünmez ve kendisine bağlanamaz.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/formatter/id_formatter.dart';
import 'package:flutter_hbb/common/hbbs/hbbs.dart';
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

class _Kopru extends SahteKopru {
  final sorulan = <String>{};

  @override
  Future<void> queryOnlines({required List<String> ids, dynamic hint}) async =>
      sorulan.addAll(ids);
}

final _kopru = _Kopru();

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
    platformFFI.ffiBind = _kopru;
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

  testWidgets('çevrimiçi süzgeci açıkken sonradan açılan cihaz listeye girer',
      (tester) async {
    m2yYalnizCevrimici.value = 'Y';
    addTearDown(() => m2yYalnizCevrimici.value = '');
    _kopru.sorulan.clear();
    await _listeyiGoster(tester, [_benim, _baska]);
    expect(find.textContaining('pc-$_baska'), findsNothing);
    expect(_kopru.sorulan, {_baska});
    await platformFFI.tryHandle({
      'name': 'callback_query_onlines',
      'onlines': _baska,
      'offlines': '',
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('pc-$_baska'), findsWidgets);
    await _kapat(tester);
  });

  // Süzgeçler matchPeers içinde ilk await'ten önce okunmazsa Obx onları izlemez.
  testWidgets('süzgeç değişince liste hemen yenilenir', (tester) async {
    Future<void> bekle() async {
      for (var k = 0; k < 3; k++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    addTearDown(() => m2yYalnizCevrimici.value = '');
    await _listeyiGoster(tester, [_benim, '777888999']);
    m2yYalnizCevrimici.value = 'Y';
    await bekle();
    expect(find.textContaining('pc-777888999'), findsNothing);
    m2yYalnizCevrimici.value = '';
    await bekle();
    expect(find.textContaining('pc-777888999'), findsWidgets);
    await _kapat(tester);
  });

  testWidgets('grupta kullanıcı seçilince liste hemen daralır', (tester) async {
    final grup = gFFI.groupModel;
    addTearDown(() {
      grup.selectedAccessibleItemName.value = '';
      grup.peers.clear();
    });
    grup.peers.value = [
      for (final (id, kim) in [(_benim, 'ali'), (_baska, 'ali'), ('555', 'ece')])
        PeerPayload.toPeer(PeerPayload.fromJson({
          'id': id,
          'user_name': kim,
          'info': {'device_name': 'pc-$id'},
        })),
    ];
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: gFFI.peerTabModel,
      child: MaterialApp(
        theme: MyTheme.lightTheme,
        home: Scaffold(body: MyGroupPeerView()),
      ),
    ));
    await platformFFI.tryHandle({'name': LoadEvent.group});
    for (var k = 0; k < 4; k++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    Iterable<String> gorunen() =>
        gFFI.peerTabModel.currentTabCachedPeers.map((p) => p.id);
    expect(gorunen(), unorderedEquals([_baska, '555']));
    grup.selectedAccessibleItemName.value = 'ece';
    for (var k = 0; k < 3; k++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(gorunen(), ['555']);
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

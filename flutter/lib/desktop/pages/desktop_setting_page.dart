import 'package:flutter_hbb/common/widgets/m2y_ayar.dart';
import 'package:flutter_hbb/common/widgets/m2y_cam.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/audio_input.dart';
import 'package:flutter_hbb/common/widgets/setting_widgets.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/pages/desktop_home_page.dart';
import 'package:flutter_hbb/desktop/pages/desktop_tab_page.dart';
import 'package:flutter_hbb/desktop/widgets/remote_toolbar.dart';
import 'package:flutter_hbb/mobile/widgets/dialog.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/printer_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:flutter_hbb/plugin/manager.dart';
import 'package:flutter_hbb/plugin/widgets/desktop_settings.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../common/widgets/dialog.dart';
import '../../common/widgets/login.dart';

const double _kTabWidth = M2yCam.yanPanelGenisligi;
const String _kSettingPageControllerTag = 'settingPageController';
const String _kSettingPageTabKeyTag = 'settingPageTabKey';

class _TabInfo {
  late final SettingsTabKey key;
  late final String label;
  late final IconData unselected;
  late final IconData selected;
  _TabInfo(this.key, this.label, this.unselected, this.selected);
}

enum SettingsTabKey {
  general,
  safety,
  network,
  display,
  plugin,
  account,
  printer,
  about,
}

class DesktopSettingPage extends StatefulWidget {
  final SettingsTabKey initialTabkey;
  static final List<SettingsTabKey> tabKeys = [
    SettingsTabKey.general,
    if (!isWeb &&
        !bind.isOutgoingOnly() &&
        !bind.isDisableSettings() &&
        bind.mainGetBuildinOption(key: kOptionHideSecuritySetting) != 'Y')
      SettingsTabKey.safety,
    if (!bind.isDisableSettings() &&
        bind.mainGetBuildinOption(key: kOptionHideNetworkSetting) != 'Y')
      SettingsTabKey.network,
    if (!bind.isIncomingOnly()) SettingsTabKey.display,
    if (!isWeb && !bind.isIncomingOnly() && bind.pluginFeatureIsEnabled())
      SettingsTabKey.plugin,
    if (!bind.isDisableAccount()) SettingsTabKey.account,
    if (isWindows &&
        bind.mainGetBuildinOption(key: kOptionHideRemotePrinterSetting) != 'Y')
      SettingsTabKey.printer,
    SettingsTabKey.about,
  ];

  DesktopSettingPage({Key? key, required this.initialTabkey}) : super(key: key);

  @override
  State<DesktopSettingPage> createState() =>
      _DesktopSettingPageState(initialTabkey);

  static void switch2page(SettingsTabKey page) {
    try {
      int index = tabKeys.indexOf(page);
      if (index == -1) {
        return;
      }
      if (Get.isRegistered<PageController>(tag: _kSettingPageControllerTag)) {
        DesktopTabPage.onAddSetting(initialPage: page);
        PageController controller =
            Get.find<PageController>(tag: _kSettingPageControllerTag);
        Rx<SettingsTabKey> selected =
            Get.find<Rx<SettingsTabKey>>(tag: _kSettingPageTabKeyTag);
        selected.value = page;
        controller.jumpToPage(index);
      } else {
        DesktopTabPage.onAddSetting(initialPage: page);
      }
    } catch (e) {
      debugPrintStack(label: '$e');
    }
  }
}

class _DesktopSettingPageState extends State<DesktopSettingPage>
    with
        TickerProviderStateMixin,
        AutomaticKeepAliveClientMixin,
        WidgetsBindingObserver {
  late PageController controller;
  late Rx<SettingsTabKey> selectedTab;

  @override
  bool get wantKeepAlive => true;

  final RxBool _block = false.obs;
  final RxBool _canBeBlocked = false.obs;
  Timer? _videoConnTimer;

  _DesktopSettingPageState(SettingsTabKey initialTabkey) {
    var initialIndex = DesktopSettingPage.tabKeys.indexOf(initialTabkey);
    if (initialIndex == -1) {
      initialIndex = 0;
    }
    selectedTab = DesktopSettingPage.tabKeys[initialIndex].obs;
    Get.put<Rx<SettingsTabKey>>(selectedTab, tag: _kSettingPageTabKeyTag);
    controller = PageController(initialPage: initialIndex);
    Get.put<PageController>(controller, tag: _kSettingPageControllerTag);
    controller.addListener(() {
      if (controller.page != null) {
        int page = controller.page!.toInt();
        if (page < DesktopSettingPage.tabKeys.length) {
          selectedTab.value = DesktopSettingPage.tabKeys[page];
        }
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      shouldBeBlocked(_block, canBeBlocked);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _videoConnTimer =
        periodic_immediate(Duration(milliseconds: 1000), () async {
      if (!mounted) {
        return;
      }
      _canBeBlocked.value = await canBeBlocked();
    });
  }

  @override
  void dispose() {
    super.dispose();
    Get.delete<PageController>(tag: _kSettingPageControllerTag);
    Get.delete<RxInt>(tag: _kSettingPageTabKeyTag);
    WidgetsBinding.instance.removeObserver(this);
    _videoConnTimer?.cancel();
  }

  List<_TabInfo> _settingTabs() {
    final List<_TabInfo> settingTabs = <_TabInfo>[];
    for (final tab in DesktopSettingPage.tabKeys) {
      switch (tab) {
        case SettingsTabKey.general:
          settingTabs.add(_TabInfo(
              tab, 'General', Icons.settings_outlined, Icons.settings));
          break;
        case SettingsTabKey.safety:
          settingTabs.add(_TabInfo(tab, 'Security',
              Icons.enhanced_encryption_outlined, Icons.enhanced_encryption));
          break;
        case SettingsTabKey.network:
          settingTabs
              .add(_TabInfo(tab, 'Network', Icons.link_outlined, Icons.link));
          break;
        case SettingsTabKey.display:
          settingTabs.add(_TabInfo(tab, 'Display',
              Icons.desktop_windows_outlined, Icons.desktop_windows));
          break;
        case SettingsTabKey.plugin:
          settingTabs.add(_TabInfo(
              tab, 'Plugin', Icons.extension_outlined, Icons.extension));
          break;
        case SettingsTabKey.account:
          settingTabs.add(
              _TabInfo(tab, 'Account', Icons.person_outline, Icons.person));
          break;
        case SettingsTabKey.printer:
          settingTabs
              .add(_TabInfo(tab, 'Printer', Icons.print_outlined, Icons.print));
          break;
        case SettingsTabKey.about:
          settingTabs
              .add(_TabInfo(tab, 'About', Icons.info_outline, Icons.info));
          break;
      }
    }
    return settingTabs;
  }

  List<Widget> _children() {
    final children = List<Widget>.empty(growable: true);
    for (final tab in DesktopSettingPage.tabKeys) {
      switch (tab) {
        case SettingsTabKey.general:
          children.add(const _General());
          break;
        case SettingsTabKey.safety:
          children.add(const _Safety());
          break;
        case SettingsTabKey.network:
          children.add(const _Network());
          break;
        case SettingsTabKey.display:
          children.add(const _Display());
          break;
        case SettingsTabKey.plugin:
          children.add(const _Plugin());
          break;
        case SettingsTabKey.account:
          children.add(const _Account());
          break;
        case SettingsTabKey.printer:
          children.add(const _Printer());
          break;
        case SettingsTabKey.about:
          children.add(const _About());
          break;
      }
    }
    return children;
  }

  Widget _buildBlock({required List<Widget> children}) {
    // check both mouseMoveTime and videoConnCount
    return Obx(() {
      final videoConnBlock =
          _canBeBlocked.value && stateGlobal.videoConnCount > 0;
      return Stack(children: [
        buildRemoteBlock(
          block: _block,
          mask: false,
          use: canBeBlocked,
          child: preventMouseKeyBuilder(
            child: Row(children: children),
            block: videoConnBlock,
          ),
        ),
        if (videoConnBlock)
          Container(
            color: Colors.black.withOpacity(0.5),
          )
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: M2yCamZemin(
          child: _buildBlock(
        children: <Widget>[
          Container(
            width: _kTabWidth,
            color: M2yCam.yuzey(context),
            child: Column(
              children: [
                _header(context),
                Flexible(child: _listView(tabs: _settingTabs())),
              ],
            ),
          ),
          Expanded(
            child: PageView(
              controller: controller,
              physics: const NeverScrollableScrollPhysics(),
              children: _children(),
            ),
          )
        ],
      )),
    );
  }

  Widget _header(BuildContext context) {
    final settingsText = Text(
      translate('Settings'),
      textAlign: TextAlign.left,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: M2yCam.metin(context),
        fontSize: M2yCam.yaziBaslik,
        fontWeight: FontWeight.w600,
      ),
    );
    return Row(
      children: [
        if (isWeb)
          IconButton(
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.arrow_back),
          ).marginOnly(left: M2yCam.boslukXs),
        if (isWeb)
          Expanded(
            child: SizedBox(
              height: M2yCam.webBaslikYuksekligi,
              child: Align(
                alignment: Alignment.centerLeft,
                child: settingsText,
              ),
            ).marginOnly(left: M2yCam.boslukSm),
          ),
        if (!isWeb)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(
                left: M2yCam.boslukLg,
                right: M2yCam.boslukMd,
                top: M2yCam.boslukMd,
                bottom: M2yCam.boslukSm,
              ),
              child: settingsText,
            ),
          ),
      ],
    );
  }

  Widget _listView({required List<_TabInfo> tabs}) {
    final scrollController = ScrollController();
    return ListView(
      controller: scrollController,
      children: tabs.map((tab) => _listItem(tab: tab)).toList(),
    );
  }

  Widget _listItem({required _TabInfo tab}) {
    return Obx(() {
      bool selected = tab.key == selectedTab.value;
      return M2yAyarSekmesi(
        secili: selected,
        simge: selected ? tab.selected : tab.unselected,
        etiket: translate(tab.label),
        onTap: () {
          if (selectedTab.value != tab.key) {
            int index = DesktopSettingPage.tabKeys.indexOf(tab.key);
            if (index == -1) {
              return;
            }
            controller.jumpToPage(index);
          }
          selectedTab.value = tab.key;
        },
      );
    });
  }
}

//#region pages

class _General extends StatefulWidget {
  const _General({Key? key}) : super(key: key);

  @override
  State<_General> createState() => _GeneralState();
}

class _GeneralState extends State<_General> {
  final RxBool serviceStop =
      isWeb ? RxBool(false) : Get.find<RxBool>(tag: 'stop-service');
  RxBool serviceBtnEnabled = true.obs;
  final GlobalKey _minToolbarOptionKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final scrollController = ScrollController();
    return ListView(
      controller: scrollController,
      children: [
        _SatirKart([
          if (!isWeb) service(),
          theme(),
          _Satir('Language',
              SizedBox(width: M2yCam.ayarDropdownKisa, child: language())),
          if (!isWeb) audio(context),
        ]),
        if (!isWeb) hwcodec(),
        if (!isWeb) record(context),
        if (!isWeb) WaylandCard(),
        other()
      ],
    ).marginOnly(bottom: M2yCam.boslukLg);
  }

  Widget theme() {
    final current = MyTheme.getThemeModePreference().toShortString();
    onChanged(String value) async {
      await MyTheme.changeDarkMode(MyTheme.themeModeFromString(value));
      setState(() {});
    }

    final isOptFixed = isOptionFixed(kCommConfKeyTheme);
    return _Satir(
      'Theme',
      M2yParcaliSecici(
        secenekler: {
          'light': translate('Light'),
          'dark': translate('Dark'),
          'system': translate('Follow System'),
        },
        secili: current,
        onChanged: isOptFixed ? null : onChanged,
      ),
    );
  }

  Widget service() {
    if (bind.isOutgoingOnly()) {
      return const Offstage();
    }

    final hideStopService =
        bind.mainGetBuildinOption(key: kOptionHideStopService) == 'Y';

    return Obx(() {
      if (hideStopService && !serviceStop.value) {
        return const Offstage();
      }

      return _Satir(
        'Service',
        _Button(serviceStop.value ? 'Start' : 'Stop', () {
          () async {
            serviceBtnEnabled.value = false;
            await start_service(serviceStop.value);
            // enable the button after 1 second
            Future.delayed(const Duration(seconds: 1), () {
              serviceBtnEnabled.value = true;
            });
          }();
        }, enabled: serviceBtnEnabled.value),
      );
    });
  }

  Widget other() {
    final incomingOnly = bind.isIncomingOnly();
    final outgoingOnly = bind.isOutgoingOnly();
    final showAutoUpdate = isWindows && bind.mainIsInstalled();
    final children = <Widget>[
      if (!isWeb && !incomingOnly)
        _OptionCheckBox(context, 'Confirm before closing multiple tabs',
            kOptionEnableConfirmClosingTabs,
            isServer: false),
      if (!incomingOnly)
        _OptionCheckBox(
          context,
          'allow-remote-toolbar-docking-any-edge',
          kOptionAllowMultiEdgeToolbarDock,
          isServer: false,
          update: (_) {
            reloadAllWindows();
          },
        ),
      if (!isWeb && !outgoingOnly)
        _OptionCheckBox(context, 'Adaptive bitrate', kOptionEnableAbr),
      if (!isWeb) wallpaper(),
      if (!isWeb && !incomingOnly) ...[
        _OptionCheckBox(
          context,
          'Open connection in new tab',
          kOptionOpenNewConnInTabs,
          isServer: false,
        ),
        // though this is related to GUI, but opengl problem affects all users, so put in config rather than local
        if (isLinux)
          Tooltip(
            message: translate('software_render_tip'),
            child: _OptionCheckBox(
              context,
              "Always use software rendering",
              kOptionAllowAlwaysSoftwareRender,
            ),
          ),
        if (!isWeb)
          Tooltip(
            message: translate('texture_render_tip'),
            child: _OptionCheckBox(
              context,
              "Use texture rendering",
              kOptionTextureRender,
              optGetter: bind.mainGetUseTextureRender,
              optSetter: (k, v) async =>
                  await bind.mainSetLocalOption(key: k, value: v ? 'Y' : 'N'),
            ),
          ),
        if (isWindows)
          Tooltip(
            message: translate('d3d_render_tip'),
            child: _OptionCheckBox(
              context,
              "Use D3D rendering",
              kOptionD3DRender,
              isServer: false,
            ),
          ),
      ],
      if (!isWeb && !bind.isCustomClient())
        _OptionCheckBox(
          context,
          'Check for software update on startup',
          kOptionEnableCheckUpdate,
          isServer: false,
        ),
      if (showAutoUpdate)
        _OptionCheckBox(
          context,
          'Auto update',
          kOptionAllowAutoUpdate,
          isServer: true,
        ),
      // M2YDesk: kurulu sürümde hizmetin başlangıç türü; değişiklik yönetici onayı ister.
      if (isWindows && bind.mainIsInstalled() && !outgoingOnly)
        _OptionCheckBox(
          context,
          'Sistem başlangıcında otomatik çalıştır',
          'm2y-autostart',
          optGetter: () => bind.mainGetLocalOption(key: 'm2y-autostart') != 'N',
          optSetter: (k, v) async =>
              await bind.mainSetCommon(key: k, value: v ? 'Y' : 'N'),
        ),
      if (isWindows && !outgoingOnly)
        _OptionCheckBox(
          context,
          'Capture screen using DirectX',
          kOptionDirectxCapture,
        ),
      if (!isWeb && !incomingOnly) ...[
        _OptionCheckBox(
          context,
          'Enable UDP hole punching',
          kOptionEnableUdpPunch,
          isServer: false,
        ),
        _OptionCheckBox(
          context,
          'Enable IPv6 P2P connection',
          kOptionEnableIpv6Punch,
          isServer: false,
        ),
      ],
    ];

    // Add client-side wakelock option for desktop platforms
    if (!bind.isIncomingOnly()) {
      children.add(_OptionCheckBox(
        context,
        'keep-awake-during-outgoing-sessions-label',
        kOptionKeepAwakeDuringOutgoingSessions,
        isServer: false,
      ));
    }

    if (!isWeb && bind.mainShowOption(key: kOptionAllowLinuxHeadless)) {
      children.add(_OptionCheckBox(
          context, 'Allow linux headless', kOptionAllowLinuxHeadless));
    }
    if (!bind.isDisableAccount()) {
      children.add(_OptionCheckBox(
        context,
        'note-at-conn-end-tip',
        kOptionAllowAskForNoteAtEndOfConnection,
        isServer: false,
        optSetter: (key, value) async {
          if (value && !gFFI.userModel.isLogin) {
            final res = await loginDialog();
            if (res != true) return;
          }
          await mainSetLocalBoolOption(key, value);
        },
      ));
    }
    children.add(_OptionCheckBox(
      context,
      'Show monitor switch button on the main toolbar',
      kOptionAllowMonitorSwitchMainToolbar,
      isServer: false,
      update: (enabled) async {
        if (!enabled) {
          await mainSetLocalBoolOption(
              kOptionAllowMonitorSwitchMinToolbar, false);
        }
        if (mounted) setState(() {});
        reloadAllWindows();
        if (enabled) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final ctx = _minToolbarOptionKey.currentContext;
            if (ctx != null) {
              Scrollable.ensureVisible(
                ctx,
                alignment: 0.5,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
              );
            }
          });
        }
      },
    ));
    if (mainGetLocalBoolOptionSync(kOptionAllowMonitorSwitchMainToolbar)) {
      children.add(KeyedSubtree(
        key: _minToolbarOptionKey,
        child: Padding(
          padding: const EdgeInsets.only(left: M2yCam.boslukLg),
          child: _OptionCheckBox(
            context,
            'Show on the minimized toolbar',
            kOptionAllowMonitorSwitchMinToolbar,
            isServer: false,
            update: (_) {
              reloadAllWindows();
            },
          ),
        ),
      ));
    }
    return _Card(title: 'Other', children: children);
  }

  Widget wallpaper() {
    if (bind.isOutgoingOnly()) {
      return const Offstage();
    }

    return futureBuilder(future: () async {
      final support = await bind.mainSupportRemoveWallpaper();
      return support;
    }(), hasData: (data) {
      if (data is bool && data == true) {
        bool value = mainGetBoolOptionSync(kOptionAllowRemoveWallpaper);
        return _OptionCheckBox(
          context,
          'Remove wallpaper during incoming sessions',
          kOptionAllowRemoveWallpaper,
          update: (bool v) {
            setState(() {});
          },
          ara: value
              ? _CountDownButton(
                  text: 'Test',
                  second: 5,
                  onPressed: () {
                    bind.mainTestWallpaper(second: 5);
                  },
                )
              : null,
        );
      }

      return Offstage();
    });
  }

  Widget hwcodec() {
    final hwcodec = bind.mainHasHwcodec();
    final vram = bind.mainHasVram();
    return Offstage(
      offstage: !(hwcodec || vram),
      child: _Card(title: 'Hardware Codec', children: [
        _OptionCheckBox(
          context,
          'Enable hardware codec',
          kOptionEnableHwcodec,
          update: (bool v) {
            if (v) {
              bind.mainCheckHwcodec();
            }
          },
        )
      ]),
    );
  }

  Widget audio(BuildContext context) {
    if (bind.isOutgoingOnly()) {
      return const Offstage();
    }

    builder(devices, currentDevice, setDevice) {
      final child = SizedBox(
        width: M2yCam.ayarDropdownUzun,
        child: ComboBox(
          keys: devices,
          values: devices,
          initialKey: currentDevice,
          onChanged: (key) async {
            setDevice(key);
            setState(() {});
          },
        ),
      );
      return _Satir('Audio Input Device', child);
    }

    return AudioInput(builder: builder, isCm: false, isVoiceCall: false);
  }

  Widget record(BuildContext context) {
    final showRootDir = isWindows && bind.mainIsInstalled();
    return futureBuilder(future: () async {
      String user_dir = bind.mainVideoSaveDirectory(root: false);
      String root_dir =
          showRootDir ? bind.mainVideoSaveDirectory(root: true) : '';
      bool user_dir_exists = await Directory(user_dir).exists();
      bool root_dir_exists =
          showRootDir ? await Directory(root_dir).exists() : false;
      return {
        'user_dir': user_dir,
        'root_dir': root_dir,
        'user_dir_exists': user_dir_exists,
        'root_dir_exists': root_dir_exists,
      };
    }(), hasData: (data) {
      Map<String, dynamic> map = data as Map<String, dynamic>;
      String user_dir = map['user_dir']!;
      String root_dir = map['root_dir']!;
      bool root_dir_exists = map['root_dir_exists']!;
      bool user_dir_exists = map['user_dir_exists']!;
      final dirTextStyle = TextStyle(
        fontSize: M2yCam.yaziGovde,
        color: M2yCam.metin(context),
      );
      return _Card(title: 'Recording', children: [
        if (!bind.isOutgoingOnly())
          _OptionCheckBox(context, 'Automatically record incoming sessions',
              kOptionAllowAutoRecordIncoming),
        if (!bind.isIncomingOnly())
          _OptionCheckBox(context, 'Automatically record outgoing sessions',
              kOptionAllowAutoRecordOutgoing,
              isServer: false),
        if (showRootDir && !bind.isOutgoingOnly())
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: M2yCam.boslukSm,
              vertical: M2yCam.boslukXs,
            ),
            child: Row(
              children: [
                Text(
                  '${translate(bind.isIncomingOnly() ? "Directory" : "Incoming")}:',
                  style: dirTextStyle,
                ),
                Expanded(
                  child: GestureDetector(
                      onTap: root_dir_exists
                          ? () => launchUrl(Uri.file(root_dir))
                          : null,
                      child: Text(
                        root_dir,
                        softWrap: true,
                        style: root_dir_exists
                            ? dirTextStyle.copyWith(
                                decoration: TextDecoration.underline)
                            : dirTextStyle,
                      )).marginOnly(left: M2yCam.boslukSm),
                ),
              ],
            ),
          ),
        if (!(showRootDir && bind.isIncomingOnly()))
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: M2yCam.boslukSm,
              vertical: M2yCam.boslukXs,
            ),
            child: Row(
              children: [
                Text(
                  '${translate((showRootDir && !bind.isOutgoingOnly()) ? "Outgoing" : "Directory")}:',
                  style: dirTextStyle,
                ),
                Expanded(
                  child: GestureDetector(
                      onTap: user_dir_exists
                          ? () => launchUrl(Uri.file(user_dir))
                          : null,
                      child: Text(
                        user_dir,
                        softWrap: true,
                        style: user_dir_exists
                            ? dirTextStyle.copyWith(
                                decoration: TextDecoration.underline)
                            : dirTextStyle,
                      )).marginOnly(left: M2yCam.boslukSm),
                ),
                ElevatedButton(
                  style: _ayarDugmeStili(),
                  onPressed: isOptionFixed(kOptionVideoSaveDirectory)
                      ? null
                      : () async {
                          String? initialDirectory;
                          if (await Directory.fromUri(Uri.directory(user_dir))
                              .exists()) {
                            initialDirectory = user_dir;
                          }
                          String? selectedDirectory = await FilePicker.platform
                              .getDirectoryPath(
                                  initialDirectory: initialDirectory);
                          if (selectedDirectory != null) {
                            await bind.mainSetLocalOption(
                                key: kOptionVideoSaveDirectory,
                                value: selectedDirectory);
                            setState(() {});
                          }
                        },
                  child: Text(translate('Change')),
                ).marginOnly(left: M2yCam.boslukSm),
              ],
            ),
          ),
      ]);
    });
  }

  Widget language() {
    return futureBuilder(future: () async {
      String langs = await bind.mainGetLangs();
      return {'langs': langs};
    }(), hasData: (res) {
      Map<String, String> data = res as Map<String, String>;
      List<dynamic> langsList = jsonDecode(data['langs']!);
      Map<String, String> langsMap = {for (var v in langsList) v[0]: v[1]};
      List<String> keys = langsMap.keys.toList();
      List<String> values = langsMap.values.toList();
      keys.insert(0, defaultOptionLang);
      values.insert(0, translate('Default'));
      String currentKey = bind.mainGetLocalOption(key: kCommConfKeyLang);
      if (!keys.contains(currentKey)) {
        currentKey = defaultOptionLang;
      }
      final isOptFixed = isOptionFixed(kCommConfKeyLang);
      return ComboBox(
        keys: keys,
        values: values,
        initialKey: currentKey,
        onChanged: (key) async {
          await bind.mainSetLocalOption(key: kCommConfKeyLang, value: key);
          if (isWeb) reloadCurrentWindow();
          if (!isWeb) reloadAllWindows();
          if (!isWeb) bind.mainChangeLanguage(lang: key);
        },
        enabled: !isOptFixed,
      );
    });
  }
}

enum _AccessMode {
  custom,
  full,
  view,
}

class _Safety extends StatefulWidget {
  const _Safety({Key? key}) : super(key: key);

  @override
  State<_Safety> createState() => _SafetyState();
}

class _SafetyState extends State<_Safety> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  bool locked = bind.mainIsInstalled();
  final scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SingleChildScrollView(
        controller: scrollController,
        child: Column(
          children: [
            _lock(locked, 'Unlock Security Settings', () {
              locked = false;
              setState(() => {});
            }),
            preventMouseKeyBuilder(
              block: locked,
              child: Column(children: [
                permissions(context),
                password(context),
                _Card(title: '2FA', children: [tfa()]),
                if (!isChangeIdDisabled())
                  _Card(title: 'ID', children: [changeId()]),
                more(context),
              ]),
            ),
          ],
        )).marginOnly(bottom: M2yCam.boslukLg);
  }

  Widget tfa() {
    bool enabled = !locked;
    // Simple temp wrapper for PR check
    tmpWrapper() {
      RxBool has2fa = bind.mainHasValid2FaSync().obs;
      RxBool hasBot = bind.mainHasValidBotSync().obs;
      update() async {
        has2fa.value = bind.mainHasValid2FaSync();
        setState(() {});
      }

      onChanged(bool? checked) async {
        if (checked == false) {
          CommonConfirmDialog(
              gFFI.dialogManager, translate('cancel-2fa-confirm-tip'), () {
            change2fa(callback: update);
          });
        } else {
          change2fa(callback: update);
        }
      }

      final tfa = Obx(() => M2yAyarSatiri(
            etiket: translate('enable-2fa-title'),
            etkin: enabled,
            onTap: enabled ? () => onChanged(!has2fa.value) : null,
            denetim: M2yAnahtar(
              value: has2fa.value,
              onChanged: enabled ? onChanged : null,
            ),
          ));
      if (!has2fa.value) {
        return tfa;
      }
      updateBot() async {
        hasBot.value = bind.mainHasValidBotSync();
        setState(() {});
      }

      onChangedBot(bool? checked) async {
        if (checked == false) {
          CommonConfirmDialog(
              gFFI.dialogManager, translate('cancel-bot-confirm-tip'), () {
            changeBot(callback: updateBot);
          });
        } else {
          changeBot(callback: updateBot);
        }
      }

      final bot = Padding(
        padding: const EdgeInsets.only(left: M2yCam.boslukLg),
        child: Tooltip(
          waitDuration: const Duration(milliseconds: 300),
          message: translate("enable-bot-tip"),
          child: Obx(() => M2yAyarSatiri(
                etiket: translate('Telegram bot'),
                etkin: enabled,
                onTap: enabled ? () => onChangedBot(!hasBot.value) : null,
                denetim: M2yAnahtar(
                  value: hasBot.value,
                  onChanged: enabled ? onChangedBot : null,
                ),
              )),
        ),
      );

      final trust = Padding(
        padding: const EdgeInsets.only(left: M2yCam.boslukLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tooltip(
              waitDuration: const Duration(milliseconds: 300),
              message: translate("enable-trusted-devices-tip"),
              child: _OptionCheckBox(context, "Enable trusted devices",
                  kOptionEnableTrustedDevices,
                  enabled: !locked, update: (v) {
                setState(() {});
              }),
            ),
            if (mainGetBoolOptionSync(kOptionEnableTrustedDevices))
              Padding(
                padding: const EdgeInsets.only(
                  left: M2yCam.boslukSm,
                  top: M2yCam.boslukXs,
                ),
                child: ElevatedButton(
                  style: _ayarDugmeStili(),
                  onPressed: locked
                      ? null
                      : () {
                          manageTrustedDeviceDialog();
                        },
                  child: Text(translate('Manage trusted devices')),
                ),
              ),
          ],
        ),
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [tfa, bot, trust],
      );
    }

    return tmpWrapper();
  }

  Widget changeId() {
    return ChangeNotifierProvider.value(
        value: gFFI.serverModel,
        child: Consumer<ServerModel>(builder: ((context, model, child) {
          return _Button('Change ID', changeIdDialog,
              enabled: !locked && model.connectStatus > 0);
        })));
  }

  Widget permissions(context) {
    bool enabled = !locked;
    // Simple temp wrapper for PR check
    tmpWrapper() {
      String accessMode = bind.mainGetOptionSync(key: kOptionAccessMode);
      _AccessMode mode;
      if (accessMode == 'full') {
        mode = _AccessMode.full;
      } else if (accessMode == 'view') {
        mode = _AccessMode.view;
      } else {
        mode = _AccessMode.custom;
      }
      String initialKey;
      bool? fakeValue;
      switch (mode) {
        case _AccessMode.custom:
          initialKey = '';
          fakeValue = null;
          break;
        case _AccessMode.full:
          initialKey = 'full';
          fakeValue = true;
          break;
        case _AccessMode.view:
          initialKey = 'view';
          fakeValue = false;
          break;
      }

      return _Card(
          title: 'Permissions',
          yan: SizedBox(
            width: M2yCam.ayarDropdownKisa,
            child: ComboBox(
                keys: [
                  defaultOptionAccessMode,
                  'full',
                  'view',
                ],
                values: [
                  translate('Custom'),
                  translate('Full Access'),
                  translate('Screen Share'),
                ],
                enabled: enabled && !isOptionFixed(kOptionAccessMode),
                initialKey: initialKey,
                onChanged: (mode) async {
                  await bind.mainSetOption(key: kOptionAccessMode, value: mode);
                  setState(() {});
                }),
          ),
          children: [
            // Kısa anahtarlar yer varsa iki sütunda dizilir.
            M2ySecenekIzgara(
              enAz: M2yCam.ayarAnahtarMinGenislik,
              enCok: 2,
              ogeler: [
                _OptionCheckBox(
                    context, 'Enable keyboard/mouse', kOptionEnableKeyboard,
                    enabled: enabled, fakeValue: fakeValue),
                if (isWindows)
                  _OptionCheckBox(context, 'Enable remote printer',
                      kOptionEnableRemotePrinter,
                      enabled: enabled, fakeValue: fakeValue),
                _OptionCheckBox(
                    context, 'Enable clipboard', kOptionEnableClipboard,
                    enabled: enabled, fakeValue: fakeValue),
                _OptionCheckBox(
                    context, 'Enable file transfer', kOptionEnableFileTransfer,
                    enabled: enabled, fakeValue: fakeValue),
                _OptionCheckBox(context, 'Enable audio', kOptionEnableAudio,
                    enabled: enabled, fakeValue: fakeValue),
                _OptionCheckBox(context, 'Enable camera', kOptionEnableCamera,
                    enabled: enabled, fakeValue: fakeValue),
                _OptionCheckBox(
                    context, 'Enable terminal', kOptionEnableTerminal,
                    enabled: enabled, fakeValue: fakeValue),
                _OptionCheckBox(
                    context, 'Enable TCP tunneling', kOptionEnableTunnel,
                    enabled: enabled, fakeValue: fakeValue),
                _OptionCheckBox(context, 'Enable remote restart',
                    kOptionEnableRemoteRestart,
                    enabled: enabled, fakeValue: fakeValue),
                _OptionCheckBox(context, 'Enable recording session',
                    kOptionEnableRecordSession,
                    enabled: enabled, fakeValue: fakeValue),
                if (isWindows)
                  _OptionCheckBox(context, 'Enable blocking user input',
                      kOptionEnableBlockInput,
                      enabled: enabled, fakeValue: fakeValue),
                if (bind.mainSupportedPrivacyModeImpls() != '[]')
                  _OptionCheckBox(
                      context, 'Enable privacy mode', kOptionEnablePrivacyMode,
                      enabled: enabled, fakeValue: fakeValue),
                _OptionCheckBox(
                    context,
                    'Enable remote configuration modification',
                    kOptionAllowRemoteConfigModification,
                    enabled: enabled,
                    fakeValue: fakeValue),
              ],
            ),
          ]);
    }

    return tmpWrapper();
  }

  Widget password(BuildContext context) {
    return ChangeNotifierProvider.value(
        value: gFFI.serverModel,
        child: Consumer<ServerModel>(builder: ((context, model, child) {
          List<String> passwordKeys = [
            kUseTemporaryPassword,
            kUsePermanentPassword,
            kUseBothPasswords,
          ];
          List<String> passwordValues = [
            translate('Use one-time password'),
            translate('Use permanent password'),
            translate('Use both passwords'),
          ];
          bool tmpEnabled = model.verificationMethod != kUsePermanentPassword;
          bool permEnabled = model.verificationMethod != kUseTemporaryPassword;
          String currentValue =
              passwordValues[passwordKeys.indexOf(model.verificationMethod)];
          List<Widget> radios = passwordValues
              .map((value) => _Radio<String>(
                    context,
                    value: value,
                    groupValue: currentValue,
                    label: value,
                    onChanged: locked
                        ? null
                        : ((value) async {
                            callback() async {
                              await model.setVerificationMethod(
                                  passwordKeys[passwordValues.indexOf(value)]);
                              await model.updatePasswordModel();
                            }

                            if (value ==
                                    passwordValues[passwordKeys
                                        .indexOf(kUsePermanentPassword)] &&
                                (await bind.mainGetCommon(
                                        key: "permanent-password-set")) !=
                                    "true") {
                              if (isChangePermanentPasswordDisabled()) {
                                await callback();
                                return;
                              }
                              setPasswordDialog(notEmptyCallback: callback);
                            } else {
                              await callback();
                            }
                          }),
                  ))
              .toList();

          var onChanged = tmpEnabled && !locked
              ? (value) {
                  if (value != null) {
                    () async {
                      await model.setTemporaryPasswordLength(value.toString());
                      await model.updatePasswordModel();
                    }();
                  }
                }
              : null;
          List<Widget> lengthRadios = ['6', '8', '10']
              .map((value) => GestureDetector(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Radio(
                            value: value,
                            groupValue: model.temporaryPasswordLength,
                            visualDensity: const VisualDensity(
                                horizontal: -4, vertical: -4),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            onChanged: onChanged),
                        Text(
                          value,
                          style: TextStyle(
                              fontSize: M2yCam.yaziGovde,
                              color: onChanged != null
                                  ? M2yCam.metin(context)
                                  : M2yCam.metin(context)
                                      .withOpacity(M2yCam.devreDisiOpaklik)),
                        ),
                      ],
                    ).paddingOnly(right: M2yCam.boslukSm),
                    onTap: () => onChanged?.call(value),
                  ))
              .toList();

          final isOptFixedNumOTP =
              isOptionFixed(kOptionAllowNumericOneTimePassword);
          final isNumOPTChangable = !isOptFixedNumOTP && tmpEnabled && !locked;
          final numericOneTimePassword = Padding(
            padding: const EdgeInsets.only(left: M2yCam.boslukLg),
            child: M2yAyarSatiri(
              etiket: translate('Numeric one-time password'),
              etkin: isNumOPTChangable,
              onTap: isNumOPTChangable
                  ? () => model.switchAllowNumericOneTimePassword()
                  : null,
              denetim: M2yAnahtar(
                value: model.allowNumericOneTimePassword,
                onChanged: isNumOPTChangable
                    ? (_) {
                        model.switchAllowNumericOneTimePassword();
                      }
                    : null,
              ),
            ),
          );

          final modeKeys = <String>[
            'password',
            'click',
            defaultOptionApproveMode
          ];
          final modeValues = [
            translate('Accept sessions via password'),
            translate('Accept sessions via click'),
            translate('Accept sessions via both'),
          ];
          var modeInitialKey = model.approveMode;
          if (!modeKeys.contains(modeInitialKey)) {
            modeInitialKey = defaultOptionApproveMode;
          }
          final usePassword = model.approveMode != 'click';

          final isApproveModeFixed = isOptionFixed(kOptionApproveMode);
          return _Card(title: 'Password', children: [
            Padding(
              padding: const EdgeInsets.only(bottom: M2yCam.boslukXs),
              child: ComboBox(
                enabled: !locked && !isApproveModeFixed,
                keys: modeKeys,
                values: modeValues,
                initialKey: modeInitialKey,
                onChanged: (key) => model.setApproveMode(key),
              ),
            ),
            if (usePassword) radios[0],
            if (usePassword)
              _SubLabeledWidget(
                  context,
                  'One-time password length',
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...lengthRadios,
                    ],
                  ),
                  enabled: tmpEnabled && !locked),
            if (usePassword) numericOneTimePassword,
            if (usePassword) radios[1],
            if (usePassword && !isChangePermanentPasswordDisabled())
              _SubButton('Set permanent password', setPasswordDialog,
                  permEnabled && !locked),
            // if (usePassword)
            //   hide_cm(!locked).marginOnly(left: _kContentHSubMargin - 6),
            if (usePassword) radios[2],
          ]);
        })));
  }

  Widget more(BuildContext context) {
    bool enabled = !locked;
    return _Card(title: 'Security', children: [
      shareRdp(context, enabled),
      _OptionCheckBox(context, 'Deny LAN discovery', 'enable-lan-discovery',
          reverse: true, enabled: enabled),
      ...directIp(context),
      whitelist(),
      ...autoDisconnect(context),
      _OptionCheckBox(context, 'keep-awake-during-incoming-sessions-label',
          kOptionKeepAwakeDuringIncomingSessions,
          reverse: false, enabled: enabled),
      if (bind.mainIsInstalled())
        _OptionCheckBox(context, 'allow-only-conn-window-open-tip',
            'allow-only-conn-window-open',
            reverse: false, enabled: enabled),
      if (bind.mainIsInstalled() && !isUnlockPinDisabled()) unlockPin()
    ]);
  }

  shareRdp(BuildContext context, bool enabled) {
    onChanged(bool b) async {
      await bind.mainSetShareRdp(enable: b);
      setState(() {});
    }

    bool value = bind.mainIsShareRdp();
    return Offstage(
      offstage: !(isWindows && bind.mainIsInstalled()),
      child: M2yAyarSatiri(
        etiket: translate('Enable RDP session sharing'),
        etkin: enabled,
        onTap: enabled ? () => onChanged(!value) : null,
        denetim: M2yAnahtar(
          value: value,
          onChanged: enabled ? onChanged : null,
        ),
      ),
    );
  }

  List<Widget> directIp(BuildContext context) {
    TextEditingController controller = TextEditingController();
    update(bool v) => setState(() {});
    RxBool applyEnabled = false.obs;
    return [
      _OptionCheckBox(context, 'Enable direct IP access', kOptionDirectServer,
          update: update, enabled: !locked),
      () {
        // Simple temp wrapper for PR check
        tmpWrapper() {
          bool enabled = option2bool(kOptionDirectServer,
              bind.mainGetOptionSync(key: kOptionDirectServer));
          if (!enabled) applyEnabled.value = false;
          controller.text =
              bind.mainGetOptionSync(key: kOptionDirectAccessPort);
          final isOptFixed = isOptionFixed(kOptionDirectAccessPort);
          return Offstage(
            offstage: !enabled,
            child: _SubLabeledWidget(
              context,
              'Port',
              Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: M2yCam.ayarKisaGirisGenislik,
                  height: M2yCam.kontrolYuksekligi,
                  child: TextField(
                    controller: controller,
                    enabled: enabled && !locked && !isOptFixed,
                    onChanged: (_) => applyEnabled.value = true,
                    style: const TextStyle(fontSize: M2yCam.yaziGovde),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(
                          r'^([0-9]|[1-9]\d|[1-9]\d{2}|[1-9]\d{3}|[1-5]\d{4}|6[0-4]\d{3}|65[0-4]\d{2}|655[0-2]\d|6553[0-5])$')),
                    ],
                    decoration: const InputDecoration(
                      hintText: '21118',
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: M2yCam.boslukSm,
                        horizontal: M2yCam.boslukMd,
                      ),
                    ),
                  ).workaroundFreezeLinuxMint(),
                ).marginOnly(right: M2yCam.boslukMd),
                Obx(() => ElevatedButton(
                      style: _ayarDugmeStili(),
                      onPressed: applyEnabled.value &&
                              enabled &&
                              !locked &&
                              !isOptFixed
                          ? () async {
                              applyEnabled.value = false;
                              await bind.mainSetOption(
                                  key: kOptionDirectAccessPort,
                                  value: controller.text);
                            }
                          : null,
                      child: Text(
                        translate('Apply'),
                      ),
                    ))
              ]),
              enabled: enabled && !locked && !isOptFixed,
            ),
          );
        }

        return tmpWrapper();
      }(),
    ];
  }

  Widget whitelist() {
    bool enabled = !locked;
    // Simple temp wrapper for PR check
    tmpWrapper() {
      RxBool hasWhitelist = whitelistNotEmpty().obs;
      update() async {
        hasWhitelist.value = whitelistNotEmpty();
      }

      onChanged(bool? checked) async {
        changeWhiteList(callback: update);
      }

      final isOptFixed = isOptionFixed(kOptionWhitelist);
      return Tooltip(
        message: translate('whitelist_tip'),
        child: Obx(() => M2yAyarSatiri(
              onSimge: hasWhitelist.value
                  ? const Icon(
                      Icons.warning_amber_rounded,
                      size: M2yCam.ikonOrta,
                      color: Color.fromARGB(255, 255, 204, 0),
                    )
                  : null,
              etiket: translate('Use IP Whitelisting'),
              etkin: enabled,
              onTap: enabled
                  ? () {
                      onChanged(!hasWhitelist.value);
                    }
                  : null,
              denetim: M2yAnahtar(
                value: hasWhitelist.value,
                onChanged: enabled && !isOptFixed ? onChanged : null,
              ),
            )),
      );
    }

    return tmpWrapper();
  }

  Widget hide_cm(bool enabled) {
    return ChangeNotifierProvider.value(
        value: gFFI.serverModel,
        child: Consumer<ServerModel>(builder: (context, model, child) {
          final enableHideCm = model.approveMode == 'password' &&
              model.verificationMethod == kUsePermanentPassword;
          onHideCmChanged(bool? b) {
            if (b != null) {
              bind.mainSetOption(
                  key: 'allow-hide-cm', value: bool2option('allow-hide-cm', b));
            }
          }

          return Tooltip(
            message: enableHideCm ? "" : translate('hide_cm_tip'),
            child: M2yAyarSatiri(
              etiket: translate('Hide connection management window'),
              etkin: enabled && enableHideCm,
              onTap: enableHideCm ? () => onHideCmChanged(!model.hideCm) : null,
              denetim: M2yAnahtar(
                value: model.hideCm,
                onChanged: enabled && enableHideCm ? onHideCmChanged : null,
              ),
            ),
          );
        }));
  }

  List<Widget> autoDisconnect(BuildContext context) {
    TextEditingController controller = TextEditingController();
    update(bool v) => setState(() {});
    RxBool applyEnabled = false.obs;
    return [
      _OptionCheckBox(
          context, 'auto_disconnect_option_tip', kOptionAllowAutoDisconnect,
          update: update, enabled: !locked),
      () {
        bool enabled = option2bool(kOptionAllowAutoDisconnect,
            bind.mainGetOptionSync(key: kOptionAllowAutoDisconnect));
        if (!enabled) applyEnabled.value = false;
        controller.text =
            bind.mainGetOptionSync(key: kOptionAutoDisconnectTimeout);
        final isOptFixed = isOptionFixed(kOptionAutoDisconnectTimeout);
        return Offstage(
          offstage: !enabled,
          child: _SubLabeledWidget(
            context,
            'Timeout in minutes',
            Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: M2yCam.ayarKisaGirisGenislik,
                height: M2yCam.kontrolYuksekligi,
                child: TextField(
                  controller: controller,
                  enabled: enabled && !locked && !isOptFixed,
                  onChanged: (_) => applyEnabled.value = true,
                  style: const TextStyle(fontSize: M2yCam.yaziGovde),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(
                        r'^([0-9]|[1-9]\d|[1-9]\d{2}|[1-9]\d{3}|[1-5]\d{4}|6[0-4]\d{3}|65[0-4]\d{2}|655[0-2]\d|6553[0-5])$')),
                  ],
                  decoration: const InputDecoration(
                    hintText: '10',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: M2yCam.boslukSm,
                      horizontal: M2yCam.boslukMd,
                    ),
                  ),
                ).workaroundFreezeLinuxMint(),
              ).marginOnly(right: M2yCam.boslukMd),
              Obx(() => ElevatedButton(
                    style: _ayarDugmeStili(),
                    onPressed:
                        applyEnabled.value && enabled && !locked && !isOptFixed
                            ? () async {
                                applyEnabled.value = false;
                                await bind.mainSetOption(
                                    key: kOptionAutoDisconnectTimeout,
                                    value: controller.text);
                              }
                            : null,
                    child: Text(
                      translate('Apply'),
                    ),
                  ))
            ]),
            enabled: enabled && !locked && !isOptFixed,
          ),
        );
      }(),
    ];
  }

  Widget unlockPin() {
    bool enabled = !locked;
    RxString unlockPin = bind.mainGetUnlockPin().obs;
    update() async {
      unlockPin.value = bind.mainGetUnlockPin();
    }

    onChanged(bool? checked) async {
      changeUnlockPinDialog(unlockPin.value, update);
    }

    final isOptFixed = isOptionFixed(kOptionWhitelist);
    return Obx(() => M2yAyarSatiri(
          etiket: translate('Unlock with PIN'),
          etkin: enabled,
          onTap: enabled
              ? () {
                  onChanged(!unlockPin.isNotEmpty);
                }
              : null,
          denetim: M2yAnahtar(
            value: unlockPin.isNotEmpty,
            onChanged: enabled && !isOptFixed ? onChanged : null,
          ),
        ));
  }
}

class _Network extends StatefulWidget {
  const _Network({Key? key}) : super(key: key);

  @override
  State<_Network> createState() => _NetworkState();
}

class _NetworkState extends State<_Network> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  bool locked = !isWeb && bind.mainIsInstalled();

  final scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView(controller: scrollController, children: [
      _lock(locked, 'Unlock Network Settings', () {
        locked = false;
        setState(() => {});
      }),
      preventMouseKeyBuilder(
        block: locked,
        child: Column(children: [
          network(context),
        ]),
      ),
    ]).marginOnly(bottom: M2yCam.boslukLg);
  }

  Widget network(BuildContext context) {
    final hideServer =
        bind.mainGetBuildinOption(key: kOptionHideServerSetting) == 'Y';
    final hideProxy =
        isWeb || bind.mainGetBuildinOption(key: kOptionHideProxySetting) == 'Y';
    final hideWebSocket = isWeb ||
        bind.mainGetBuildinOption(key: kOptionHideWebSocketSetting) == 'Y';

    if (hideServer && hideProxy && hideWebSocket) {
      return Offstage();
    }

    // Helper function to create network setting rows
    Widget listTile({
      required IconData icon,
      required String title,
      VoidCallback? onTap,
      Widget? trailing,
      bool enabled = true,
      bool showTooltip = false,
      String tooltipMessage = '',
    }) {
      final rowEnabled = !locked && enabled;
      final textColor = rowEnabled
          ? M2yCam.metin(context)
          : M2yCam.metin(context).withOpacity(M2yCam.devreDisiOpaklik);
      final titleWidget = showTooltip
          ? Tooltip(
              waitDuration: const Duration(milliseconds: 1000),
              message: translate(tooltipMessage),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      translate(title),
                      style: TextStyle(
                        fontSize: M2yCam.yaziGovde,
                        color: textColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: M2yCam.boslukXs),
                  Icon(
                    Icons.help_outline,
                    size: M2yCam.ikonKucuk,
                    color: M2yCam.ikincil(context),
                  ),
                ],
              ),
            )
          : Text(
              translate(title),
              style: TextStyle(
                fontSize: M2yCam.yaziGovde,
                color: textColor,
              ),
            );

      return M2yAyarSatiri(
        onSimge: Icon(
          icon,
          size: M2yCam.ikonOrta,
          color: rowEnabled
              ? M2yCam.vurgu(context)
              : M2yCam.ikincil(context).withOpacity(M2yCam.devreDisiOpaklik),
        ),
        etiketWidget: titleWidget,
        etkin: rowEnabled,
        onTap: onTap,
        denetim: trailing ??
            Icon(
              Icons.chevron_right,
              size: M2yCam.ikonOrta,
              color: M2yCam.ikincil(context),
            ),
      );
    }

    Widget switchWidget(
        IconData icon, String title, String tooltipMessage, String optionKey) {
      final isOptFixed = isOptionFixed(optionKey);
      final isDisabled = locked || isOptFixed;
      final currentVal = mainGetBoolOptionSync(optionKey);
      toggle(bool value) {
        mainSetBoolOption(optionKey, value);
        setState(() {});
      }

      return listTile(
        icon: icon,
        title: title,
        enabled: !isOptFixed,
        showTooltip: true,
        tooltipMessage: tooltipMessage,
        onTap: isDisabled ? null : () => toggle(!currentVal),
        trailing: M2yAnahtar(
          value: currentVal,
          onChanged: isDisabled ? null : toggle,
        ),
      );
    }

    final outgoingOnly = bind.isOutgoingOnly();

    final divider = Divider(height: 1, color: M2yCam.icCizgi(context));
    return _Card(
      title: 'Network',
      children: [
        if (!hideServer)
          listTile(
            icon: Icons.dns_outlined,
            title: 'ID/Relay Server',
            onTap: () => showServerSettings(gFFI.dialogManager, setState),
          ),
        if (!hideProxy && !hideServer) divider,
        if (!hideProxy)
          listTile(
            icon: Icons.network_ping_outlined,
            title: 'Socks5/Http(s) Proxy',
            onTap: changeSocks5Proxy,
          ),
        if (!hideWebSocket && (!hideServer || !hideProxy)) divider,
        if (!hideWebSocket)
          switchWidget(
              Icons.web_asset_outlined,
              'Use WebSocket',
              '${translate('websocket_tip')}\n\n${translate('server-oss-not-support-tip')}',
              kOptionAllowWebSocket),
        if (!isWeb)
          futureBuilder(
            future: bind.mainIsUsingPublicServer(),
            hasData: (isUsingPublicServer) {
              if (isUsingPublicServer) {
                return Offstage();
              } else {
                final disableUdpFixed = isOptionFixed(kOptionDisableUdp);
                final disableUdpDisabled = locked || disableUdpFixed;
                final disableUdpVal =
                    bind.mainGetOptionSync(key: kOptionDisableUdp) == 'Y';
                toggleDisableUdp(bool value) async {
                  await bind.mainSetOption(
                      key: kOptionDisableUdp, value: value ? 'Y' : 'N');
                  setState(() {});
                }

                return Column(
                  children: [
                    if (!hideServer || !hideProxy || !hideWebSocket) divider,
                    switchWidget(
                        Icons.no_encryption_outlined,
                        'Allow insecure TLS fallback',
                        'allow-insecure-tls-fallback-tip',
                        kOptionAllowInsecureTLSFallback),
                    if (!outgoingOnly) divider,
                    if (!outgoingOnly)
                      listTile(
                        icon: Icons.lan_outlined,
                        title: 'Disable UDP',
                        enabled: !disableUdpFixed,
                        showTooltip: true,
                        tooltipMessage:
                            '${translate('disable-udp-tip')}\n\n${translate('server-oss-not-support-tip')}',
                        onTap: disableUdpDisabled
                            ? null
                            : () => toggleDisableUdp(!disableUdpVal),
                        trailing: M2yAnahtar(
                          value: disableUdpVal,
                          onChanged:
                              disableUdpDisabled ? null : toggleDisableUdp,
                        ),
                      ),
                  ],
                );
              }
            },
          ),
      ],
    );
  }
}

class _Display extends StatefulWidget {
  const _Display({Key? key}) : super(key: key);

  @override
  State<_Display> createState() => _DisplayState();
}

class _DisplayState extends State<_Display> {
  @override
  Widget build(BuildContext context) {
    final scrollController = ScrollController();
    return ListView(controller: scrollController, children: [
      _SatirKart([
        viewStyle(context),
        scrollStyle(context),
        imageQuality(context),
        codec(context),
      ]),
      if (isDesktop) trackpadSpeed(context),
      if (!isWeb) privacyModeImpl(context),
      other(context),
    ]).marginOnly(bottom: M2yCam.boslukLg);
  }

  Widget viewStyle(BuildContext context) {
    final isOptFixed = isOptionFixed(kOptionViewStyle);
    onChanged(String value) async {
      await bind.mainSetUserDefaultOption(key: kOptionViewStyle, value: value);
      setState(() {});
    }

    final groupValue = bind.mainGetUserDefaultOption(key: kOptionViewStyle);
    return _secimSatiri(
      'Default View Style',
      {
        kRemoteViewStyleOriginal: 'Scale original',
        kRemoteViewStyleAdaptive: 'Scale adaptive',
      },
      groupValue,
      isOptFixed ? null : onChanged,
    );
  }

  /// Etiket solda, seçenekler sağdaki açılır listede.
  Widget _secimSatiri(String baslik, Map<String, String> secenekler,
      String secili, Function(String)? onChanged) {
    return _Satir(
      baslik,
      SizedBox(
        width: M2yCam.ayarDropdownKisa,
        child: ComboBox(
          keys: secenekler.keys.toList(),
          values: secenekler.values.map((e) => translate(e)).toList(),
          initialKey: secili,
          onChanged: (key) => onChanged?.call(key),
          enabled: onChanged != null,
        ),
      ),
    );
  }

  Widget scrollStyle(BuildContext context) {
    final isOptFixed = isOptionFixed(kOptionScrollStyle);
    onChanged(String value) async {
      await bind.mainSetUserDefaultOption(
          key: kOptionScrollStyle, value: value);
      setState(() {});
    }

    final groupValue = bind.mainGetUserDefaultOption(key: kOptionScrollStyle);

    onEdgeScrollEdgeThicknessChanged(double value) async {
      await bind.mainSetUserDefaultOption(
          key: kOptionEdgeScrollEdgeThickness, value: value.round().toString());
      setState(() {});
    }

    return Column(children: [
      _secimSatiri(
        'Default Scroll Style',
        {
          kRemoteScrollStyleAuto: 'ScrollAuto',
          kRemoteScrollStyleBar: 'Scrollbar',
          if (!isWeb) kRemoteScrollStyleEdge: 'ScrollEdge',
        },
        groupValue,
        isOptFixed ? null : onChanged,
      ),
      if (!isWeb)
        Offstage(
            offstage: groupValue != kRemoteScrollStyleEdge,
            child: EdgeThicknessControl(
              value: double.tryParse(bind.mainGetUserDefaultOption(
                      key: kOptionEdgeScrollEdgeThickness)) ??
                  100.0,
              onChanged: isOptionFixed(kOptionEdgeScrollEdgeThickness)
                  ? null
                  : onEdgeScrollEdgeThicknessChanged,
            )),
    ]);
  }

  Widget imageQuality(BuildContext context) {
    onChanged(String value) async {
      await bind.mainSetUserDefaultOption(
          key: kOptionImageQuality, value: value);
      setState(() {});
    }

    final isOptFixed = isOptionFixed(kOptionImageQuality);
    final groupValue = bind.mainGetUserDefaultOption(key: kOptionImageQuality);
    return Column(children: [
      _secimSatiri(
        'Default Image Quality',
        {
          kRemoteImageQualityBest: 'Good image quality',
          kRemoteImageQualityBalanced: 'Balanced',
          kRemoteImageQualityLow: 'Optimize reaction time',
          kRemoteImageQualityCustom: 'Custom',
        },
        groupValue,
        isOptFixed ? null : onChanged,
      ),
      Offstage(
        offstage: groupValue != kRemoteImageQualityCustom,
        child: customImageQualitySetting(),
      )
    ]);
  }

  Widget trackpadSpeed(BuildContext context) {
    final initSpeed =
        (int.tryParse(bind.mainGetUserDefaultOption(key: kKeyTrackpadSpeed)) ??
            kDefaultTrackpadSpeed);
    final curSpeed = SimpleWrapper(initSpeed);
    void onDebouncer(int v) {
      bind.mainSetUserDefaultOption(
          key: kKeyTrackpadSpeed, value: v.toString());
      // It's better to notify all sessions that the default speed is changed.
      // But it may also be ok to take effect in the next connection.
    }

    return _Card(title: 'Default trackpad speed', children: [
      TrackpadSpeedWidget(
        value: curSpeed,
        onDebouncer: onDebouncer,
      ),
    ]);
  }

  Widget codec(BuildContext context) {
    onChanged(String value) async {
      await bind.mainSetUserDefaultOption(
          key: kOptionCodecPreference, value: value);
      setState(() {});
    }

    final groupValue =
        bind.mainGetUserDefaultOption(key: kOptionCodecPreference);
    final donanim = <String, String>{};
    final isOptFixed = isOptionFixed(kOptionCodecPreference);
    try {
      final Map codecsJson = jsonDecode(bind.mainSupportedHwdecodings());
      final h264 = codecsJson['h264'] ?? false;
      final h265 = codecsJson['h265'] ?? false;
      if (h264) {
        donanim['h264'] = 'H264';
      }
      if (h265) {
        donanim['h265'] = 'H265';
      }
    } catch (e) {
      debugPrint("failed to parse supported hwdecodings, err=$e");
    }
    return _secimSatiri(
      'Default Codec',
      {'auto': 'Auto', 'vp8': 'VP8', 'vp9': 'VP9', 'av1': 'AV1', ...donanim},
      groupValue,
      isOptFixed ? null : onChanged,
    );
  }

  Widget privacyModeImpl(BuildContext context) {
    final supportedPrivacyModeImpls = bind.mainSupportedPrivacyModeImpls();
    late final List<dynamic> privacyModeImpls;
    try {
      privacyModeImpls = jsonDecode(supportedPrivacyModeImpls);
    } catch (e) {
      debugPrint('failed to parse supported privacy mode impls, err=$e');
      return Offstage();
    }
    if (privacyModeImpls.length < 2) {
      return Offstage();
    }

    final key = 'privacy-mode-impl-key';
    onChanged(String value) async {
      await bind.mainSetOption(key: key, value: value);
      setState(() {});
    }

    String groupValue = bind.mainGetOptionSync(key: key);
    if (groupValue.isEmpty) {
      groupValue = bind.mainDefaultPrivacyModeImpl();
    }
    return _Card(
      title: 'Privacy mode',
      children: privacyModeImpls.map((impl) {
        final d = impl as List<dynamic>;
        return _Radio(context,
            value: d[0] as String,
            groupValue: groupValue,
            label: d[1] as String,
            onChanged: onChanged);
      }).toList(),
    );
  }

  Widget otherRow(String label, String key) {
    final value = bind.mainGetUserDefaultOption(key: key) == 'Y';
    final isOptFixed = isOptionFixed(key);
    onChanged(bool b) async {
      await bind.mainSetUserDefaultOption(
          key: key,
          value: b
              ? 'Y'
              : (key == kOptionEnableFileCopyPaste ? 'N' : defaultOptionNo));
      setState(() {});
    }

    return M2yAyarSatiri(
      etiket: translate(label),
      etkin: !isOptFixed,
      onTap: isOptFixed ? null : () => onChanged(!value),
      denetim: M2yAnahtar(
        value: value,
        onChanged: isOptFixed ? null : onChanged,
      ),
    );
  }

  Widget other(BuildContext context) {
    final children =
        otherDefaultSettings().map((e) => otherRow(e.$1, e.$2)).toList();
    return _Card(title: 'Other Default Options', children: [
      M2ySecenekIzgara(
        enAz: M2yCam.ayarAnahtarMinGenislik,
        enCok: 2,
        ogeler: children,
      ),
    ]);
  }
}

class _Account extends StatefulWidget {
  const _Account({Key? key}) : super(key: key);

  @override
  State<_Account> createState() => _AccountState();
}

class _AccountState extends State<_Account> {
  @override
  Widget build(BuildContext context) {
    final scrollController = ScrollController();
    return ListView(
      controller: scrollController,
      children: [
        _Card(title: 'Account', children: [accountAction(), useInfo()]),
      ],
    ).marginOnly(bottom: M2yCam.boslukLg);
  }

  Widget accountAction() {
    return Obx(() => _Button(
        gFFI.userModel.userName.value.isEmpty
            ? 'Login'
            : '${translate('Logout')} (${gFFI.userModel.accountLabelWithHandle})',
        () => {
              gFFI.userModel.userName.value.isEmpty
                  ? loginDialog()
                  : logOutConfirmDialog()
            }));
  }

  Widget useInfo() {
    return Obx(() => Offstage(
          offstage: gFFI.userModel.userName.value.isEmpty,
          child: Padding(
            padding: const EdgeInsets.only(top: M2yCam.boslukSm),
            child: Container(
              padding: const EdgeInsets.all(M2yCam.boslukMd),
              decoration: BoxDecoration(
                color: M2yCam.girisDolgusu(context),
                borderRadius: BorderRadius.circular(M2yCam.yaricapSatir),
                border: Border.all(color: M2yCam.girisKenari(context)),
              ),
              child: Builder(builder: (context) {
                final avatarWidget = _buildUserAvatar();
                return Row(
                  children: [
                    if (avatarWidget != null) avatarWidget,
                    const SizedBox(width: M2yCam.boslukMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            gFFI.userModel.displayNameOrUserName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: M2yCam.yaziBaslik,
                              fontWeight: FontWeight.w600,
                              color: M2yCam.metin(context),
                            ),
                          ),
                          const SizedBox(height: M2yCam.boslukXxs),
                          SelectionArea(
                            child: Text(
                              '@${gFFI.userModel.userName.value}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: M2yCam.yaziGovde,
                                color: M2yCam.ikincil(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ));
  }

  Widget? _buildUserAvatar() {
    // Resolve relative avatar path at display time
    final avatar =
        bind.mainResolveAvatarUrl(avatar: gFFI.userModel.avatar.value);
    return buildAvatarWidget(
      avatar: avatar,
      size: M2yCam.hesapAvatarBoyutu,
    );
  }
}

class _Checkbox extends StatefulWidget {
  final String label;
  final bool Function() getValue;
  final Future<void> Function(bool) setValue;

  const _Checkbox(
      {Key? key,
      required this.label,
      required this.getValue,
      required this.setValue})
      : super(key: key);

  @override
  State<_Checkbox> createState() => _CheckboxState();
}

class _CheckboxState extends State<_Checkbox> {
  var value = false;

  @override
  initState() {
    super.initState();
    value = widget.getValue();
  }

  @override
  Widget build(BuildContext context) {
    onChanged(bool b) async {
      await widget.setValue(b);
      setState(() {
        value = widget.getValue();
      });
    }

    return M2yAyarSatiri(
      etiket: translate(widget.label),
      onTap: () => onChanged(!value),
      denetim: M2yAnahtar(
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class _Plugin extends StatefulWidget {
  const _Plugin({Key? key}) : super(key: key);

  @override
  State<_Plugin> createState() => _PluginState();
}

class _PluginState extends State<_Plugin> {
  @override
  Widget build(BuildContext context) {
    bind.pluginListReload();
    final scrollController = ScrollController();
    return ChangeNotifierProvider.value(
      value: pluginManager,
      child: Consumer<PluginManager>(builder: (context, model, child) {
        return ListView(
          controller: scrollController,
          children: model.plugins.map((entry) => pluginCard(entry)).toList(),
        ).marginOnly(bottom: M2yCam.boslukLg);
      }),
    );
  }

  Widget pluginCard(PluginInfo plugin) {
    return ChangeNotifierProvider.value(
      value: plugin,
      child: Consumer<PluginInfo>(
        builder: (context, model, child) => DesktopSettingsCard(plugin: model),
      ),
    );
  }

  Widget accountAction() {
    return Obx(() => _Button(
        gFFI.userModel.userName.value.isEmpty
            ? 'Login'
            : '${translate('Logout')} (${gFFI.userModel.accountLabelWithHandle})',
        () => {
              gFFI.userModel.userName.value.isEmpty
                  ? loginDialog()
                  : logOutConfirmDialog()
            }));
  }
}

class _Printer extends StatefulWidget {
  const _Printer({super.key});

  @override
  State<_Printer> createState() => __PrinterState();
}

class __PrinterState extends State<_Printer> {
  @override
  Widget build(BuildContext context) {
    final scrollController = ScrollController();
    return ListView(controller: scrollController, children: [
      outgoing(context),
      incoming(context),
    ]).marginOnly(bottom: M2yCam.boslukLg);
  }

  Widget outgoing(BuildContext context) {
    final isSupportPrinterDriver =
        bind.mainGetCommonSync(key: 'is-support-printer-driver') == 'true';
    final tipStyle = TextStyle(
      fontSize: M2yCam.yaziGovde,
      color: M2yCam.metin(context),
    );

    Widget tipOsNotSupported() {
      return Align(
        alignment: Alignment.topLeft,
        child: Text(translate('printer-os-requirement-tip'), style: tipStyle),
      );
    }

    Widget tipClientNotInstalled() {
      return Align(
        alignment: Alignment.topLeft,
        child: Text(
          translate('printer-requires-installed-{$appName}-client-tip'),
          style: tipStyle,
        ),
      );
    }

    Widget tipPrinterNotInstalled() {
      final failedMsg = ''.obs;
      platformFFI.registerEventHandler(
          'install-printer-res', 'install-printer-res', (evt) async {
        if (evt['success'] as bool) {
          setState(() {});
        } else {
          failedMsg.value = evt['msg'] as String;
        }
      }, replace: true);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(
            () => failedMsg.value.isNotEmpty
                ? Offstage()
                : Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      translate('printer-{$appName}-not-installed-tip'),
                      style: tipStyle,
                    ).marginOnly(bottom: M2yCam.boslukSm),
                  ),
          ),
          Obx(
            () => failedMsg.value.isEmpty
                ? Offstage()
                : Align(
                    alignment: Alignment.topLeft,
                    child: Text(failedMsg.value,
                            style: DefaultTextStyle.of(context)
                                .style
                                .copyWith(color: Colors.red))
                        .marginOnly(bottom: M2yCam.boslukSm)),
          ),
          _Button('Install {$appName} Printer', () {
            failedMsg.value = '';
            bind.mainSetCommon(key: 'install-printer', value: '');
          })
        ],
      );
    }

    Widget tipReady() {
      return Align(
        alignment: Alignment.topLeft,
        child: Text(translate('printer-{$appName}-ready-tip'), style: tipStyle),
      );
    }

    final installed = bind.mainIsInstalled();
    // `is-printer-installed` may fail, but it's rare case.
    // Add additional error message here if it's really needed.
    final isPrinterInstalled =
        bind.mainGetCommonSync(key: 'is-printer-installed') == 'true';

    final List<Widget> children = [];
    if (!isSupportPrinterDriver) {
      children.add(tipOsNotSupported());
    } else {
      children.addAll([
        if (!installed) tipClientNotInstalled(),
        if (installed && !isPrinterInstalled) tipPrinterNotInstalled(),
        if (installed && isPrinterInstalled) tipReady()
      ]);
    }
    return _Card(title: 'Outgoing Print Jobs', children: children);
  }

  Widget incoming(BuildContext context) {
    onRadioChanged(String value) async {
      await bind.mainSetLocalOption(
          key: kKeyPrinterIncomingJobAction, value: value);
      setState(() {});
    }

    PrinterOptions printerOptions = PrinterOptions.load();
    return _Card(title: 'Incoming Print Jobs', children: [
      _Radio(context,
          value: kValuePrinterIncomingJobDismiss,
          groupValue: printerOptions.action,
          label: 'Dismiss',
          onChanged: onRadioChanged),
      _Radio(context,
          value: kValuePrinterIncomingJobDefault,
          groupValue: printerOptions.action,
          label: 'use-the-default-printer-tip',
          onChanged: onRadioChanged),
      _Radio(context,
          value: kValuePrinterIncomingJobSelected,
          groupValue: printerOptions.action,
          label: 'use-the-selected-printer-tip',
          onChanged: onRadioChanged),
      if (printerOptions.printerNames.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(
            left: M2yCam.boslukLg,
            top: M2yCam.boslukXs,
            bottom: M2yCam.boslukXs,
          ),
          child: ComboBox(
            initialKey: printerOptions.printerName,
            keys: printerOptions.printerNames,
            values: printerOptions.printerNames,
            enabled: printerOptions.action == kValuePrinterIncomingJobSelected,
            onChanged: (value) async {
              await bind.mainSetLocalOption(
                  key: kKeyPrinterSelected, value: value);
              setState(() {});
            },
          ),
        ),
      _OptionCheckBox(
        context,
        'auto-print-tip',
        kKeyPrinterAllowAutoPrint,
        isServer: false,
        enabled: printerOptions.action != kValuePrinterIncomingJobDismiss,
      )
    ]);
  }
}

class _About extends StatefulWidget {
  const _About({Key? key}) : super(key: key);

  @override
  State<_About> createState() => _AboutState();
}

/// Hakkında kutusu: ürün kimliği, altyapı/telif notu (AGPL gereği korunur) ve M²Y imzası.
/// "M²Y" tıklanınca mehmetmesut.com açılır.
Widget _m2yHakkindaKutusu(BuildContext context, String license) {
  final kucuk = TextStyle(
    fontSize: M2yCam.yaziKucuk,
    color: M2yCam.metin(context),
  );
  final soluk = TextStyle(
    fontSize: M2yCam.yaziKucuk,
    color: M2yCam.ikincil(context),
  );
  final baglanti = TextStyle(
    color: M2yCam.vurgu(context),
    decoration: TextDecoration.underline,
  );
  Widget link(String metin, String url, {TextStyle? stil}) => InkWell(
        onTap: () => launchUrlString(url),
        child: Text(metin, style: (stil ?? const TextStyle()).merge(baglanti)),
      );
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'M2YDesk',
        style: TextStyle(
          fontSize: M2yCam.yaziBaslik,
          fontWeight: FontWeight.w600,
          color: M2yCam.metin(context),
        ),
      ),
      Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text('M2Y Software · Uzaktan erişim ve destek çözümü · ', style: kucuk),
        link('desk.mehmetmesut.com', 'https://desk.mehmetmesut.com',
            stil: kucuk),
      ]),
      const SizedBox(height: M2yCam.boslukSm),
      SelectionArea(
        child: Text(
          'Açık kaynak RustDesk altyapısı üzerine geliştirilmiştir.\n'
          'RustDesk © ${DateTime.now().year} Purslane Tech Pte. Ltd. · AGPL-3.0 lisansı'
          '${license.isEmpty ? '' : '\n$license'}',
          style: soluk,
        ),
      ),
      const SizedBox(height: M2yCam.boslukMd),
      Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(
          'Yeşil Dönüşüm Mühendisi © Creator ',
          style: TextStyle(
            fontSize: M2yCam.yaziGovde,
            color: M2yCam.metin(context),
          ),
        ),
        link('M²Y', 'https://mehmetmesut.com',
            stil: const TextStyle(
              fontSize: M2yCam.yaziGovde,
              fontWeight: FontWeight.w700,
            )),
      ]),
      Text('Mehmet Mesut YILMAZ', style: soluk),
    ],
  );
}

class _AboutState extends State<_About> {
  @override
  Widget build(BuildContext context) {
    return futureBuilder(future: () async {
      final license = await bind.mainGetLicense();
      final version = await bind.mainGetVersion();
      final buildDate = await bind.mainGetBuildDate();
      final fingerprint = await bind.mainGetFingerprint();
      return {
        'license': license,
        'version': version,
        'buildDate': buildDate,
        'fingerprint': fingerprint
      };
    }(), hasData: (data) {
      final license = data['license'].toString();
      final version = data['version'].toString();
      final buildDate = data['buildDate'].toString();
      final fingerprint = data['fingerprint'].toString();
      final bodyStyle = TextStyle(
        fontSize: M2yCam.yaziGovde,
        color: M2yCam.metin(context),
      );
      final linkStyle = TextStyle(
        fontSize: M2yCam.yaziGovde,
        color: M2yCam.vurgu(context),
        decoration: TextDecoration.underline,
      );
      final scrollController = ScrollController();
      return SingleChildScrollView(
        controller: scrollController,
        child: _Card(title: translate('About RustDesk'), children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectionArea(
                  child: Text('${translate('Version')}: $version',
                          style: bodyStyle)
                      .marginSymmetric(vertical: M2yCam.boslukXs)),
              SelectionArea(
                  child: Text('${translate('Build Date')}: $buildDate',
                          style: bodyStyle)
                      .marginSymmetric(vertical: M2yCam.boslukXs)),
              if (!isWeb)
                SelectionArea(
                    child: Text('${translate('Fingerprint')}: $fingerprint',
                            style: bodyStyle)
                        .marginSymmetric(vertical: M2yCam.boslukXs)),
              // M2YDesk: bağlantılar kendi sitemize; kaynak kodu bağlantısı AGPL-3.0 gereği.
              for (final b in const [
                (
                  'Gizlilik Politikası',
                  'https://desk.mehmetmesut.com/gizlilik-politikasi'
                ),
                ('KVKK Aydınlatma Metni', 'https://desk.mehmetmesut.com/kvkk'),
                ('Web sitesi', 'https://desk.mehmetmesut.com'),
                (
                  'Kaynak kodu (AGPL-3.0)',
                  'https://github.com/mehmetmesut/M2YDesk'
                ),
              ])
                InkWell(
                    onTap: () => launchUrlString(b.$2),
                    child: Text(b.$1, style: linkStyle)
                        .marginSymmetric(vertical: M2yCam.boslukXs)),
              // Sade bilgi kutusu (renkli pano yerine): kaynak ve telif, altta M²Y imzası.
              Container(
                decoration: BoxDecoration(
                  color: M2yCam.girisDolgusu(context),
                  border: Border.all(color: M2yCam.girisKenari(context)),
                  borderRadius: BorderRadius.circular(M2yCam.yaricapSatir),
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: M2yCam.ayarKartDikeyDolgu,
                  horizontal: M2yCam.boslukMd,
                ),
                child: _m2yHakkindaKutusu(context, license),
              ).marginSymmetric(vertical: M2yCam.boslukSm)
            ],
          )
        ]),
      ).marginOnly(bottom: M2yCam.boslukLg);
    });
  }
}

//#endregion

//#region components

Widget _ayarKapsayici(Widget child) {
  return Align(
    alignment: Alignment.topLeft,
    child: Padding(
      padding: const EdgeInsets.only(
        left: M2yCam.boslukMd,
        right: M2yCam.boslukMd,
        top: M2yCam.boslukSm,
      ),
      child: ConstrainedBox(
        constraints:
            const BoxConstraints(maxWidth: M2yCam.ayarKartMaksGenislik),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}

ButtonStyle _ayarDugmeStili([ButtonStyle? ekStil]) {
  final temel = ElevatedButton.styleFrom(
    minimumSize: const Size(0, M2yCam.ayarDugmeYuksekligi),
    maximumSize: const Size(double.infinity, M2yCam.ayarDugmeYuksekligi),
    padding: const EdgeInsets.symmetric(horizontal: M2yCam.ayarDugmeYatayDolgu),
    textStyle: TextStyle(
        fontFamily: kM2yFontFamily,
        fontFamilyFallback: kM2yFontFallback,
        fontSize: M2yCam.yaziGovde),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.compact,
  );
  return ekStil == null ? temel : ekStil.merge(temel);
}

/// Başlıksız kart: her satırda etiket solda, denetim sağda.
// ignore: non_constant_identifier_names
Widget _SatirKart(List<Widget> satirlar) => _ayarKapsayici(
      Builder(
        builder: (context) => Container(
          padding: const EdgeInsets.symmetric(
            horizontal: M2yCam.boslukXs,
            vertical: M2yCam.boslukXs,
          ),
          decoration: M2yCam.yuzeyDekor(
            context,
            radius: M2yCam.yaricapAyarKart,
          ).copyWith(boxShadow: M2yCam.kabartma(context)),
          child: Column(mainAxisSize: MainAxisSize.min, children: satirlar),
        ),
      ),
    );

// ignore: non_constant_identifier_names
Widget _Satir(String baslik, Widget denetim) =>
    M2yAyarSatiri(etiket: translate(baslik), denetim: denetim);

// ignore: non_constant_identifier_names
Widget _Card({
  required String title,
  List<Widget> children = const [],
  List<Widget>? title_suffix,
  Widget? yan,
}) {
  return _ayarKapsayici(
    Builder(
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: M2yCam.ayarKartYatayDolgu,
          vertical: M2yCam.ayarKartDikeyDolgu,
        ),
        decoration: M2yCam.yuzeyDekor(
          context,
          radius: M2yCam.yaricapAyarKart,
        ).copyWith(boxShadow: M2yCam.kabartma(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.only(
                bottom: children.isNotEmpty ? M2yCam.boslukXs : 0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      translate(title),
                      textAlign: TextAlign.start,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: M2yCam.yaziGovde,
                        fontWeight: FontWeight.w600,
                        color: M2yCam.ikincil(context),
                      ),
                    ),
                  ),
                  ...?title_suffix,
                  if (yan != null) ...[
                    const SizedBox(width: M2yCam.boslukMd),
                    yan,
                  ],
                ],
              ),
            ),
            for (int i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: M2yCam.boslukXxs),
              children[i],
            ],
          ],
        ),
      ),
    ),
  );
}

// ignore: non_constant_identifier_names
Widget _OptionCheckBox(
  BuildContext context,
  String label,
  String key, {
  Function(bool)? update,
  bool reverse = false,
  bool enabled = true,
  Icon? checkedIcon,
  bool? fakeValue,
  bool isServer = true,
  bool Function()? optGetter,
  Future<void> Function(String, bool)? optSetter,
  Widget? ara,
}) {
  getOpt() => optGetter != null
      ? optGetter()
      : (isServer
          ? mainGetBoolOptionSync(key)
          : mainGetLocalBoolOptionSync(key));
  bool value = getOpt();
  final isOptFixed = isOptionFixed(key);
  if (reverse) value = !value;
  var ref = value.obs;
  onChanged(bool option) async {
    if (reverse) option = !option;
    final setter =
        optSetter ?? (isServer ? mainSetBoolOption : mainSetLocalBoolOption);
    await setter(key, option);
    final readOption = getOpt();
    if (reverse) {
      ref.value = !readOption;
    } else {
      ref.value = readOption;
    }
    update?.call(readOption);
  }

  if (fakeValue != null) {
    ref.value = fakeValue;
    enabled = false;
  }

  final etkin = enabled && !isOptFixed;
  return Obx(
    () => M2yAyarSatiri(
      onSimge: ref.value && checkedIcon != null ? checkedIcon : null,
      etiket: translate(label),
      ara: ara,
      etkin: etkin,
      onTap: etkin
          ? () {
              onChanged(!ref.value);
            }
          : null,
      denetim: M2yAnahtar(
        value: ref.value,
        onChanged: etkin ? onChanged : null,
      ),
    ),
  );
}

// ignore: non_constant_identifier_names
Widget _Radio<T>(BuildContext context,
    {required T value,
    required T groupValue,
    required String label,
    required Function(T value)? onChanged,
    bool autoNewLine = true}) {
  final onChange2 = onChanged != null
      ? (T? value) {
          if (value != null) {
            onChanged(value);
          }
        }
      : null;
  final etkin = onChange2 != null;
  return Material(
    type: MaterialType.transparency,
    child: InkWell(
      borderRadius: BorderRadius.circular(M2yCam.yaricapSatirVurgu),
      hoverColor: M2yCam.girisDolgusu(context),
      onTap: etkin ? () => onChange2(value) : null,
      child: ConstrainedBox(
        constraints:
            const BoxConstraints(minHeight: M2yCam.radyoSatirYuksekligi),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: M2yCam.boslukXs),
          child: Row(
            children: [
              Radio<T>(
                value: value,
                groupValue: groupValue,
                onChanged: onChange2,
                visualDensity:
                    const VisualDensity(horizontal: -4, vertical: -4),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              const SizedBox(width: M2yCam.boslukXs),
              Expanded(
                child: Text(
                  translate(label),
                  maxLines: autoNewLine ? null : 1,
                  overflow: autoNewLine ? null : TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: M2yCam.yaziGovde,
                    color: etkin
                        ? M2yCam.metin(context)
                        : M2yCam.metin(context)
                            .withOpacity(M2yCam.devreDisiOpaklik),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class WaylandCard extends StatefulWidget {
  const WaylandCard({Key? key}) : super(key: key);

  @override
  State<WaylandCard> createState() => _WaylandCardState();
}

class _WaylandCardState extends State<WaylandCard> {
  final restoreTokenKey = 'wayland-restore-token';
  static const _kClearShortcutsInhibitorEventKey =
      'clear-gnome-shortcuts-inhibitor-permission-res';
  final _clearShortcutsInhibitorFailedMsg = ''.obs;
  // Don't show the shortcuts permission reset button for now.
  // Users can change it manually:
  //   "Settings" -> "Apps" -> "RustDesk" -> "Permissions" -> "Inhibit Shortcuts".
  // For resetting(clearing) the permission from the portal permission store, you can
  // use (replace <desktop-id> with the RustDesk desktop file ID):
  //   busctl --user call org.freedesktop.impl.portal.PermissionStore \
  //   /org/freedesktop/impl/portal/PermissionStore org.freedesktop.impl.portal.PermissionStore \
  //   DeletePermission sss "gnome" "shortcuts-inhibitor" "<desktop-id>"
  // On a native install this is typically "rustdesk.desktop"; on Flatpak it is usually
  // the exported desktop ID derived from the Flatpak app-id (e.g. "com.rustdesk.RustDesk.desktop").
  //
  // We may add it back in the future if needed.
  final showResetInhibitorPermission = false;

  @override
  void initState() {
    super.initState();
    if (showResetInhibitorPermission) {
      platformFFI.registerEventHandler(
          _kClearShortcutsInhibitorEventKey, _kClearShortcutsInhibitorEventKey,
          (evt) async {
        if (!mounted) return;
        if (evt['success'] == true) {
          setState(() {});
        } else {
          _clearShortcutsInhibitorFailedMsg.value =
              evt['msg'] as String? ?? 'Unknown error';
        }
      });
    }
  }

  @override
  void dispose() {
    if (showResetInhibitorPermission) {
      platformFFI.unregisterEventHandler(
          _kClearShortcutsInhibitorEventKey, _kClearShortcutsInhibitorEventKey);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return futureBuilder(
      future: bind.mainHandleWaylandScreencastRestoreToken(
          key: restoreTokenKey, value: "get"),
      hasData: (restoreToken) {
        final hasShortcutsPermission = showResetInhibitorPermission &&
            bind.mainGetCommonSync(
                    key: "has-gnome-shortcuts-inhibitor-permission") ==
                "true";

        final children = [
          if (restoreToken.isNotEmpty)
            _buildClearScreenSelection(context, restoreToken),
          if (hasShortcutsPermission)
            _buildClearShortcutsInhibitorPermission(context),
        ];
        return Offstage(
          offstage: children.isEmpty,
          child: _Card(title: 'Wayland', children: children),
        );
      },
    );
  }

  Widget _buildClearScreenSelection(BuildContext context, String restoreToken) {
    onConfirm() async {
      final msg = await bind.mainHandleWaylandScreencastRestoreToken(
          key: restoreTokenKey, value: "clear");
      gFFI.dialogManager.dismissAll();
      if (msg.isNotEmpty) {
        msgBox(gFFI.sessionId, 'custom-nocancel', 'Error', msg, '',
            gFFI.dialogManager);
      } else {
        setState(() {});
      }
    }

    showConfirmMsgBox() => msgBoxCommon(
            gFFI.dialogManager,
            'Confirmation',
            Text(
              translate('confirm_clear_Wayland_screen_selection_tip'),
            ),
            [
              dialogButton('OK', onPressed: onConfirm),
              dialogButton('Cancel',
                  onPressed: () => gFFI.dialogManager.dismissAll())
            ]);

    return _Button(
      'Clear Wayland screen selection',
      showConfirmMsgBox,
      tip: 'clear_Wayland_screen_selection_tip',
      style: ButtonStyle(
        backgroundColor: MaterialStateProperty.all<Color>(
            Theme.of(context).colorScheme.error.withOpacity(0.75)),
      ),
    );
  }

  Widget _buildClearShortcutsInhibitorPermission(BuildContext context) {
    onConfirm() {
      _clearShortcutsInhibitorFailedMsg.value = '';
      bind.mainSetCommon(
          key: "clear-gnome-shortcuts-inhibitor-permission", value: "");
      gFFI.dialogManager.dismissAll();
    }

    showConfirmMsgBox() => msgBoxCommon(
            gFFI.dialogManager,
            'Confirmation',
            Text(
              translate('confirm-clear-shortcuts-inhibitor-permission-tip'),
            ),
            [
              dialogButton('OK', onPressed: onConfirm),
              dialogButton('Cancel',
                  onPressed: () => gFFI.dialogManager.dismissAll())
            ]);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Obx(
        () => _clearShortcutsInhibitorFailedMsg.value.isEmpty
            ? Offstage()
            : Align(
                alignment: Alignment.topLeft,
                child: Text(_clearShortcutsInhibitorFailedMsg.value,
                        style: DefaultTextStyle.of(context)
                            .style
                            .copyWith(color: Colors.red))
                    .marginOnly(bottom: M2yCam.boslukSm)),
      ),
      _Button(
        'Reset keyboard shortcuts permission',
        showConfirmMsgBox,
        tip: 'clear-shortcuts-inhibitor-permission-tip',
        style: ButtonStyle(
          backgroundColor: MaterialStateProperty.all<Color>(
              Theme.of(context).colorScheme.error.withOpacity(0.75)),
        ),
      ),
    ]);
  }
}

// ignore: non_constant_identifier_names
Widget _Button(String label, Function() onPressed,
    {bool enabled = true, String? tip, ButtonStyle? style}) {
  final button = ElevatedButton(
    onPressed: enabled ? onPressed : null,
    style: _ayarDugmeStili(style),
    child: Text(
      translate(label),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
  );
  if (tip == null) {
    return button;
  }
  return Tooltip(message: translate(tip), child: button);
}

// ignore: non_constant_identifier_names
Widget _SubButton(String label, Function() onPressed, [bool enabled = true]) {
  return Padding(
    padding: const EdgeInsets.only(left: M2yCam.boslukLg),
    child: _Button(label, onPressed, enabled: enabled),
  );
}

// ignore: non_constant_identifier_names
Widget _SubLabeledWidget(BuildContext context, String label, Widget child,
    {bool enabled = true}) {
  return Padding(
    padding: const EdgeInsets.only(
      left: M2yCam.boslukLg,
      top: M2yCam.boslukXs,
      bottom: M2yCam.boslukXs,
    ),
    child: Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: M2yCam.boslukSm,
      runSpacing: M2yCam.boslukXs,
      children: [
        Text(
          '${translate(label)}:',
          style: TextStyle(
            fontSize: M2yCam.yaziGovde,
            color: enabled
                ? M2yCam.metin(context)
                : M2yCam.metin(context).withOpacity(M2yCam.devreDisiOpaklik),
          ),
        ),
        child,
      ],
    ),
  );
}

Widget _lock(
  bool locked,
  String label,
  Function() onUnlock,
) {
  return Offstage(
    offstage: !locked,
    child: _ayarKapsayici(
      SizedBox(
        height: M2yCam.ayarDugmeYuksekligi,
        child: ElevatedButton(
          style: _ayarDugmeStili(),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.security_sharp,
                size: M2yCam.ikonOrta,
              ),
              const SizedBox(width: M2yCam.boslukXs),
              Flexible(
                child: Text(
                  translate(label),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          onPressed: () async {
            final unlockPin = bind.mainGetUnlockPin();
            if (unlockPin.isEmpty || isUnlockPinDisabled()) {
              bool checked = await callMainCheckSuperUserPermission();
              if (checked) {
                onUnlock();
              }
            } else {
              checkUnlockPinDialog(unlockPin, onUnlock);
            }
          },
        ),
      ),
    ),
  );
}

_LabeledTextField(
    BuildContext context,
    String label,
    TextEditingController controller,
    String errorText,
    bool enabled,
    bool secure) {
  return Table(
    columnWidths: const {
      0: FixedColumnWidth(150),
      1: FlexColumnWidth(),
    },
    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
    children: [
      TableRow(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Text(
              '${translate(label)}:',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 16,
                color: disabledTextColor(context, enabled),
              ),
            ),
          ),
          TextField(
            controller: controller,
            enabled: enabled,
            obscureText: secure,
            autocorrect: false,
            decoration: InputDecoration(
              errorText: errorText.isNotEmpty ? errorText : null,
            ),
            style: TextStyle(
              color: disabledTextColor(context, enabled),
            ),
          ).workaroundFreezeLinuxMint(),
        ],
      ),
    ],
  ).marginOnly(bottom: 8);
}

class _CountDownButton extends StatefulWidget {
  _CountDownButton({
    Key? key,
    required this.text,
    required this.second,
    required this.onPressed,
  }) : super(key: key);
  final String text;
  final VoidCallback? onPressed;
  final int second;

  @override
  State<_CountDownButton> createState() => _CountDownButtonState();
}

class _CountDownButtonState extends State<_CountDownButton> {
  bool _isButtonDisabled = false;

  late int _countdownSeconds = widget.second;

  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdownTimer() {
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_countdownSeconds <= 0) {
        setState(() {
          _isButtonDisabled = false;
        });
        timer.cancel();
      } else {
        setState(() {
          _countdownSeconds--;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: _ayarDugmeStili(),
      onPressed: _isButtonDisabled
          ? null
          : () {
              widget.onPressed?.call();
              setState(() {
                _isButtonDisabled = true;
                _countdownSeconds = widget.second;
              });
              _startCountdownTimer();
            },
      child: Text(
        _isButtonDisabled ? '$_countdownSeconds s' : translate(widget.text),
      ),
    );
  }
}

//#endregion

//#region dialogs

void changeSocks5Proxy() async {
  var socks = await bind.mainGetSocks();

  String proxy = '';
  String proxyMsg = '';
  String username = '';
  String password = '';
  if (socks.length == 3) {
    proxy = socks[0];
    username = socks[1];
    password = socks[2];
  }
  var proxyController = TextEditingController(text: proxy);
  var userController = TextEditingController(text: username);
  var pwdController = TextEditingController(text: password);
  RxBool obscure = true.obs;

  // proxy settings
  // The following option is a not real key, it is just used for custom client advanced settings.
  const String optionProxyUrl = "proxy-url";
  final isOptFixed = isOptionFixed(optionProxyUrl);

  var isInProgress = false;
  gFFI.dialogManager.show((setState, close, context) {
    submit() async {
      setState(() {
        proxyMsg = '';
        isInProgress = true;
      });
      cancel() {
        setState(() {
          isInProgress = false;
        });
      }

      proxy = proxyController.text.trim();
      username = userController.text.trim();
      password = pwdController.text.trim();

      if (proxy.isNotEmpty) {
        String domainPort = proxy;
        if (domainPort.contains('://')) {
          domainPort = domainPort.split('://')[1];
        }
        proxyMsg = translate(await bind.mainTestIfValidServer(
            server: domainPort, testWithProxy: false));
        if (proxyMsg.isEmpty) {
          // ignore
        } else {
          cancel();
          return;
        }
      }
      await bind.mainSetSocks(
          proxy: proxy, username: username, password: password);
      close();
    }

    return CustomAlertDialog(
      title: Text(translate('Socks5/Http(s) Proxy')),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 500),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (!isMobile)
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 140),
                    child: Align(
                        alignment: Alignment.centerRight,
                        child: Row(
                          children: [
                            Text(
                              translate('Server'),
                            ).marginOnly(right: 4),
                            Tooltip(
                              waitDuration: Duration(milliseconds: 0),
                              message: translate("default_proxy_tip"),
                              child: Icon(
                                Icons.help_outline_outlined,
                                size: 16,
                                color: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.color
                                    ?.withOpacity(0.5),
                              ),
                            ),
                          ],
                        )).marginOnly(right: 10),
                  ),
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      errorText: proxyMsg.isNotEmpty ? proxyMsg : null,
                      labelText: isMobile ? translate('Server') : null,
                      helperText:
                          isMobile ? translate("default_proxy_tip") : null,
                      helperMaxLines: isMobile ? 3 : null,
                    ),
                    controller: proxyController,
                    autofocus: true,
                    enabled: !isOptFixed,
                  ).workaroundFreezeLinuxMint(),
                ),
              ],
            ).marginOnly(bottom: 8),
            Row(
              children: [
                if (!isMobile)
                  ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 140),
                      child: Text(
                        '${translate("Username")}:',
                        textAlign: TextAlign.right,
                      ).marginOnly(right: 10)),
                Expanded(
                  child: TextField(
                    controller: userController,
                    decoration: InputDecoration(
                      labelText: isMobile ? translate('Username') : null,
                    ),
                    enabled: !isOptFixed,
                  ).workaroundFreezeLinuxMint(),
                ),
              ],
            ).marginOnly(bottom: 8),
            Row(
              children: [
                if (!isMobile)
                  ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 140),
                      child: Text(
                        '${translate("Password")}:',
                        textAlign: TextAlign.right,
                      ).marginOnly(right: 10)),
                Expanded(
                  child: Obx(() => TextField(
                        obscureText: obscure.value,
                        decoration: InputDecoration(
                            labelText: isMobile ? translate('Password') : null,
                            suffixIcon: IconButton(
                                onPressed: () => obscure.value = !obscure.value,
                                icon: Icon(obscure.value
                                    ? Icons.visibility_off
                                    : Icons.visibility))),
                        controller: pwdController,
                        enabled: !isOptFixed,
                        maxLength: bind.mainMaxEncryptLen(),
                      ).workaroundFreezeLinuxMint()),
                ),
              ],
            ),
            // NOT use Offstage to wrap LinearProgressIndicator
            if (isInProgress)
              const LinearProgressIndicator().marginOnly(top: 8),
          ],
        ),
      ),
      actions: [
        dialogButton('Cancel', onPressed: close, isOutline: true),
        if (!isOptFixed) dialogButton('OK', onPressed: submit),
      ],
      onSubmit: submit,
      onCancel: close,
    );
  });
}

//#endregion

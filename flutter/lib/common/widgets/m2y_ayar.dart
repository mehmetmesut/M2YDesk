// M2YDesk: masaüstü ayarlar sayfası için ortak cam tasarım bileşenleri.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common/widgets/m2y_cam.dart';

/// Sıkı özel açma/kapama anahtarı (34x18, 14 px top, 120 ms geçiş).
class M2yAnahtar extends StatefulWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  const M2yAnahtar({Key? key, required this.value, required this.onChanged})
      : super(key: key);

  @override
  State<M2yAnahtar> createState() => _M2yAnahtarState();
}

class _M2yAnahtarState extends State<M2yAnahtar> {
  bool _odakli = false;

  void _degistir() => widget.onChanged?.call(!widget.value);

  @override
  Widget build(BuildContext context) {
    final etkin = widget.onChanged != null;
    final vurgu = M2yCam.vurgu(context);
    final top = Container(
      width: M2yCam.anahtarTop,
      height: M2yCam.anahtarTop,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
              color: Color(0x33000000),
              blurRadius: M2yCam.boslukXxs,
              offset: Offset(0, 1)),
        ],
      ),
    );
    return Semantics(
      toggled: widget.value,
      enabled: etkin,
      button: true,
      child: FocusableActionDetector(
        enabled: etkin,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            if (etkin) _degistir();
            return null;
          }),
        },
        onShowFocusHighlight: (v) => setState(() => _odakli = v),
        mouseCursor:
            etkin ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: etkin ? _degistir : null,
          child: Opacity(
            opacity: etkin ? 1.0 : M2yCam.devreDisiOpaklik,
            child: AnimatedContainer(
              duration: M2yCam.anahtarSure,
              curve: Curves.easeInOut,
              width: M2yCam.anahtarGenislik,
              height: M2yCam.anahtarYukseklik,
              padding: const EdgeInsets.all(M2yCam.boslukXxs),
              decoration: BoxDecoration(
                color: widget.value ? vurgu : M2yCam.girisKenari(context),
                borderRadius:
                    BorderRadius.circular(M2yCam.anahtarYukseklik / 2),
                boxShadow: _odakli
                    ? [
                        BoxShadow(
                            color: vurgu.withOpacity(M2yCam.devreDisiOpaklik),
                            spreadRadius: M2yCam.boslukXxs)
                      ]
                    : null,
              ),
              child: AnimatedAlign(
                duration: M2yCam.anahtarSure,
                curve: Curves.easeInOut,
                alignment:
                    widget.value ? Alignment.centerRight : Alignment.centerLeft,
                child: top,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Solda etiket (isteğe bağlı simgeyle), sağda denetim bulunan tıklanabilir ayar satırı.
class M2yAyarSatiri extends StatelessWidget {
  final String? etiket;
  final Widget? etiketWidget;
  final Widget? onSimge;
  final Widget? ara;
  final Widget? denetim;
  final VoidCallback? onTap;
  final bool etkin;

  const M2yAyarSatiri({
    Key? key,
    this.etiket,
    this.etiketWidget,
    this.onSimge,
    this.ara,
    this.denetim,
    this.onTap,
    this.etkin = true,
  })  : assert(etiket != null || etiketWidget != null),
        super(key: key);

  @override
  Widget build(BuildContext context) {
    final renk = etkin
        ? M2yCam.metin(context)
        : M2yCam.metin(context).withOpacity(M2yCam.devreDisiOpaklik);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(M2yCam.yaricapSatirVurgu),
        hoverColor: M2yCam.girisDolgusu(context),
        onTap: etkin ? onTap : null,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: M2yCam.ayarSatirYuksekligi),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: M2yCam.boslukSm, vertical: M2yCam.boslukXxs),
            child: Row(children: [
              if (onSimge != null) ...[
                onSimge!,
                const SizedBox(width: M2yCam.boslukSm),
              ],
              Expanded(
                child: etiketWidget ??
                    Text(etiket!,
                        style:
                            TextStyle(fontSize: M2yCam.yaziGovde, color: renk)),
              ),
              if (ara != null) ...[
                const SizedBox(width: M2yCam.boslukSm),
                ara!,
              ],
              if (denetim != null) ...[
                const SizedBox(width: M2yCam.boslukMd),
                denetim!,
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// Sol sekme çubuğundaki hap biçimli ayar sekmesi.
class M2yAyarSekmesi extends StatelessWidget {
  final bool secili;
  final IconData simge;
  final String etiket;
  final VoidCallback onTap;

  const M2yAyarSekmesi({
    Key? key,
    required this.secili,
    required this.simge,
    required this.etiket,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(M2yCam.yaricapKontrol);
    final vurgu = M2yCam.vurgu(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          M2yCam.boslukSm, 0, M2yCam.boslukSm, M2yCam.boslukXxs),
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          height: M2yCam.satirYuksekligi,
          decoration: BoxDecoration(
            color: secili
                ? vurgu.withOpacity(M2yCam.vurguDolguOpaklik)
                : Colors.transparent,
            borderRadius: radius,
          ),
          child: InkWell(
            borderRadius: radius,
            hoverColor:
                secili ? Colors.transparent : M2yCam.girisDolgusu(context),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: M2yCam.sekmeYatayDolgu),
              child: Row(children: [
                Icon(simge,
                    size: M2yCam.ikonOrta,
                    color: secili ? vurgu : M2yCam.ikincil(context)),
                const SizedBox(width: M2yCam.boslukSm),
                Expanded(
                  child: Text(
                    etiket,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: M2yCam.yaziGovde,
                      fontWeight: secili ? FontWeight.w600 : FontWeight.w400,
                      color: secili ? vurgu : M2yCam.metin(context),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kısa seçenek gruplarını en az 170 px sütunlarla yatayda saran ızgara.
class M2ySecenekIzgara extends StatelessWidget {
  final List<Widget> ogeler;
  final double enAz;
  final int enCok;
  const M2ySecenekIzgara({
    Key? key,
    required this.ogeler,
    this.enAz = M2yCam.ayarSecenekMinGenislik,
    this.enCok = 4,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (ogeler.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, constraints) {
      const aralik = M2yCam.boslukXs;
      final maxW = constraints.maxWidth;
      if (maxW <= 0) return const SizedBox.shrink();
      final maxSutun = ogeler.length < enCok ? ogeler.length : enCok;
      var sutun =
          ((maxW + aralik) / (enAz + aralik)).floor().clamp(1, maxSutun);
      // Dört seçenek 3+1 yerine 2×2 dizilir.
      if (sutun == 3 && ogeler.length == 4) sutun = 2;
      final w = ((maxW - aralik * (sutun - 1)) / sutun).clamp(0.0, maxW);
      return Wrap(
        spacing: aralik,
        runSpacing: M2yCam.boslukXxs,
        children: [for (final o in ogeler) SizedBox(width: w, child: o)],
      );
    });
  }
}

/// İki–dört kısa seçenek için tek satırlık parçalı seçici (ör. Açık | Koyu | Sistem).
class M2yParcaliSecici extends StatelessWidget {
  final Map<String, String> secenekler;
  final String secili;
  final ValueChanged<String>? onChanged;

  const M2yParcaliSecici({
    Key? key,
    required this.secenekler,
    required this.secili,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(M2yCam.yaricapKontrol);
    final vurgu = M2yCam.vurgu(context);
    return Opacity(
      opacity: onChanged == null ? M2yCam.devreDisiOpaklik : 1,
      child: Container(
        height: M2yCam.ayarDugmeYuksekligi,
        padding: const EdgeInsets.all(M2yCam.boslukXxs),
        decoration: BoxDecoration(
          color: M2yCam.girisDolgusu(context),
          borderRadius: radius,
          border: Border.all(color: M2yCam.girisKenari(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final e in secenekler.entries)
              Semantics(
                button: true,
                inMutuallyExclusiveGroup: true,
                selected: e.key == secili,
                child: Material(
                  color: e.key == secili ? vurgu : Colors.transparent,
                  borderRadius: radius,
                  child: InkWell(
                    borderRadius: radius,
                    onTap: onChanged == null ? null : () => onChanged!(e.key),
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                          horizontal: M2yCam.sekmeYatayDolgu),
                      child: Text(
                        e.value,
                        style: TextStyle(
                          fontSize: M2yCam.yaziGovde,
                          color: e.key == secili
                              ? Colors.white
                              : M2yCam.ikincil(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

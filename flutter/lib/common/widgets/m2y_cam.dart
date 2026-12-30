// M2YDesk: cam yüzey (Liquid Glass) tasarım belirteçleri ve ortak bileşenler.
// Tüm sürümlerde (Hızlı Destek, tam masaüstü, Android) açık/koyu temaya uyumlu ortak görsel dil.
import 'dart:ui';

import 'package:flutter/material.dart';

/// Açık veya koyu tema için cam yüzey renk paleti (Bağlamsız tema tanımlarında da kullanılır).
class M2yCamPalet {
  final Color zeminUst;
  final Color zeminAlt;
  final Color kureSolUst;
  final Color kureSagAlt;
  final Color yuzey;
  final Color kenar;
  final Color icCizgi;
  final Color golge;
  final Color metin;
  final Color ikincil;
  final Color vurgu;
  final Color girisDolgusu;
  final Color girisKenari;

  const M2yCamPalet({
    required this.zeminUst,
    required this.zeminAlt,
    required this.kureSolUst,
    required this.kureSagAlt,
    required this.yuzey,
    required this.kenar,
    required this.icCizgi,
    required this.golge,
    required this.metin,
    required this.ikincil,
    required this.vurgu,
    required this.girisDolgusu,
    required this.girisKenari,
  });
}

/// Cam yüzey tasarım belirteçleri ve parlaklığa göre renk yardımcıları.
class M2yCam {
  M2yCam._();

  static const double bulaniklik = 12.0;

  // Oval dil: 32-34 px yüksekliğindeki denetimler tam hap biçimini alır.
  static const double yaricapKart = 20.0;
  static const double yaricapKontrol = 17.0;
  static const double yaricapMenu = 14.0;
  static const double yaricapSatir = 13.0;

  static const double boslukXs = 4.0;
  static const double boslukSm = 8.0;
  static const double boslukMd = 12.0;
  static const double boslukLg = 16.0;
  static const double boslukXl = 24.0;

  static const double kontrolYuksekligi = 32.0;
  static const double baglantiYuksekligi = 34.0;
  static const double satirYuksekligi = 32.0;
  static const double ayarSatirYuksekligi = 28.0;
  static const double solSutunGenisligi = 196.0;
  static const double yanPanelGenisligi = 168.0;
  static const double tabloBaslikYuksekligi = 28.0;
  static const double sekmeYuksekligi = 28.0;
  static const double sekmeYatayDolgu = 10.0;
  static const double satirDugmeYuksekligi = 26.0;
  static const double cizgiKalinligi = 1.0;
  static const double durumNoktaBoyutu = 8.0;
  static const double etiketNoktaBoyutu = 6.0;
  static const double ikonKucuk = 14.0;
  static const double ikonOrta = 16.0;
  static const double yaziKucuk = 12.0;
  static const double yaziGovde = 13.0;
  static const double yaziBaslik = 15.0;
  static const double yaziDeger = 17.0;

  // Ayarlar sayfası ölçüleri
  static const double boslukXxs = 2.0;
  static const double yaricapAyarKart = 16.0;
  static const double yaricapSatirVurgu = 8.0;
  static const double ayarKartMaksGenislik = 720.0;
  static const double ayarKartYatayDolgu = 14.0;
  static const double ayarKartDikeyDolgu = 10.0;
  static const double ayarDugmeYuksekligi = 30.0;
  static const double ayarDugmeYatayDolgu = 14.0;
  static const double radyoSatirYuksekligi = 30.0;
  static const double ayarSecenekMinGenislik = 170.0;
  static const double ayarAnahtarMinGenislik = 240.0;
  static const double ayarDropdownKisa = 220.0;
  static const double ayarDropdownUzun = 260.0;
  static const double ayarKisaGirisGenislik = 95.0;
  static const double webBaslikYuksekligi = 62.0;
  static const double hesapAvatarBoyutu = 44.0;
  static const double anahtarGenislik = 34.0;
  static const double anahtarYukseklik = 18.0;
  static const double anahtarTop = 14.0;
  static const double vurguDolguOpaklik = 0.14;
  static const double devreDisiOpaklik = 0.45;
  static const Duration anahtarSure = Duration(milliseconds: 120);

  static const double golgeBulaniklik = 16.0;
  static const Offset golgeKayma = Offset(0, 4);

  /// Açık tema paleti.
  static const M2yCamPalet acik = M2yCamPalet(
    zeminUst: Color(0xFFEEF3FB),
    zeminAlt: Color(0xFFE3EAF6),
    kureSolUst: Color(0x1A2563EB), // #2563EB %10
    kureSagAlt: Color(0x147C5CFF), // #7C5CFF %8
    yuzey: Color(0xE0FFFFFF), // beyaz %88 (gölge yüzeyin altından sızmasın)
    kenar: Color(0xB3FFFFFF), // beyaz %70
    icCizgi: Color(0x0F0F172A), // #0F172A %6
    golge: Color(0x1A1E3A8A), // gece mavisi %10
    metin: Color(0xFF172033),
    ikincil: Color(0xFF526176),
    vurgu: Color(0xFF2563EB),
    girisDolgusu: Color(0x8CFFFFFF), // beyaz %55
    girisKenari: Color(0x1A0F172A), // #0F172A %10
  );

  /// Koyu tema paleti.
  static const M2yCamPalet koyu = M2yCamPalet(
    zeminUst: Color(0xFF0E1320),
    zeminAlt: Color(0xFF141B2D),
    kureSolUst: Color(0x2E2563EB), // #2563EB %18
    kureSagAlt: Color(0x247C5CFF), // #7C5CFF %14
    yuzey: Color(0xD91A2338), // #1A2338 %85
    kenar: Color(0x2E7DA8FF), // buz mavisi %18
    icCizgi: Color(0x0AFFFFFF), // beyaz %4
    golge: Color(0x47000000), // siyah %28
    metin: Color(0xFFF1F5F9),
    ikincil: Color(0xFFA3AEC0),
    vurgu: Color(0xFF3B82F6),
    girisDolgusu: Color(0x0FFFFFFF), // beyaz %6
    girisKenari: Color(0x24FFFFFF), // beyaz %14
  );

  static bool koyuMu(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static M2yCamPalet palet(BuildContext context) => koyuMu(context) ? koyu : acik;

  static Color yuzey(BuildContext context) => palet(context).yuzey;
  static Color kenar(BuildContext context) => palet(context).kenar;
  static Color icCizgi(BuildContext context) => palet(context).icCizgi;
  static Color golge(BuildContext context) => palet(context).golge;
  static Color metin(BuildContext context) => palet(context).metin;
  static Color ikincil(BuildContext context) => palet(context).ikincil;
  static Color vurgu(BuildContext context) => palet(context).vurgu;
  static Color girisDolgusu(BuildContext context) => palet(context).girisDolgusu;
  static Color girisKenari(BuildContext context) => palet(context).girisKenari;

  static BoxShadow golgeStili(BuildContext context) => BoxShadow(
        color: palet(context).golge,
        blurRadius: golgeBulaniklik,
        offset: golgeKayma,
      );

  /// Kabartma (3B) hissi: geniş yumuşak gölge + yüzeye yakın keskin gölge.
  static List<BoxShadow> kabartma(BuildContext context) {
    final g = palet(context).golge;
    return [
      BoxShadow(
        color: g,
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
      BoxShadow(
        color: g.withOpacity((g.opacity * 1.6).clamp(0.0, 1.0)),
        blurRadius: 3,
        offset: const Offset(0, 1),
      ),
    ];
  }

  /// Yarı saydam cam yüzey dekorasyonu; [ton] verilirse duruma göre ~%8 harmanlanır.
  static BoxDecoration yuzeyDekor(
    BuildContext context, {
    double radius = yaricapKart,
    Color? ton,
  }) {
    final p = palet(context);
    final dolgu =
        ton == null ? p.yuzey : Color.alphaBlend(ton.withOpacity(0.08), p.yuzey);
    final cerceve =
        ton == null ? p.kenar : Color.alphaBlend(ton.withOpacity(0.25), p.kenar);
    // Üst kenarda hafif ışık: camın kalınlık hissi (kırılma efekti Flutter'da yok, bununla yaklaşılır).
    final isik = Color.alphaBlend(p.kenar.withOpacity(p.kenar.opacity * 0.35), dolgu);
    // Alt kenarda hafif koyulaşma: yüzey dışbükey (kabarık) görünür.
    final alt = Color.alphaBlend(p.golge.withOpacity(p.golge.opacity * 0.12), dolgu);
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0, 0.45, 1],
        colors: [isik, dolgu, alt],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: cerceve, width: 1),
    );
  }
}

/// Yumuşak geçişli zemin ve iki durağan ışık küresi; sade `Container(color: ...)` yerine geçer.
class M2yCamZemin extends StatelessWidget {
  final Widget child;
  final AlignmentGeometry? alignment;

  const M2yCamZemin({
    Key? key,
    this.alignment,
    required this.child,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final p = M2yCam.palet(context);
    final icerik =
        alignment != null ? Align(alignment: alignment!, child: child) : child;
    return ClipRect(
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [p.zeminUst, p.zeminAlt],
                ),
              ),
            ),
          ),
          Positioned(
            top: -110,
            left: -90,
            width: 300,
            height: 300,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [p.kureSolUst, p.kureSolUst.withOpacity(0)],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -120,
            right: -100,
            width: 320,
            height: 320,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [p.kureSagAlt, p.kureSagAlt.withOpacity(0)],
                  ),
                ),
              ),
            ),
          ),
          icerik,
        ],
      ),
    );
  }
}

// shortcut: bulanıklık yalnız küçük yüzeylerde; uzak ekran görüntüsünün üstünde kullanma, eski donanımda takılırsa sade mod ekle
/// Bulanık, ince kenarlı ve yumuşak gölgeli cam yüzey kapsayıcısı.
class M2yCamYuzey extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color? ton;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final BoxConstraints? constraints;

  const M2yCamYuzey({
    Key? key,
    required this.child,
    this.padding,
    this.radius = M2yCam.yaricapKart,
    this.ton,
    this.margin,
    this.width,
    this.constraints,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    Widget icerik = child;
    if (padding != null) {
      icerik = Padding(padding: padding!, child: icerik);
    }
    Widget kutu = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: M2yCam.kabartma(context),
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: M2yCam.bulaniklik,
            sigmaY: M2yCam.bulaniklik,
          ),
          child: DecoratedBox(
            decoration: M2yCam.yuzeyDekor(context, radius: radius, ton: ton),
            child: icerik,
          ),
        ),
      ),
    );
    if (width != null || constraints != null) {
      final etkinKisit = width != null
          ? (constraints ?? const BoxConstraints()).tighten(width: width)
          : constraints!;
      kutu = ConstrainedBox(constraints: etkinKisit, child: kutu);
    }
    if (margin != null) {
      kutu = Padding(padding: margin!, child: kutu);
    }
    return kutu;
  }
}

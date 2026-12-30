// M2YDesk: "Kimlik" ve "Tek kullanımlık parola" alanlarının ortak görünümü.
// Etiket üstte, değer ve eylem simgeleri aynı kabartma hapın içinde; iki alan da
// aynı yükseklik, yazı ve simge ölçüsünü kullanır (tam sürüm ve Hızlı Destek).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/m2y_cam.dart';

/// Hapın içindeki eylem simgesi (kopyala, yenile, düzenle); üzerine gelince belirginleşir.
class M2yAlanSimgesi extends StatefulWidget {
  final IconData simge;
  final String ipucu;
  final VoidCallback onTap;

  const M2yAlanSimgesi({
    Key? key,
    required this.simge,
    required this.ipucu,
    required this.onTap,
  }) : super(key: key);

  @override
  State<M2yAlanSimgesi> createState() => _M2yAlanSimgesiState();
}

class _M2yAlanSimgesiState extends State<M2yAlanSimgesi> {
  bool _uzerinde = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.ipucu,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: widget.onTap,
        onHover: (v) => setState(() => _uzerinde = v),
        child: SizedBox.square(
          dimension: M2yCam.satirDugmeYuksekligi,
          child: Icon(
            widget.simge,
            size: M2yCam.ikonOrta,
            color: _uzerinde ? M2yCam.vurgu(context) : M2yCam.ikincil(context),
          ),
        ),
      ),
    );
  }
}

class M2yDegerAlani extends StatelessWidget {
  final String etiket;
  final TextEditingController deger;

  /// false ise kopyalama kapalıdır (ör. tek kullanımlık parola kullanılmıyorken).
  final bool kopyalanabilir;
  final List<Widget> eylemler;

  const M2yDegerAlani({
    Key? key,
    required this.etiket,
    required this.deger,
    this.kopyalanabilir = true,
    this.eylemler = const [],
  }) : super(key: key);

  void _kopyala() {
    Clipboard.setData(ClipboardData(text: deger.text));
    showToast(translate('Copied'));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: M2yCam.boslukMd,
            bottom: M2yCam.boslukXs,
          ),
          child: Text(
            etiket,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: M2yCam.yaziGovde,
              color: M2yCam.ikincil(context),
            ),
          ),
        ),
        Container(
          height: M2yCam.baglantiYuksekligi,
          padding: const EdgeInsets.only(
            left: M2yCam.boslukMd,
            right: M2yCam.boslukXs,
          ),
          decoration: BoxDecoration(
            color: M2yCam.girisDolgusu(context),
            borderRadius: BorderRadius.circular(M2yCam.yaricapKontrol),
            border: Border.all(color: M2yCam.girisKenari(context)),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onDoubleTap: kopyalanabilir ? _kopyala : null,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ValueListenableBuilder<TextEditingValue>(
                        valueListenable: deger,
                        builder: (context, v, _) => Text(
                          v.text,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: M2yCam.yaziDeger,
                            fontWeight: FontWeight.w600,
                            color: M2yCam.metin(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (kopyalanabilir)
                M2yAlanSimgesi(
                  simge: Icons.copy_rounded,
                  ipucu: translate('Copy'),
                  onTap: _kopyala,
                ),
              ...eylemler,
            ],
          ),
        ),
      ],
    );
  }
}

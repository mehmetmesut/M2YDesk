"""Görüntü testleri için sahte Rust köprüsü üretir: flutter/lib/generated_bridge.dart içindeki
`abstract class Rustdesk` işlevlerinin hepsini varsayılan değer döndürecek biçimde uygular.

Kullanım (depo kökünden):  python araclar/sahte-kopru-uret.py
Çıktı: flutter/test/sahte_kopru.g.dart (git'e girmez; köprü dosyası değişince yeniden üretilir).
Testte belirli bir işlevin yanıtı `SahteKopru.yanit['mainGetLocalOption'] = ...` ile değiştirilir
(değer bir işlev ise adlandırılmış bağımsız değişkenlerle çağrılır).
"""
import pathlib
import re
import sys

KOK = pathlib.Path(__file__).resolve().parent.parent
KAYNAK = KOK / "flutter/lib/generated_bridge.dart"
HEDEF = KOK / "flutter/test/sahte_kopru.g.dart"

VARSAYILAN = {
    "bool": "false", "String": "''", "int": "0", "double": "0.0",
    "List<String>": "<String>[]",
}


def varsayilan(tur: str) -> str:
    if tur.endswith("?"):
        return "null"
    if tur.startswith("Stream<"):
        return f"const {tur}.empty()"
    if tur not in VARSAYILAN:
        sys.exit(f"bilinmeyen dönüş türü: {tur} (VARSAYILAN sözlüğüne ekleyin)")
    return VARSAYILAN[tur]


def adlandirilmis(parametreler: str) -> str:
    """`{required String key, dynamic hint}` → `{#key: key, #hint: hint}` (yanıt işlevine aktarım)."""
    adlar = re.findall(r"(\w+)\s*(?:,|\})", parametreler)
    return "{" + ", ".join(f"#{a}: {a}" for a in adlar) + "}"


def main() -> None:
    metin = KAYNAK.read_text(encoding="utf-8")
    govde = re.search(r"abstract class Rustdesk \{(.*?)\n\}\n", metin, re.S).group(1)
    desen = re.compile(r"\n  ([A-Za-z0-9_<>?, ]+?) (\w+)\((.*?)\);", re.S)
    satirlar = []
    for tur, ad, par in desen.findall(govde):
        tur = tur.strip()
        par = " ".join(par.split())
        if tur.startswith("Future<"):
            ic = tur[7:-1]
            govde_ = "{}" if ic == "void" else f"=> _y<{ic}>('{ad}', {adlandirilmis(par)}, {varsayilan(ic)});"
            satirlar.append(f"  @override\n  {tur} {ad}({par}) async {govde_}")
        elif tur == "void":
            satirlar.append(f"  @override\n  void {ad}({par}) {{}}")
        else:
            satirlar.append(f"  @override\n  {tur} {ad}({par}) => _y<{tur}>('{ad}', {adlandirilmis(par)}, {varsayilan(tur)});")
    if len(satirlar) < 300:
        sys.exit(f"yalnız {len(satirlar)} işlev ayrıştırıldı; köprü dosyasının biçimi değişmiş olabilir")
    HEDEF.write_text(
        "// ÜRETİLMİŞ DOSYA: araclar/sahte-kopru-uret.py; elle düzenlemeyin.\n"
        "// ignore_for_file: type=lint\n"
        "import 'dart:typed_data';\n\n"
        "import 'package:flutter_hbb/generated_bridge.dart';\n"
        "import 'package:flutter_test/flutter_test.dart';\n"
        "import 'package:uuid/uuid.dart';\n\n"
        "class SahteKopru extends Fake implements RustdeskImpl {\n"
        "  /// İşlev adı → sabit değer ya da `(Map<Symbol, dynamic> bagimsiz) => değer`.\n"
        "  static final Map<String, Object?> yanit = {};\n\n"
        "  T _y<T>(String ad, Map<Symbol, dynamic> bagimsiz, T varsayilan) {\n"
        "    if (!yanit.containsKey(ad)) return varsayilan;\n"
        "    final v = yanit[ad];\n"
        "    return (v is Function ? v(bagimsiz) : v) as T;\n"
        "  }\n\n" + "\n\n".join(satirlar) + "\n}\n",
        encoding="utf-8", newline="\n")
    print(f"{len(satirlar)} işlev → {HEDEF.relative_to(KOK)}")


main()

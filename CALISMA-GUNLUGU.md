# Çalışma Günlüğü — M2YDesk

## 08.10.2026 17:45 — "Failed to secure tcp: deadline has elapsed" bağlantı hatası (%50: düzeltme kodda, derleme/yayın bekliyor)
- Belirti: Oturum açık M2YDesk'ten herhangi bir cihaza bağlanırken 18 sn sonra "Bağlantı Hatası — Failed to secure tcp".
- Kök neden: İstemci, oturum jetonu doluyken hbbs'den şifreli el sıkışma (KeyExchange) bekliyor; açık kaynak hbbs bunu hiç göndermiyor. Sunucunun kendi içinden (127.0.0.1:21116) yapılan testte de 20 sn veri gelmedi → ağ (üniversite) kaynaklı değil.
- Düzeltme: `src/ui_session_interface.rs` io_loop'ta hbbs'ye giden jeton boş; API jetonu artık hbbs'ye taşınmıyor. Bağlantı yetkisi `m2y_auth` ile sürüyor.
- Kalan: Çekirdeğin yeniden derlenmesi (GitHub Actions kotası/bütçe), yayın, gerçek cihazda doğrulama.

## 09.10.2026 — Yayın öncesi kod denetimi ve herkese açık depo (%70: düzeltmeler gönderildi, derleme sırada)
- Denetim: Rust/güvenlik (Opus ajanı) + Flutter (Sonnet ajanı); bulgular doğrulanıp düzeltildi (commit a778891 ve devamı).
- Düzeltilen: vekil/WS istemcide secure_tcp takılması, API ham TCP geri dönüşü, m2y_auth yalnız şifreli kanalda, belirteç süre üst sınırı, engel listesi zaman aşımı, taşınabilir/Hızlı Destek zorunlu güncelleme döngüsü, Ayarlar'dan giriş kapısı atlatma, Google girişinde KVKK rızası, Hızlı Destek kod adımı taşması, form kilitlenmesi, zorunlu güncellemede giden bağlantı, geçersiz belirteçte parola yoluna düşme (karar: Fable, kullanıcı yetkisiyle).
- Doğrulama: flutter analyze hata yok; 56/56 test geçti. Rust yerelde derlenemedi (cargo yok) — CI'da derlenecek.
- Herkese açık depo (AGPL gereği + sınırsız ücretsiz Actions): tüm geçmiş gizli bilgi için tarandı; tek bulgu yönetici parolası varsayılanı → `git filter-repo --replace-text` ile geçmişten silindi, zorla gönderildi (commit kimlikleri değişti).
- Kalan: depo görünürlüğü → derleme → yayın (asgari sürüm 1.0.5) → cihaz testi.

## 09.10.2026 10:55 — 1.0.5 Windows yayında (%85: Android/Linux/macOS derleniyor)
- Depo herkese açık yapıldı (kullanıcı); eski Actions kayıtları silindi.
- Derleme #18: 1. deneme GitHub önbellek kesintisi yüzünden düştü (kod hatası değil; windows qs başarılıydı), 2. deneme başarılı. Yalnız Windows işaretliydi (form varsayılanı) → release v1.0.5: exe, install, msi, QS exe, QS msix.
- Site: `istemci-hazirla.sh` (M2Y_SURUM=v1.0.5, asgari 1.0.4 — diğer platformlar henüz yok), özetler GitHub ile birebir (`ozet-karsilastir.sh` HEPSİ EŞLEŞİYOR), `surum.json` yerel anahtarla imzalandı ve yüklendi, `dogrula.sh` ✔.
- Derleme #19 başlatıldı: Android + Linux + macOS, aynı v1.0.5 etiketine eklenecek.
- Kalan: #19 bitince istemci-hazirla.sh yeniden (asgari 1.0.5) → imza → doğrulama → kullanıcı cihaz testi listesi.

## 09.10.2026 11:40 — 1.0.5 TÜM platformlarda yayında, zorunlu asgari 1.0.5 (%100)
- Derleme #19 başarılı: apk, deb, dmg aynı v1.0.5 release'ine eklendi.
- `istemci-hazirla.sh` (asgari 1.0.5): 7 dosya sitede; `ozet-karsilastir.sh` HEPSİ EŞLEŞİYOR; `surum.json` imzalandı (qrRkSE…); `dogrula.sh` 18 ✔, uyarı yok.
- API `.env.m2yapi` M2Y_ASGARI_SURUM=1.0.5; kapsayıcı `docker compose --profile api up -d api` ile yeniden oluşturuldu (servis adı `api`, profil `api`; düz `docker compose up -d m2y-api` ÇALIŞMAZ). /api/login-options 200.
- APK imzalı (META-INF/M2YDESK.RSA). macOS yalnız Apple Silicon (ad-hoc imza), Intel yok.
- Kalan: kullanıcının gerçek cihaz testleri (parolasız danışman, hizmet otomatik başlatma, Android APK kapısı, iPhone parola ile bağlantı).

## 09.10.2026 15:30 — 1.0.5 cihazda doğrulandı; 1.0.6 toplu düzeltme derleniyor (%60)
- Kullanıcı doğruladı: 1.0.5 ile 206 205 400'e bağlantı çalışıyor ("Failed to secure tcp" kapandı).
- Kullanıcı bulguları: grup sekmesi sol listesi dar (e-postalar kırılıyor) → alanın %45'i (170–280 px), tek satır + ipucu; "Görünümü değiştir"de küçük kartlar dar alanda listeyle aynı → iki sütun sığmıyorsa seçenek gizli (43c6691).
- Denetimden kalan düşük önemli 5 bulgu kapatıldı (f535149): 403 → oturum düşer; OIDC 5×10 sn yeniden deneme; Destek iste çift pencere; güncelleme ekranı canlı metin/durum sıfırlama; "sürüm eski" iletisi hedefe bağlı. Çıkışta cihaz parolası bilerek korunuyor (cihazın parolası, hesabın değil).
- Sürüm 1.0.6 (7d8f2e0). Derleme #20 (4 platform) başlatıldı. Asgari sürüm 1.0.5'te kalacak (1.0.6 isteğe bağlı).
- Store: sertifika durumu kontrolü Microsoft hesap seçimi istiyor (kullanıcı seçecek); sonra partner.microsoft.com ağdan açılamadı (üniversite ağı).

## 09.10.2026 16:40 — 1.0.6 yayında (isteğe bağlı güncelleme; asgari 1.0.5) (%100)
- Derleme #20 ilk denemede başarılı, 4 platform. Release v1.0.6: 8 dosya.
- Site: 7 dosya, özetler GitHub ile birebir; surum.json imzalandı; dogrula.sh ✔.
- Kalan: Store sertifika sonucu (ağ dışından kontrol) ve ardından Store'a MSIX gönderimi; kullanıcı arayüz değişikliklerini gözden geçirir.

## 09.10.2026 18:20 — 1.0.7: Hakkında sayfası M2YDesk kimliğinde (derleniyor, %60)
- Kullanıcı bulgusu: Hakkında sayfası RustDesk'ten kalmış (mavi pano, Purslane telif, slogan, rustdesk.com).
- Yeni kutu: M2YDesk · desk.mehmetmesut.com (bağlantı) · RustDesk altyapı/telif notu (AGPL gereği korunur, soluk) · "Yeşil Dönüşüm Mühendisi © Creator M²Y" (M²Y → mehmetmesut.com) · Mehmet Mesut YILMAZ. Bağlantılar: Gizlilik, KVKK, Web sitesi, Kaynak kodu (72c97f4, 4651aad). Mobilde aynı.
- Sürüm 1.0.7 (0bd9e03); derleme #21 (4 platform) başlatıldı. Asgari 1.0.5 kalır.

## 10.10.2026 — 1.0.7 yayında; GitGuardian uyarısı yanlış alarm (%100)
- Derleme #21 başarılı; 8 dosya release'de, 7'si sitede, özetler birebir; surum.json imzalandı; asgari 1.0.5.
- GitGuardian "Company Email Password": geçmişteki `mehmetmesut@gmail.com / ${ADMIN_BOOTSTRAP_PASSWORD}` yer tutucu satırına takıldı; gerçek sır yok (tüm geçmiş tarandı). Açıklama satırı ayrıldı (772f016). Kullanıcı GitGuardian'a GitHub erişimi verdi (salt okunur tarama); incident "false positive" işaretlenebilir.
- Kalan: Store sertifika sonucu (ağ dışından) → MSIX 1.0.7 gönderimi.

## 16.10.2026 — 1.0.8: "Servisi başlat" kök nedeni (%60: derleniyor)
- Belirti: kurulu Windows'ta açılışta "Servis çalışmıyor / Servisi başlat". Bu PC'de `sc query M2YDesk` → hizmet YOK (1.0.7 Program Files'ta kurulu).
- Kök neden: `get_create_service` stop-service=Y iken hizmet oluşturmuyordu; giriş kapısı bu değeri koyuyor → kapı kapalıyken yapılan kurulum hizmetsiz. update_me de yalnız çalışan hizmeti yeniden başlatıyordu.
- Düzeltme (5f245e0): `m2y_user_stopped_service()` (Y + kapı işareti yok = kullanıcı seçimi); kurulum yalnız kullanıcı durdurduysa atlar; update_me çalışmayan hizmeti `get_create_service` ile onarır. Sürüm 1.0.8 (97959b3). Karar: asgari 1.0.8 (kullanıcı onayı A) → eksik hizmetler zorunlu güncellemeyle onarılır.
- Store: Hızlı Destek ONAYLANDI ve yayında (apps.microsoft.com/detail/9MZ8NFJ4QVM9, yayıncı M2Y Software, 07.10.2026). Store paketi 1.0.4 kodu; yeni MSIX gönderimi bekliyor.
- Mac: bağlanınca yalnız izleme, fare/klavye yok → Erişilebilirlik izni; ad-hoc imza her sürümde değiştiği için izin güncellemede bayatlıyor. Kalıcı çözüm kararı kullanıcıda (öz-imzalı sabit sertifika / Apple Developer / böyle kalsın).
- Derleme #22 (v1.0.8, 4 platform) başlatıldı.

## 18.10.2026 — 1.0.8 yayını engeli ve Mac sabit imza (%70)
- #22: tüm platformlar derlendi; macOS 1. denemede GitHub makine kopması (2. denemede başarılı). "publish release" her denemede 403 "Resource not accessible by integration".
- Neden: depo Actions varsayılan iş akışı yetkisi "read" idi; yeniden çalıştırılan işler eski belirteç yetkisini taşıyor. Ayar "Read and write" yapıldı (kullanıcı isteğiyle). v1.0.8 release'i elle (boş, prerelease) oluşturuldu; #22 yeniden denemesi "update release" de 403 → yalnız YENİ koşular yeni yetkiyi alır.
- Mac sabit imza: öz-imzalı "M2Y Software" kod imzalama sertifikası (%USERPROFILE%\.m2ydesk\mac-imza, 10 yıl); iş akışı secrets.MACOS_SIGN_P12 varsa SHA-1 kimliğiyle imzalar (0a58e64). Kullanıcı iki gizli değeri ekledi.
- Yeni koşular: #23 (yalnız macOS, sabit imza), #24 (Windows+Android+Linux). İkisi de v1.0.8 release'ine dosya ekleyecek.
- Store: Submission 2 taslağı açık, "Yenilikler" 1.0.8 metni kaydedildi; paket 1.0.8 MSIX bekliyor.

## 18.10.2026 10:30 — 1.0.8 YAYINDA, asgari 1.0.8; Store gönderimi hazır (%95)
- #23 (macOS, sabit "M2Y Software" imzası — ad-hoc uyarısı yok, imza adımı başarılı) ve #24 (Windows/Android/Linux) başarılı; yeni koşular write yetkisiyle release'e yükledi (8 dosya).
- Site: 7 dosya, özetler birebir; surum.json imzalı (asgari 1.0.8); dogrula.sh 18 ✔; API M2Y_ASGARI_SURUM=1.0.8 (`docker compose --profile api up -d api`).
- Store: Submission 2 (yalnız metin, paket 1.0.4) 17.10'da gönderilmiş ve yayımlanmıştı. Submission 3 açıldı: 1.0.8 MSIX (v1.0.8.0) yüklendi → Validated, 1.0.4 kaldırıldı; runFullTrust gerekçesi (429 karakter, İng.) girildi; tüm bölümler hazır. "Make this update mandatory" UWP'ye özgü olduğu için işaretlenmedi. Geçici paket adresi ve nginx bloğu silindi.
- Kalan: kullanıcı "Submit for certification"; cihazlarda doğrulama (Windows hizmeti otomatik kurulumu, Mac'te bir kez izin yenileme sonrası fare/klavye).
- 18.10 sonu: Submission 3 (1.0.8) Store'da yayımlandı.

## 22.10.2026 17:05 — 1.0.9 yayında, asgari 1.0.9 (%90: Store bekliyor)
- Kullanıcı: kurulu olmayan karşı tarafta yönetici penceresinde fare/klavye kesiliyor, "elevated_foreground_window_tip" ham metni ve işe yaramayan "Yükseltme" düğmesi.
- Düzeltme: uzak masaüstü oturumu açılınca (Windows, kurulu değil, klavye izni var) portable service bir kez kendiliğinden başlatılır → karşı tarafta Windows Evet/Hayır (UAC); bağlantı penceresindeki Yükseltme düğmesi kaldırıldı; danışman tarafı "İzin iste"; Türkçe metinler (a1b499a, 7765b3e). MSIX'e allowElevation (Store QS'te runas engelini kaldırmak için; Store gerekçesi gerekir).
- Site: Hızlı Destek sekmesinde "Microsoft Store'dan al" birincil düğme (23a8029).
- Cihaz listesi: sekme ikonlarının sağında "Çevrimiçi" süzgeci (96a2be0).
- Derleme #27 başarılı (#25/#26 iptal edildi, değişiklikler tek derlemede). Site 7 dosya; GitHub/surum.json/disk özetleri birebir (yeni yerel `ozet_kontrol.py`; sunucudaki /root/ozet-karsilastir.sh artık yok); surum.json imzalı; API asgari 1.0.9.
- Kalan: Store Submission 4 (1.0.9 MSIX + runFullTrust ve allowElevation gerekçeleri) — Partner Center üniversite ağında açılmıyor; kullanıcı Submit.
- 22.10 (başka ağ): Submission 4 hazırlandı — paket 1.0.9.0 Validated (1.0.8 kalktı), allowElevation gerekçesi (492 kr., İng.) + runFullTrust (429) kayıtlı, "Yenilikler" 1.0.9 metni; geçici adres silindi. Kalan: kullanıcı "Submit for certification".

- 22.10.2026 23:50 · winget bildirimi (microsoft/winget-pkgs#459594) ve Homebrew tap (mehmetmesut/homebrew-m2y) · PR açık (CLA onayı kullanıcıda), tap yayında; paketleme/ commit fe433da · Devam ediyor
- 22.10.2026 23:55 · Samsung Galaxy Store (Private Seller) kaydı · e-posta onayı bekliyor · Devam ediyor
- 22.10.2026 23:55 · Xiaomi GetApps kaydı · yalnız şirket belgesi kabul ediyor; form kısmen dolu, şirket alanları boş · Beklemede

- 26.10.2026 · Store'dan inen QS zorunlu güncellemeye kilitleniyordu (asgari 1.0.9 > Store 1.0.8) · asgari 1.0.8'e çekildi (surum.json imzalı + API); Store paketi artık asgariyi yok sayar (c065854) · Tamamlandı
- 26.10.2026 · QS açılışta UAC soruyordu · açılışta yükseltme kaldırıldı; bağlantıda yalnız yönetici grubundaki kullanıcıya Evet/Hayır (c5fb370) · 1.0.10 derlendi (#40313428643), sitede yayında, özetler eşleşiyor · Gerçek cihaz testi bekliyor
- 26.10.2026 · QS penceresi taşınamıyor/küçültülemiyordu · başlık alanı sürükleme tutamağı + simge durumuna küçült düğmesi; 1.0.11 derlendi (#40369692677), sitede yayında, asgari 1.0.8 · Gerçek cihaz testi bekliyor
- 26.10.2026 · QS üst çubuğu gri kutu (Obx Rx okumuyordu) · düzeltildi, 1.0.12 yayında; kullanıcının PC'sinde başlık çubuğu küçült/kapat ile görüldü · Tamamlandı
- 26.10.2026 · Kurulumsuz seçenek yalnız Hızlı Destek · sitede taşınabilir tam sürüm bağlantısı kaldırıldı (dosya güncelleme için sunucuda kalır) · Tamamlandı
- 26.10.2026 · Store Submission 4 → 1.0.12 · 1.0.9 incelemesi iptal (kullanıcı), 1.0.12 MSIX yüklendi ve doğrulandı, Yenilikler güncellendi, geçici adres silindi · Submit kullanıcıda
- 26.10.2026 · Store 1.0.12 gönderildi (kullanıcı Submit) · Submission + Pre-processing geçti, Certification bekliyor · Devam ediyor
- 01.11.2026 · hbbs KeyExchange yaması (oturumlu resmî mobil RustDesk 'Failed to secure tcp') · derlendi, 2 test geçti, sunucuda yayında (m2y-hbbs:yerel); iPhone testi kullanıcıda · Devam ediyor
- 19.11.2026 · Tepsi 'Servisi Durdur' → 'Çıkış' (hizmet silinmez), açılışta hizmet kendiliğinden geri gelir, Ayarlar'a 'Sistem başlangıcında otomatik çalıştır' · kod yazıldı, 1.0.13 derlemeye gönderildi; yerelde Rust derlenemedi (cargo yok), Dart analizi yeni sorun vermedi · Devam ediyor
- 19.11.2026 · 1.0.13 yayını · macos-14 çalıştırıcısı kaldırılmış, macos-15'e geçildi (ca41a20); 4 platform derlendi, sitede 7 dosya, özetler GitHub ile eşleşiyor, surum.json imzalı (asgari 1.0.8), dogrula.sh 18 ✔ · Windows Çıkış/otomatik hizmet/başlangıç ayarı gerçek cihaz testi bekliyor
- 19.11.2026 · Site tasarımı yenilendi (Google Stitch taslağı: açık zemin, tek mavi vurgu, Calibri, 960 px kutu) · ana sayfa: önerilen cihaz kartı + 'Tüm cihazlar' satır listesi (satırdan doğrudan indirme); 4 sayfa ortak m2y.css ve üst çubuk; canlıda yayında, eski dosyalar sunucuda /root/m2y-site-yedek-20261119 · Tamamlandı
- 19.11.2026 · Site premium tasarım (Stitch 'Midnight Glass': gece laciverti, katmanlı cam, 3B sahne) + tanıtım metni ('Neden M2YDesk?': süresiz, sınırsız, lisans ücreti yok) + işletim sistemine göre indirme seçenekleri (Windows 4, macOS, Linux komutlu, Android 2, iOS) · canlıda yayında, betik m2y-indir.js'e ayrıldı, önceki sürüm sunucuda /root/m2y-site-yedek-20261119b · Tamamlandı (uygulama arayüzü yenilemesi ayrı iş, beklemede)
- 19.11.2026 · Site: indirme sonrası rehber penceresi (Stitch 'İndirme Başladıktan Sonra' ekranından uyarlandı) · gerçek dosya adı, yeniden indir bağlantısı, 3 adım, danışman telefonu, imzalı surum.json'dan SHA-256; Stitch'teki uydurma kimlik/sürüm/şifreleme sözü ve sahte ilerleme çubuğu alınmadı · canlıda yayında, önceki sürüm sunucuda /root/m2y-site-yedek-20261119c · Tamamlandı
- 19.11.2026 · Mağaza/paket güncellemesi 1.0.13 · Homebrew tap 1.0.13 yayında; winget yeni başvuru microsoft/winget-pkgs#484126 (eski #459594 CLA imzasız kapanmıştı, CLA kullanıcıda); Store 1.0.12 gönderimi 03.11'de allowElevation yetkisi yüzünden reddedilmiş → yetki Store tanımından çıkarıldı, 1.0.13 MSIX yetkisiz yeniden paketlendi (yerel-onizleme/store), yükleme ve Resubmit bekliyor; site alt bilgi satırı 'Mehmet Mesut YILMAZ © 2026 M2Y Software' · Devam ediyor (Store yüklemesi, CLA)
- 19.11.2026 · Ana sayfa Stitch kodundan yeniden üretildi (proje 15491818363300246896, 'koyu ana sayfa' ekranının kendi HTML/Tailwind kodu) · bölümler: giriş + görsel, seçilen cihaz kartı, Neden, Nasıl, Tüm cihazlar, yardım, alt bilgi; Tailwind statik derlendi (m2y-ana.css), yazı tipleri/simge/görsel kendi sunucumuzda; uydurma içerik gerçek metinle değişti; alt sayfalar eski m2y.css ile duruyor; önceki sürüm sunucuda /root/m2y-site-yedek-20261119d · Tamamlandı
- 24.11.2026 · Danışan bilgisayarında 'Bozuk Görüntü 0xc0e90002' (Akıllı Uygulama Denetimi; exe/dll imzasız) · sitede Windows için Microsoft Store ilk sıraya alındı, hata notu eklendi; SignPath Foundation başvurusu için docs/CODE_SIGNING_POLICY.md + README ve site alt bilgisinde bağlantı · site canlıda; SignPath başvurusu kullanıcıda, derleme hattı bağlantısı onaydan sonra · Devam ediyor (önceki site sürümü /root/m2y-site-yedek-20261124)
- 28.12.2026 09:02 · Sunucu kesintisi: 27.12 02:13 yeniden başlatmadan sonra Docker açılmadı (çekirdek 5.15.0-208, 'Module ip_tables not found'; modül paketleri bozuk) → hbbs/hbbr ve m2y-api ~31 saat kapalı kaldı · başka bir oturum linux-modules ve linux-modules-extra paketlerini yeniden kurdu (/root/m2y-modul-onarim-20261228.log), ardından Docker başlatıldı: 9 kapsayıcı ayakta, 21115-21119 dışarıdan açık, API 200, istemciler yeniden kaydoluyor; dpkg --audit ve dpkg -V temiz · Tamamlandı (yeniden başlatma sonrası kendiliğinden açıldığı DENENMEDİ; kesinti uyarısı yok)
- 28.12.2026 10:28 · Erişim modeli aşama 1 (sunucu + panel): users.m2y_onayli, onaylılar arası 'o1.' ön ekli alan ayrımlı belirteç, /api/m2y/cihaz-danisman (dakikada 30 sorgu), panelde Onaylı anahtarı · m2y-api 80d4ea1, m2y-panel 4bb3659 canlıda; Go testleri (service + router) geçti; veritabanı sürümü 268, yedek alındı · Tamamlandı (istemci tarafı kural ve 1.0.14 yayını beklemede; panel ekranı gözle denetlenmedi)
- 28.12.2026 10:40 · ChatGPT'den arayüz ve işlev fikri alındı (kullanıcının Chrome oturumu, uygulama adı verilmeden) · Hızlı Destek durumları, danışman ana ekranı, cam görünüm değerleri, 10 öncelikli özellik, rol tablosu · Tamamlandı
- 28.12.2026 13:10 · Erişim modeli aşama 1 (uygulama): hbb_common m2y.rs onaylı belirteç doğrulayıcısı (o1., alan ayrımlı imza) + connection.rs kuralı (danışman parolasız; onaylı parola; belirteçsiz yalnız danışmana kayıtlı cihazdan, aksi ret); sürüm 1.0.14 · hbb_common testleri sunucuda Rust kapsayıcısında 28/28 geçti; connection.rs yalnız GitHub derlemesinde derlenecek; m2y-api 37a9615 (cihaz-danisman oturumsuz, IP sınırlı) canlıda · Devam ediyor (derleme, yayın, Store, cihaz testi)
- 28.12.2026 13:40 · 1.0.14 yayında (erişim kuralı: danışman parolasız, onaylı parola, diğerleri ret) · 4 platform derlendi; Windows ilk denemede 'unzip yok' yüzünden düştü, iş akışına 'Ensure unzip' adımı eklendi (76c6668); site 7 dosya GitHub özetleriyle aynı, surum.json imzalı (asgari 1.0.8), 18 sunucu denetimi geçti; Store Submission 5: 1.0.14 MSIX (yalnız runFullTrust) yüklendi, Yenilikler yazıldı, kullanıcı gönderimi bekleniyor · Devam ediyor (gerçek cihaz testi yapılmadı; Store onayından sonra asgari sürüm yükseltilecek)
- 28.12.2026 13:40 · Cam tasarımı adım 1 `cam-tasarimi` dalında (m2y_cam.dart, tema, giriş, bilgi kartları, güncelleme) · 37 görünüm testi geçti, test görüntüleriyle denetlendi; Flutter 3.24.5 `C:\tools\flutter-3.24.5` yan yana kuruldu · Devam ediyor (ana ekran, canlı ön izleme)
- 28.12.2026 15:01 · Ana ekran görüntü testi (araclar/sahte-kopru-uret.py + flutter/test/m2y_ana_ekran_goruntu_test.dart) ve cam tasarımı adım 2 (ana ekran zemini, bağlantı kartı, üyelik kartı) · 39 görünüm testi geçti; Hızlı Destek ön izlemesi gerçek pencerede görüntülendi; a04fba4, f77f1ce yalnız yerel `cam-tasarimi` dalında · Devam (bağlantı araç çubuğu, ayarlar, eş kartları; gerçek pencerede tam sürüm denetimi yok)
- 28.12.2026 16:10 · Mac dosya kopyala-yapıştır düzeltmesi: eşe uygulama sürümü (1.0.x) yerine temel RustDesk protokol sürümü (1.4.9) bildiriliyor (f36b42f); cam tasarımı adım 3 (ayarlar, eş kartları, araç çubuğu; cc2e05a); sürüm 1.0.15 · hbb_common 29/29, görünüm 41/41 geçti; ana crate yalnız GitHub derlemesinde derlenecek; gerçek cihazda Mac→Windows yapıştırma denenmedi · Devam (derleme, yayın, cihaz testi; uzak ekrana sürükle-bırak temel yazılımda yok, ayrı iş)
- 28.12.2026 17:05 · Uzak ekrana sürükle-bırak: bırakılan dosyalar eşin dosya aktarım sekmesi açılarak (ya da açık sekme kullanılarak) uzak bölmenin geçerli klasörüne gönderilir; dosya aktarım penceresindeki bırakma da düzeltildi (yerel→uzak yerine uzak→yerel istek gönderiyordu) · Kod: Gemini (gemini-4-neon-high), inceleme Claude; görünüm testleri 41/41; gerçek cihazda denenmedi; 1.0.15 derlemesi bu commit ile yeniden başlatıldı · Devam (derleme, yayın, cihaz testi)
- 28.12.2026 20:40 · 1.0.15 yayında (Mac dosya kopyala-yapıştır düzeltmesi, uzak ekrana sürükle-bırak, cam tasarımı adım 2-3) · GitHub macOS arm64 sunucuları kapasite yüzünden 10 kez işi almadı (macos-26 dahil); Mac paketi kullanıcının Mac'inde (M4, macOS 27.4, Xcode 27.3) geçici self-hosted runner ile derlendi; Xcode 27 için Podfile'da eklenti hedefleri 12.3'e çekildi; site 7 dosya GitHub özetleriyle aynı, imzalı surum.json, asgari 1.0.8 · Tamamlandı (gerçek cihazda Mac→Windows yapıştırma ve sürükle-bırak denenmedi; runner kaldırıldı)
- 28.12.2026 22:15 · Store 1.0.15 yayında (Submission 5 kullanıcı tarafından gönderildi, aynı akşam onaylandı); Homebrew tap 1.0.15; winget başvurusu #484126 1.0.15'e çevrildi (CLA yorumu kullanıcıda) · Herkese açık Store ucunda Yenilikler 1.0.15 doğrulandı · Tamamlandı (asgari sürüm kararı bekliyor)
- 28.12.2026 22:35 · Asgari sürüm 1.0.15 (kullanıcı kararı): sitede imzalı surum.json ve API M2Y_ASGARI_SURUM · Canlı imza geçerli, 7 dosya özeti GitHub ile aynı, API kabı yeniden başlatıldı (200), hbbs/hbbr etkilenmedi; yedek yedekler/.env.m2yapi.yedek-20261228 · Tamamlandı

## 29.12.2026 13:30 — macOS: klavye uzak bilgisayarda takılı kalıyordu (%60: düzeltme kodda, 1.0.16 derlemesi ve Mac'te deneme bekliyor)
- Belirti: Mac'te uzak oturum açıkken başka uygulamaya geçince tuşlar Mac'e ulaşmıyor (günlükte yakalama 747 sn sürmüş).
- Kök neden (koddan doğrulandı, cihazda yeniden üretilemedi): rdev macOS yakalaması oturum düzeyinde CGEventTap, yani tüm sistemi dinliyor; `remote_page.dart` klavyeyi yalnız fare görüntüden çıkınca bırakıyordu, pencere odağı kaybı macOS'te hiç işlenmiyordu.
- Düzeltme: `m2y_keyboard_grab_guard.dart` (pencere odağı + fare konumu kuralı; uzak masaüstü ve kamera sayfalarında), simge durumuna küçültme ve bağlantı hatasında bırakma, araç çubuğunda "Klavye uzakta" göstergesi, Rust güvenlik ağı (`keyboard.rs`: M2YDesk önde değilken tuş yutulmaz, basılı tuşlar uzakta bırakılır; `macos.rs: is_app_frontmost`). Windows/Linux yolları değişmedi.
- Doğrulama: flutter analyze'da yeni hata/uyarı yok; 49/49 test geçti (8'i yeni). Rust tarafı yerelde derlenemedi, CI'da derlenecek.
- Yazım: Gemini (gemini-4-neon-high) ilk uygulama; Claude inceleme, üç sağlamlaştırma ve testler.
- Kalan: 1.0.16 derlemesi, Mac'te kabul denemeleri (legacy/map, pencere/tam ekran), dosya yapıştırma sorunu ayrıca incelenecek.
- 29.12.2026 13:45 · 1.0.16 dört platformda derlendi (macOS ikinci denemede); Mac'e kurulum komutu kullanıcıya verildi · site ve asgari sürüm 1.0.15'te bırakıldı · Devam (Mac'te kabul denemesi kullanıcıda)
- 29.12.2026 14:05 · Kompaktlık adım 1 (masaüstü): onay kutusu ve radyo satırı 52 → 32 px (`common.dart` tema; dokunmatikte 48 px korunur), ayarlar kartlarında boşluk ve başlık küçültüldü, sol menü satırı 42 → 36, tema seçenekleri tek satır · analyze'da yeni uyarı yok, 68/68 test geçti, görüntü `yerel-onizleme/goruntuler/7-ayarlar-acik.png` ile denetlendi; Claude yazdı (birkaç satırlık ayar değişikliği) · Devam (commit edilmedi; ana ekran, uzak araç çubuğu, giriş kutuları ve gerçek pencere denetimi yapılmadı)
- 30.12.2026 11:40 · Sunucu kesintisi (06:12 yeniden başlatma sonrası Docker açılmadı; hbbs/hbbr/m2y-api ~5,5 saat kapalı, uygulamada "Grup yenilenemedi: HTTP 502") · KÖK NEDEN: `/etc/init.d/modules_dep.sh` (eski OpenVZ kalıbı artığı) her kapanışta `/lib/modules/<çekirdek>` dizinini siliyordu; betik `/root/modules_dep.sh.yedek-20261230` olarak kaldırıldı, rc bağlantıları silindi; modüller yeniden kuruldu, Docker başlatıldı · API 200, 21115-21119 açık, 9 kapsayıcı ayakta · Tamamlandı (yeniden başlatma ile sınanmadı; kesinti uyarısı hâlâ yok)
- 30.12.2026 11:55 · Sunucu 5xx dönerken ham "FormatException <html>" yerine anlaşılır ileti (`group_model.dart`, `m2y-server-unreachable` tr/en) · analyze temiz · Tamamlandı (commit edilmedi)
- 30.12.2026 12:05 · Kompaktlık adım 2 (masaüstü): giriş alanları 48 → ~38 px (tema `contentPadding`), uzak araç çubuğu dikey boşluğu 6 → 4, ana ekran bağlantı kartı üst boşluğu 22+12 → 12+8 · 68/68 test, görüntüler denetlendi (ana ekran, giriş, Hızlı Destek) · Devam (commit ve derleme yok; araç çubuğu, diyaloglar ve dosya aktarımı gerçek pencerede görülmedi)
- 30.12.2026 12:45 · 1.0.17 commit 1802123, dört platform derlemesi başlatıldı (çalıştırma 52713981536) · macOS işi yine kapasite yüzünden iptal, çalıştırma bitince yeniden denenecek · Devam (site yayını, winget/Homebrew, Store paketi, sunucu yeniden başlatma sınaması bekliyor)
- 30.12.2026 13:30 · Hızlı Destek yeniden tanımı, adım 1 (karar: gözetimsiz erişim kalkar, danışman onaysız bağlanır): `connection.rs` QS'te danışman dışındakiler doğru tek kullanımlık paroladan SONRA ekranda onay bekler, parolasız/yanlış parolalı istek onay penceresine düşmez, "son oturum" kısayolu kapalı; `m2ydesk-qs.json` yalnız tek kullanımlık parola; QS'te sabit parola adımı, sürekli erişim menüsü ve açılışta başlat anahtarı kaldırıldı; eski Run kaydı her açılışta silinir · Flutter analyze temiz, 68/68 test; Rust yalnız CI'da derlenecek · Devam (commit edilmedi; ölü kod `M2yQuickSupportMenu`, `M2yAcilisAnahtari` ve testi duruyor; macOS ve Linux Hızlı Destek paketleri yok; gerçek cihazda denenmedi)
- 30.12.2026 13:40 · Windows→macOS dosya yapıştırma ve sürükle-bırak incelemesi başladı · Koddan: Mac tarafı Windows'tan gelen pano iletilerini işliyor (sürüm kapısı 1.0.15 ile açık); Mac'te yapıştırma `/tmp` yer tutucu dosya + ev dizini fsevent gözlemiyle çalışıyor, yalnız Finder'da ve ev dizini altında · Kök neden BULUNMADI: Mac günlüğü ve gerçek cihaz denemesi gerekli · Beklemede
- 30.12.2026 14:30 · Arayüz yeniden tasarımı, adım 1: Google Stitch'te "M2Y Desk Remote UI" projesi (stitch.google.com/projects/1379950872947955172) açıldı; tasarım sistemi + ana ekran için üç konsept üretildi (A Kenar Çubuğu, B Komut Çubuğu, C Pano Şeridi); görüntüler `yerel-onizleme/stitch/` · Karar (Claude): A taban alınır, B'nin tek komut/arama alanı ve seçili cihaz hızlı eylemleri, C'nin alt durum çubuğu ve etkin oturum göstergesi eklenir; kimlik ve parola B'deki gibi küçük çipe indirilmez · Devam (Flutter'a aktarım başlamadı; diğer 16 ekran grubu için Stitch üretimi yapılmadı)
- 30.12.2026 15:35 · 1.0.17 yayında (kompakt masaüstü arayüzü, sunucu hatasında anlaşılır ileti) · dört platform derlendi (macOS ikinci denemede); site 7 dosya GitHub özetleriyle aynı, imzalı surum.json, asgari 1.0.15 korundu, 18 sunucu denetimi geçti; Homebrew tap 1.0.17; winget dalı 1.0.17'ye çevrildi (e339e365) ANCAK başvuru #484126 30.12'de "Stale CLA" gerekçesiyle KAPATILMIŞ: CLA yorumu ve yeniden açma kullanıcıda · Devam (Store paketi, sunucu yeniden başlatma sınaması; gerçek cihazda denenmedi)

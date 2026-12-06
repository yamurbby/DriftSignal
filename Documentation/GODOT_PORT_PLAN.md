# DRIFT//SIGNAL — Godot Taşıma Planı

## ⚠️ GÜNCEL KARAR (2026-12-06): Yandan görünüş

Oyun, ansimuz'un **Cyberpunk Street Environment** paketine göre **yandan kayan (side-view) 2D** olarak yeniden kurulur.
- Paket: https://ansimuz.itch.io/cyberpunk-street-environment, lisansı **CC0**. Yandan görünüşlü piksel parallax arka planlardan oluşur (2 sahne × 3 katman, kesintisiz tekrar eder). Yol/zemin ve oyuncu arabası pakette ayrı asset olarak yok, onları biz yaparız (aynı palet, piksel tarz).
- **Drift çıkarıldı.** Yandan görünüşte kayma açısı oluşmaz. Top-down drift çalışması (Adım 2, commit `2028fcb`) repoda kalır ama oyunun temeli değildir.
- **Signal Lock uyarlaması:** frekans = **hız**. Her sinyal bir hız bandı ister (LOW / MID / HIGH, aralıklar tuning dosyasında). Clarity = bandın içinde kesintisiz kalınan süre. Gaz ve fren radyonun ayar düğmesi gibi çalışır.
- Zorluk yolda gelir: trafik, rampalar/tüneller, yağmur vb. (Adım 5'te).
- Aynen kalanlar: 5 sinyal, 4 müzik katmanı, 5 ses kaydı, LAST TRANSMISSION, gece/neon havası, fontlar, Godot 4.7.2 + Compatibility renderer + web export, commit'lerde Claude satırı olmaması.
- Tür: "gece drift oyunu" → **"gece sürüşü ve radyo avı"**. İsim (DRIFT//SIGNAL) ileride yeniden düşünülebilir.
- Karam'ın geri bildiriminden geçerliliğini koruyanlar: fren çalışmalı, ayarlar ekranı, FPS sınırı, küçük build, müzik katmanlarında clipping olmaması, drift yapmadan (artık: banda girmeden) kilit olmaması.

### Yeni adımlar (yandan görünüş)
**Adım 3 — Yandan sürüş kum havuzu.** Paketin parallax katmanları, piksel ayarları, sonsuz/tekrarlayan sokak, yer tutucu araba, gaz/fren/hız fiziği, takip kamerası, debug HUD (hız, bant, bantta kalma süresi), tuning `.tres`, hız bandı botu.
- Kabul: Klavyeyle hızı istenen bantta 3+ sn tutmak mümkün ama dikkat gerektiriyor; fren makul mesafede durduruyor; görüntü bulanık değil (piksel net).

**Adım 4 — Signal Lock.** Sinyal noktaları sokak boyunca, yaklaşınca cızırtı, hız bandıyla Clarity, kilitte müzik katmanı, FREQUENCIES n/5, LAST TRANSMISSION.

**Adım 5 — Dünya ve araba.** Paketin ikinci sahnesi, bölümler arası geçiş, engeller/trafik, piksel araba sprite'ı, farlar/neon ışıklar, yağmur.

**Adım 6 — Arayüz.** Başlık (paket arka planı + oyun adı), duraklatma, ayarlar (ses, FPS, kalite), bitiş, credits (ansimuz CC0 dahil).

**Adım 7 — Yayın.** Web + Windows export, itch.io, README (Unreal → Godot → yandan görünüş hikâyesi), 30–60 sn video.

---

## (ESKİ) Top-down / 3D plan — 2026-12-05 kararı, artık geçerli değil

Karar (2026-12-05): Hediye hedefi ve 10 Aralık teslim tarihi kalktı. Yeni hedef **hafif, bitmiş, tarayıcıda oynanabilen bir portfolyo/CV oyunu**. Unreal sürümü (D:\DriftSignal, repo yamurbby/DriftSignal-Unreal) prototip olarak kalır. Oyun Godot 4'te yeniden yapılır. Tempo rahat: günde 1–2 saat, toplam 2–3 hafta.

## Neden Godot
- itch.io'da **web build** (tarayıcıda oyna). CV'ye bakan biri 10 saniyede oyuna girer.
- Hafif editör, küçük build (hedef: web < 50 MB, Windows < 150 MB).
- Sahneler (.tscn) ve script'ler (.gd) düz metin, yani Claude Code her şeyi düzenleyebilir.

## Teknik kararlar
- **Godot 4, standart sürüm (GDScript).** .NET/C# sürümü değil, çünkü C# projeleri web'e export edilemez.
- **Compatibility renderer, ilk günden itibaren.** Web export bunu gerektirir.
- Proje klasörü: `D:\DriftSignalGodot`. Public repo: yamurbby/DriftSignal.
- Commit mesajlarında Claude/Co-Authored-By satırı yok.
- Her dış asset `ASSET_REGISTRY.md`'ye yazılır (ad, yazar, lisans, link).

## Unreal'dan ne taşınır
| Taşınır | Yeniden yazılır (mantık aynı) | Bırakılır |
|---|---|---|
| Signal Lock tasarımı, 3 bant, Clarity, sinyal sırası, LAST TRANSMISSION | Clarity hesabı, sinyal bölgeleri, müzik yöneticisi (C++ → GDScript) | Unreal haritası, materyaller, Chaos araç kurulumu |
| Müzik katmanları (4 stem), 5 ses kaydı | HUD (radyo kadranı) | Fab/Megascans paketleri |
| Fontlar (Exo 2, Share Tech Mono, OFL) | Menüler, başlık/bitiş/credits ekranları | Unreal'a özgü dev komutları (Godot'da yeniden) |
| ART_DIRECTION renkleri | Telemetri CSV | |

Not: fal.ai müziği için ücretli bir sürümden önce sahiplik onayı alınacak (AUDIO_PLAN.md).

## Playtest geri bildirimi (Karam, 2026-12-05)
1. Drift "çapraz gitmek" gibi, kayma hissi yok.
2. Drift yapmadan sinyal kilitlendi → kilit için minimum şart ve minimum süre.
3. Kamera çok yakın, yol görünmüyor.
4. Fren neredeyse çalışmıyor.
5. Ayarlar ekranı yok → ses, FPS sınırı, kalite.
6. Kapatınca donma, ısınma, 1 GB build → FPS sınırı (varsayılan 60) + küçük build.
7. "Ses bozuluyor gibi" → müzik katmanları üst üste binince clipping olmamalı (bus limiter).
8. Modifiye fikri → kapsam dışı, belki v2.

## Eski fazlar
**Faz 0 — Kurulum.** ✅ Godot projesi, git, CLAUDE.md, klasör yapısı, Compatibility renderer, FPS sınırı 60.
**Faz 1 — Drift kum havuzu.** ✅ (Adım 2, top-down, commit `2028fcb`) araç, drift tespiti, kamera, debug göstergesi, test pisti, tuş ayarları, drift kilit botu.
**Faz 2–5** → yukarıdaki yandan görünüş adımlarıyla değiştirildi.

## Yardımcı araçlar
- Ana kural dosyası: repodaki `CLAUDE.md`.
- Claude Code, Godot'yu komut satırından çalıştırarak script hatalarını kendisi kontrol eder (headless).
- Eski `art-critic` agent'ı Adım 5'te yeniden kullanılabilir.

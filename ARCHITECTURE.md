# Lyrify architecture

Menü çubuğu uygulaması. Spotify'dan çalan şarkıyı okur, LRCLIB'den sözünü çeker, sözleri yüzen bir barda kayan bir şerit olarak gösterir. Klasör düzeni için `README.md`'ye bak.

## Targets

- `LyrifyKit`: arayüzsüz mantık, SwiftUI yok. `BarText.swift` AppKit'ten yalnız font ölçmek için `NSFont` kullanır. Testler sadece buna bağlı.
- `Lyrify`: uygulama (SwiftUI + AppKit), varsayılan izolasyon `MainActor`. `LyrifyKit`'e bağımlı.
- `LyrifyKitTests`: `LyrifyKit` için unit testler (`Tests/LyrifyKitTests/` altında Kit ile aynı klasör adları).

Bağımlılık yönü: `Lyrify` -> `LyrifyKit`. Tersi yok.

Tek dış bağımlılık: `KeyboardShortcuts` (sindresorhus, 3.1.x), sadece `Lyrify` hedefinde, global kısayol ve kaydedici için. Kaynak paketini (`KeyboardShortcuts_KeyboardShortcuts.bundle`) `build.sh` `.app`'in `Resources` klasörüne kopyalar; kopyalanmazsa ayar penceresi açılınca uygulama çöker.

## Akış

```text
Spotify (AppleScript) -> Spotify.read() / Spotify.seek() (arka plan kuyruğu)
                                  |
AppController.start: refresh() döngüsü (250 ms, gizliyken ya da çalmıyorken 1 sn)
        |                         |
        |                 LyricsSession.refresh()
        |                    |-- reading: SpotifyReading
        |                    |-- LyricsLoader.load(track) -> LyricsCache -> LRCLIB.fetch -> Lyrics
        |                    |-- ArtworkCache.data(for:) -> artwork -> CoverTint
        |                    |-- Timings (şarkı başına kaydırma)
        |                    |-- content: BarContent.make(...) (BarNote dahil)
        |                    `-- menuBarStatus: MenuBarStatus.make(...)
        |
        `--> BarWindow.syncSpotifyPresence()

BarWindow (LyricsPanel) -> BarView (session.content) -> LineStack
MenuBarExtra etiketi    -> session.menuBarStatus
```

- `AppController` ince koordinatör: `LyricsSession` ve `BarWindow`'u kurar, yoklama döngüsünü ve global kısayolu çalıştırır, Welcome penceresini açar.
- `LyricsSession` söz tarafı: Spotify okuması, söz yükleme, kapak, Timing, `content`, `menuBarStatus`, satıra tıklayınca arama (`play(from:)`).
- `BarWindow` pencere tarafı: panel, görünürlük, Lock Position, Lock Position, Click-Through, Hide When Spotify Is Closed, style, Settings penceresi.
- `Lyrics` enum'u: `synced`, `plain`, `instrumental`, `none`. Kaynağın ayırt ettiği durumlar tek boş listeye ezilmez. `lines` yalnız senkronize satırları verir, `seekTime` Timing'i hesaba katar.
- `BarContent.make` saf fonksiyon: aynı girdiden hep aynı bar durumu. `BarNote` bir notun metnini ve SF Symbol'ünü tek yerde tutar. Ekrandaki kelimeler burada ve `BarView`'da.
- `LyricsLoader` bir şarkı için sözleri tutar. Önce `LyricsCache`'e bakar, yoksa `fetch` çağırır. Eski şarkının geç gelen cevabı yeni şarkının sözlerinin yerine geçmez. `fetch` `nil` dönerse (LRCLIB'e ulaşılamadı) 5 sn'de bir yeniden dener ve `isOffline` açık kalır; `.none` "söz yok" demektir. 500 ms'den uzun süren arama `isSlow` olur.
- `LyricsCache` bulunan sözleri tek JSON dosyasında tutar (`~/Library/Application Support/Lyrify/lyrics.json`), en az kullanılan 500 şarkıdan sonra atılır. `.none` saklanmaz. Bozuk dosya boş sayılır.
- `LRCLIB.fetch` önce `/api/get` (tam eşleşme), senkronize söz yoksa `/api/search` (sade başlık, ilk sanatçı, süresi ±5 sn içinde en yakın; synced > instrumental > plain). 429 ve 5xx ulaşılamadı sayılır.
- `Timings` şarkı başına kaydırma (saniye, 0,5 adım). `UserDefaults`'ta `BarStore` üzerinden durur. 0 olan şarkının kaydı yoktur.
- `ArtworkCache` kapakları adrese göre bellekte tutar (20 adet), aynı adres uçuştayken bir kez indirilir. `CoverTint` kapağın ortalama renginden açık ve koyu için tek yumuşak renk üretir; `CoverColor.swift` ortalamayı hesaplar. Sadece şu anki Line'da kullanılır.
- `MenuBarStatus` menü çubuğu simgesinin durumu: `playing`, `paused`, `idle`.
- `BarContent.line` bir `LyricWindow` taşır: şarkının bütün Line metinleri ve şu anki index. `BarView` sadece `session.content`'i okur.

## Bar penceresi

`LyricsPanel` odak almayan, her Space'te ve tam ekran uygulamaların üstünde duran bir `NSPanel`. Bar bir şarkı boyunca sabit boyuttadır: genişlik şarkının en uzun Line'ı (en çok 520 pt), yükseklik sabit. `LineStack` bütün Line'ları tek şerit olarak çizer, Line değişince şerit kayar, odak opaklıkla geçer. Satıra tıklamak `BarWindow.play(from:)` ile `LyricsSession.play(from:)`'i çağırır. `NSHostingView` pencereyi boyutlamaz (`sizingOptions = []`); `BarView` kendi boyutunu `LyricsPanel.fit`'e bildirir, panel büyürken hemen büyür, küçülürken animasyon bitince küçülür. Panel her boyut değişiminde merkezini (`anchor`) sabit tutar. Konum mantığı (`BarPlacement`) `LyrifyKit`'te saf fonksiyonlar: varsayılan konum, ekranda kalma, kayıtlı merkezi geri yükleme. Merkez, görünürlük, görünüm ayarları (`BarStyle`, JSON), Click-Through, Hide When Spotify Is Closed, Timing'ler ve Welcome'ın gösterildiği bilgisi `UserDefaults`'ta (`BarStore`).

- **Lock Position:** bar varsayılan olarak sürüklenir (`BarWindow.drag`); Lock Position açıkken sürükleme hiçbir şey yapmaz (`BarStore.locked`, kalıcı). Sürükleme sürerken `dragging` açıktır ve bar accent çerçeve çizer.
- **Click-Through:** `panel.ignoresMouseEvents` = `clickThrough` (kilitten bağımsız). Tıklamalar geçerken hover durumu sıfırlanır; satıra tıklayıp çalma da kapanır.
- **Hide When Spotify Is Closed:** `syncSpotifyPresence` her yoklamadan sonra çalışır. Spotify `notRunning` ise bar 0,3 sn'de solar ve `orderOut` olur, açılınca geri gelir. Show/Hide Lyrics seçimine (`barVisible`) dokunmaz; `autoHidden` ayrı tutulur.
- **Hover:** üstte kapak, başlık ve sanatçı (yalnız `line` ve `plain` durumlarında) ve bir kapatma düğmesi.
- **Reduce Motion:** şerit kaymak yerine opaklıkla geçer, geçişler kısalır. **Reduce Transparency:** cam yerine opak pencere rengi ve ince çerçeve. İkisi de `BarView`'da ortam değerlerinden okunur (`opaque` Snapshot içindir).

## Seam

`AppController(read:, seek:, loader:, artworks:, defaults:)`: dış dünya dışarıdan verilir.

| Dikişin yeri | Gerçek | Sahte (`Debug/Fakes.swift`) |
| --- | --- | --- |
| Spotify okuma | `Spotify.read` | `FakeSpotify.read` |
| Spotify arama | `Spotify.seek` | `FakeSpotify.seek` |
| Söz çekme | `LRCLIB.fetch` (`LyricsLoader(fetch:)`) | `Fakes.fetch` |
| Önbellek dosyası | `LyricsCache.defaultURL` | geçici dosya (`LyricsCache(url:)`) |
| Kapak indirme | `ArtworkCache.download` | `FakeArtwork.fetch` |
| Ayarlar | `UserDefaults.standard` | `freshDefaults(_:)` |

Snapshot ve self-test uygulamanın gerçek yolundan (`refresh` -> `BarContent.make` -> `BarView`) geçer, sahte veriyle. `tools/verify/snap.sh` ve `tools/verify/selftest.sh` bunları çalıştırır.

## Bilinen sınırlar

- Spotify okuması ve arama (`NSAppleScript`) tek bir arka plan kuyruğunda çalışır, ana thread'i bloklamaz. NSAppleScript thread güvenli değildir: script yalnız o kuyrukta oluşturulur ve çalıştırılır.
- `LyricsLoader.reset()` ve aynı şarkıyı yeniden `load` etmek, çevrimdışı yeniden deneme beklerken ikinci bir yeniden deneme döngüsü başlatabilir (iki döngü de `track == next` görür). Sonuç doğru kalır, yalnız fazladan LRCLIB isteği gider. Gerçekte reklam ya da durma sırasında aynı şarkıya dönülünce olur.
- Sadece LRCLIB: kaydı olmayan şarkı "No lyrics for this song" der. İkinci kaynak `docs/STORIES.md` `## Later`'da.
- Senkronsuz (plain) sözler zaman bilmez; kaymaz, Timing ve satıra tıklama onlarda çalışmaz.
- Bulunamayan söz (`.none`) önbelleğe yazılmaz; şarkı her değiştiğinde yeniden aranır.
- Cam görünüm, gerçek fare/hover, kısayol ve giriş öğesi otomatik test edilemiyor; snapshot'larda cam boş çıkar.
- Build ad hoc imzalı olabilir: Spotify Automation izni her build'de yeniden sorulabilir.

## Ayarlar

`BarStyle` (`LyrifyKit/Settings`) barın görünümü: Appearance, Font, Text Size, Glass. Aynı tip ölçüleri de verir (`textFont`, `lineHeight`, `gap`, `stripHeight`, `width`, `rowHeight`), yani bar hangi fontla çiziliyorsa onunla ölçülür ve bu unit test edilir. `BarWindow.style` değişince kaydeder ve `panel.appearance`'ı ayarlar; `BarView` ve `LineStack` stili doğrudan okur. `SettingsWindow` tek bir pencere, `BarWindow.openSettings()` açar ve uygulamayı öne getirir (Dock ikonu yok). Üç bölüm: General (Open at Login, kısayol kaydedici, Hide When Spotify Is Closed), Lyrics Bar (Appearance, Font, Text Size, Glass), Lyrics (Clear Lyrics Cache). Welcome penceresi ilk açılışta bir kez görünür, menüden tekrar açılır. Uygulamanın ana menüsü olmadığı için Command-W ve Escape pencerelerde ele alınır (`CloseableWindow`).

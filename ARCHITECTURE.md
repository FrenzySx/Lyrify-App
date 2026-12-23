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

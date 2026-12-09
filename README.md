# Video_Wrappers

Batch-Videotranscoding-Wrapper für **NVEncC64** und **FFmpeg** mit automatischer Crop-Erkennung, Qualitätsautomatik, Audio-Behandlung und Metadaten-Bereinigung. Beide Wrapper haben dieselbe Aufrufsyntax; Unterschiede sind in Klammern markiert.

## Features

- **Auto-Crop** — `ffmpeg cropdetect` an 3 relativen Zeitpunkten (15/45/75 %), Median, striktes Snapping auf Standard-Auflösungen (Full-HD- und HD-Tabellen; kein freier Beschnitt)
- **Auto-Quality** — Qualitätsstufe anhand des Jahrzehnts im Dateinamen (`(19xx)` = hq, `(20xx)` = def)
- **Auto-Skip** — bereits im Zielcodec vorliegende Dateien werden verschoben; abweichende Audiospuren werden neu encodiert (Video bleibt `copy`)
- **Audio-Encoding** — AC3, AAC, E-AC3 oder direkte Kopie (auch selektive Streams)
- **Filter/Mode** — Denoise, Sharpening, Super-Resolution, VSR, Deinterlacing, HDR→SDR u. v. m.
- **VHS-Restore** — Feldreparatur + Deinterlacing für VHS-Captures (`vhsRestore`, ONNX-Modell PAL/SECAM; NVEncC only)
- **Startzeitpunkt** — Anfang abschneiden über optionalen 9. Parameter `seek=<hh:mm:ss.ms>`
- **AviSynth** — `*.avs`-Skripte werden ohne Codec-Erkennung direkt eingelesen
- **Tag-Bereinigung** — automatische MKV-Metadaten-Normalisierung via `mkvpropedit`
- **Fehlerbehandlung** — nicht analysierbare Dateien (außer `*.avs`) landen in `_Check/`
- **Hilfsskripte** — `encode-all`, `move-all`, `clean-all` im `bin`
- **Audio-Converter** — `ffmpeg_audio_converter.cmd`: Audiospuren konvertieren, up-/downmixen, taggen, MP3-Export, stumme Spur ergänzen (FFmpeg only)
- **Video-Converter** — `ffmpeg_video_converter.cmd`: SRT extrahieren/einbrennen/muxen, Metadaten strippen, GIF, LUT, Mask/Preview, Cut/Join (FFmpeg only)
- **Debug-Modus** — detaillierte Ausgabe via `set "DEBUG=1"` in der jeweiligen Wrapper-Datei

## Voraussetzungen

Im Pfad verfügbar:

```
ffmpeg.exe
ffprobe.exe
mediainfo.exe
mkvpropedit.exe
mkvmerge.exe
nvencc64.exe
```

## Eingabeformate

Im Arbeitsverzeichnis werden `*.mkv`, `*.mp4`, `*.mpg`, `*.mov`, `*.avi`, `*.webm` und `*.avs` verarbeitet; die Ausgabe landet als `_Converted\<Dateiname>.mkv`.

**AviSynth (`*.avs`):** Die mediainfo-Codec-Erkennung entfällt. NVEncC nutzt den AviSynth-Reader (`--avs`, unabhängig vom `decoder`-Parameter); FFmpeg liest das Skript direkt ein (kein `-hwaccel`, Audio-Mapping optional). Der `chkenc`-Check wird übersprungen. Schlägt bei `crop=auto` die Probe fehl, wird ohne Auto-Crop weiterkodiert; das Skript wird **nicht** nach `_Check` verschoben.

## Aufruf

```
nvencc64_wrapper  <encoder> [audio] [quality] [crop] [filter] [mode] [decoder] [chkenc] [seek=<hh:mm:ss.ms>]
ffmpeg_wrapper    <encoder> [audio] [quality] [crop] [filter] [mode] [decoder] [chkenc] [seek=<hh:mm:ss.ms>]
```

| Pos | Parameter | Default | Beschreibung |
|-----|-----------|---------|--------------|
| 1 | **encoder** | (required) | Videoencoder |
| 2 | **audio** | `ac3` | Audiobehandlung |
| 3 | **quality** | `def` | Qualitätsstufe (NVEncC: QVBR; FFmpeg: CQ) |
| 4 | **crop** | `none` | Crop-Modus / Zielauflösung |
| 5 | **filter** | `none` | Filterkette |
| 6 | **mode** | `none` | Spezialmodi (Deinterlace, FPS, HDR→SDR, Dolby Vision) |
| 7 | **decoder** | NVEncC: `hw`, FFmpeg: `auto` | Hardware-/Software-Decoder |
| 8 | **chkenc** | `true` | Bereits kodierte Dateien erkennen |
| 9 | **seek** | (optional) | Anfang abschneiden: `seek=<hh:mm:ss.ms>` |

### encoder (Position 1)

| Wert | Codec | Profil |
|------|-------|--------|
| `def` / `hevc` | HEVC (H.265) | main |
| `he10` | HEVC (H.265) | main10, 10-bit |
| `h264` | H.264 | high |
| `av1` | AV1 | NVEncC: high; FFmpeg: main |
| `av10` | AV1 10-bit | **FFmpeg only** |

### audio (Position 2)

| Wert | Verhalten |
|------|-----------|
| `ac3` (default) | AC3: Stereo → 192k, 5.1 → 384k, 7.1 → 5.1-Downmix. Beide Wrapper: passende Spuren `copy`, andere neu encodiert |
| `aac` | AAC: Stereo → 128k, 5.1 → 256k. Beide Wrapper: passende Spuren `copy`, andere neu encodiert |
| `aacs` | AAC, alle Spuren 2ch 128k; im Audio-Reencode bleiben konforme AAC-≤2ch-Spuren `copy` |
| `eac3` | E-AC3: Stereo → 320k, 5.1 → 640k. Beide Wrapper: passende Spuren `copy`, andere neu encodiert |
| `copy` | Alle Audiostreams unverändert kopieren |
| `copy1` | Nur Stream 1 kopieren |
| `copy2` | Nur Stream 2 kopieren |
| `copy12` | Streams 1 und 2 kopieren |
| `copy23` | Streams 2 und 3 kopieren |

### quality (Position 3)

<table>
<thead>
<tr><th>Stufe</th><th>NVEncC HEVC</th><th>NVEncC H.264</th><th>FFmpeg HEVC</th><th>FFmpeg H.264</th><th>FFmpeg AV1</th></tr>
</thead>
<tbody>
<tr><td><code>uhq</code></td><td>24</td><td>20</td><td>22</td><td>20</td><td>22</td></tr>
<tr><td><code>hq</code></td><td>26</td><td>22</td><td>24</td><td>22</td><td>24</td></tr>
<tr><td><code>def</code> (default)</td><td>28</td><td>24</td><td>26</td><td>24</td><td>26</td></tr>
<tr><td><code>lq</code></td><td>30</td><td>26</td><td>28</td><td>26</td><td>28</td></tr>
<tr><td><code>ulq</code></td><td>32</td><td>28</td><td>30</td><td>28</td><td>30</td></tr>
<tr><td><code>auto</code></td><td colspan="5">Automatisch anhand Jahr im Dateinamen: <code>(19xx)</code> → hq, <code>(20xx)</code> → def, sonst def</td></tr>
</tbody>
</table>

> NVEncC nutzt für AV1 dieselben Stufen wie HEVC.

### crop (Position 4)

**Automatisch:**

| Wert | Verhalten |
|------|-----------|
| `auto` | `cropdetect` an 3 relativen Zeitpunkten (15/45/75 %), Median; Snapping auf Standard-Auflösungen (Full-HD-/HD-Tabellen); außerhalb der Toleranz → `REJECTED` nach `_Check`; Grund als `WARNING: Auto-crop rejected (<Grund>).` |
| `none` | Kein Crop |

**Vertikaler Crop (schwarze Balken oben/unten, Zielbreite 1920):**
`696`, `752`, `768`, `800`, `804`, `808`, `812`, `816`, `872`, `920`, `960`, `1012`, `1024`, `1036`, `1040`

**Resolutionen (kein aktiver Crop, nur Skalierung):**

| Wert | Auflösung |
|------|-----------|
| `43` | 720x540 (4:3-Downscale; NVEncC `--output-res`, FFmpeg `zscale` spline36) |
| `169` | 960x540 (16:9-Downscale; NVEncC `--output-res`, FFmpeg `zscale` spline36) |
| `720` | 1280x-2 (Breite fix) |
| `720p` | -2x720 (Höhe fix) |
| `720f` | 1280x720 (fest) |
| `1080` | 1920x-2 (Breite fix) |
| `1080p` | -2x1080 (Höhe fix) |
| `1080f` | 1920x1080 (fest) |
| `1440f` | 1440x1080 (fest; FFmpeg skaliert die volle Bildfläche) |
| `2160` | 3840x-2 (Breite fix) |
| `2160p` | -2x2160 (Höhe fix) |
| `2160f` | 3840x2160 (fest) |

**Letterbox-Standards (1920x1080-Basis mit horizontalem Crop):**
`1348`, `1408`, `1420`, `1440`, `1480`, `1500`, `1620`, `1764`, `1772`, `1780`, `1788`, `1792`, `1800`
(`1440` = zentrierter Crop + Ausgabe 1440x1080; FFmpeg croppt nur, skaliert nicht.)

**HD-Letterbox (Basis 1280x720, nur 720p-Quellen):**
`h692`, `h640`, `h580`, `h544`, `h536`, `h464` (Crop-only; ergibt 1280x692 … 1280x464)

**HD-Pillarbox (Basis 1280x720, nur 720p-Quellen):**
`h960`, `h988`, `h1080`, `h1196` (Crop + Ausgabe; ergibt 960x720 … 1196x720)

**Aliase (alle = kein Crop):** `c1`, `c2`, `c3`, `c4`, `c5`, `c6`

**Case-insensitiv:** Alle Token (`encoder`, `audio`, `quality`, `crop`, `filter`, `mode`, `decoder`, `chkenc`) werden ohne Beachtung der Groß-/Kleinschreibung erkannt (`HEVC` = `hevc`, `1080P` = `1080p`).

### filter (Position 5)

| Wert | Effekt |
|------|--------|
| `none` | Kein Filter |
| `edgelevel` | Kantenschärfung (NVEncC: `--vpp-edgelevel` + `--vpp-detailsharpen`; FFmpeg: `unsharp=0.5`) |
| `smooth` | Weichzeichner (NVEncC: `--vpp-msmooth`; FFmpeg: `avgblur=3x3`) |
| `nlmeans` | Rauschreduzierung (`--vpp-nlmeans`+Unsharp bzw. `nlmeans`) |
| `gauss` | Gauß-Weichzeichner (NVEncC: 3px; FFmpeg: `gblur=sigma=1`) |
| `sharp` | Schärfung (NVEncC: `--vpp-msharpen`; FFmpeg: `unsharp=1.0`) |
| `denoise` | Denoise (NVEncC: NVIDIA Webcam-Denoise leicht; FFmpeg: `atadenoise`) |
| `denoiseHQ` | Denoise stark (NVEncC: Webcam-Denoise; FFmpeg: `dctdnoiz`+`atadenoise`) |
| `artifact` | Artefakt-Reduktion (NVEncC: ngx-vsr Denoise q8; FFmpeg: `deblock=weak`) |
| `artifactHQ` | Artefakt-Reduktion stark (NVEncC: q11; FFmpeg: `deblock=strong`) |
| `log` | NVEncC: Packet-Log (`--log-packets`); FFmpeg: Platzhalter (kein Filter) |
| `f1`–`f6` | Aliase = kein Filter |
| `bm3d` | BM3D-Denoise (`--vpp-bm3d`) — **NVEncC only** |
| `vsr`, `vsrArtifact`, `vsrArtifactHQ`, `vsrDenoise`, `vsrDenoiseHQ`, `vsrDeBlur`, `vsrDeBlurHQ`, `vsrDetailRestore`, `vsrDetailRestoreHQ`, `vsrStream`, `vsrStreamHQ` | NVIDIA VSR/NGX-Varianten — **NVEncC only** |
| `deHalo`, `deHalo2` | Feines Dehalo (`--vpp-finedehalo`) — **NVEncC only** |
| `vhsRestore` | VHS-Restore (`--vpp-vhs-restore model=vhs_restore_pal`, bob) — **NVEncC only** |
| `text` | Text einblenden (`drawtext`) — **FFmpeg only** |
| `reverb` | Audio-Rauschentfernung (`afftdn`) — **FFmpeg only** |
| `deblock` | Deblocking/Denoising (`hqdn3d`) — **FFmpeg only** |
| `smooth31`, `smooth63` | Starker/extremer Weichzeichner (`avgblur`) — **FFmpeg only** |
| `gauss5` | Starker Gauß (`gblur=sigma=5`) — **FFmpeg only** |
| `median`, `largemedian` | Median-Filter — **FFmpeg only** |
| `superres`, `superreshq` | Hochskalieren ×2 (Lanczos/Spline) — **FFmpeg only** |
| `ushrp`, `ushrpdenoise`, `ushrpdenoisehq`, `ushrpartifact`, `ushrpartifacthq` | Hochskalieren + Schärfen/Denoise/Artefaktentfernung — **FFmpeg only** |

> `vhsRestore` nutzt `vhs_restore_pal` aus `%CMDPATH%\bin\onnx_models\vhs_restore\`; `mode=bob` verdoppelt die Framerate. Nicht mit `--vpp-onnx-deint` kombinierbar; für SECAM `model=vhs_restore_secam`.

### mode (Position 6)

| Wert | Effekt |
|------|--------|
| `none` | Kein Spezialmodus |
| `deint` | Deinterlacing (NVEncC: adaptiv; FFmpeg: BWDIF) |
| `double` | Frameverdopplung (NVEncC: FRUC; FFmpeg: `minterpolate`) |
| `23fps`, `25fps`, `30fps`, `60fps`, `29fps`, `59fps` | FPS erzwingen |
| `tweak` | Helligkeit/Kontrast/Gamma/Sättigung (NVEncC: VPP; FFmpeg: `eq`) |
| `lighter`, `darker`, `vintage`, `linear` | Curves-Anpassung |
| `hdrToSDR`, `hdrToSDRR`, `hdrToSDRM`, `hdrToSDRH` | HDR→SDR (BT.2390/Reinhard/Mobius/Hable); Token case-insensitiv |
| `dv` / `dolby-vision` | Dolby Vision: NVEncC Passthrough (RPU/Master-Display/MaxCLL); FFmpeg Tonemapping via `libplacebo` |
| `ivtc` | Inverse Telecine + Decimate — **NVEncC only** |
| `rtgmc`, `rtgmcp` | RTGMC-Deinterlacer — **NVEncC only** |
| `framegen`, `framegen4`, `framegen8`, `framegenHQ` | NVVFX Frame-Generation (Ada) — **NVEncC only** |
| `yadif`, `yadifbob` | YADIF-Deinterlacing (bob = doppelte Framerate) — **FFmpeg only** |
| `brighter` | Aufhellen (`eq=brightness=0.03`, wie `lighter`) — **FFmpeg only** |

### decoder (Position 7)

| Wert | Verhalten |
|------|-----------|
| `def` | NVEncC: Hardware (`--avhw`); FFmpeg: automatisch (`-hwaccel auto`) |
| `hw` | Hardware (`--avhw`) — **NVEncC only** |
| `sw` | Software (`--avsw` bzw. kein HW-Beschleuniger) |
| `auto` | Automatische Decoderwahl |
| `cuda` | `-hwaccel cuda -hwaccel_output_format cuda` — **FFmpeg only** |
| `cuvid` | `-hwaccel cuvid` — **FFmpeg only** |
| `vp8`, `vp9`, `vpx` | CUVID-Decoder für VP8/VP9/VPX — **FFmpeg only** |
| `mpeg2` | CUVID + `mpeg2_cuvid` + adaptives Deinterlacing — **FFmpeg only** |

> Bei `*.avs`-Quellen wird kein Hardware-Decoder verwendet; die Auswahl wird ignoriert.

### chkenc (Position 8)

| Wert | Verhalten |
|------|-----------|
| `def` / `true` (default) | Prüft, ob die Quelle bereits im Zielcodec vorliegt → überspringt Neukodierung; abweichende Audiospuren werden bei beiden Wrappern einzeln neu encodiert (Video-Copy) |
| `false` | Immer neu kodieren |

### seek (Position 9, optional)

| Wert | Verhalten |
|------|-----------|
| `seek=<hh:mm:ss.ms>` | Startet erst ab dieser Position, z. B. `seek=00:00:30.989`; Format `[hh:]mm:ss[.ms]`, wird in `:VALIDATE_SEEK` geprüft |

- cmd.exe splittet an `=`; der Wrapper setzt `seek` + Wert wieder zusammen — ohne Quotes und mit `"seek=…"` möglich.
- NVEncC `--seek` ist keyframe-basiert (Ausgabe beginnt am nächsten Keyframe); FFmpeg setzt `-ss` vor den Input.
- Gilt für alle Dateien des Laufs; ungültige Werte brechen vor dem Encoding ab.

## Auto-Crop im Detail

1. **Probe:** `cropdetect=limit=20:round=2:reset=0` an 3 relativen Zeitpunkten (15/45/75 %; Clips <1,5 s: 0.2/0.6/1.0 s)
2. **Median:** aus plausiblen Ergebnissen (Fenster <50 % der Quellfläche werden verworfen)
3. **Mapping:** strikt auf Standard-Auflösungen (Full-HD-/HD-Tabellen); Über-Crop max. 4 px, Unter-Crop max. 8 px
4. **Validierung:** Reject bei Asymmetrie, Windowbox, Anamorphie (außer SAR 0,995–1,005) oder Toleranzüberschreitung → `_Check` mit Grund

Die HD-Tabellen (`1280x720`-Basis) gelten für HD-Quellen; Full-HD-Quellen nutzen die 1080p-Tabellen. Quelle < `960x464` → Reject.

## Audio-Reencode bei bereits kodiertem Video

Liegt der Videostream bereits im Zielcodec vor (`CHECK_ENCODED=1`), werden die Audiospuren geprüft:

- **`copy`/`copy1`/`copy2`/`copy12`/`copy23`:** unverändertes Verschieben nach `_Converted`; Track-Filter werden ignoriert.
- **`ac3`/`aac`/`eac3`** (oder leer): Sind alle Spuren konform (oder kein Audio vorhanden), wird verschoben. Sonst bleibt die Quelle unangetastet; FFmpeg erzeugt die Ausgabe mit `-c:v copy`:
  - konforme Spuren: `-c:a:<idx> copy`
  - abweichende Spuren: AC3 (2ch 192k, >2ch 384k/5.1-Downmix), AAC (128k/256k), E-AC3 (320k/640k)
  - **`aacs`:** AAC, alle Spuren 2ch 128k (FFmpeg: im Audio-Reencode nur abweichende Spuren; konforme AAC-≤2ch bleiben `copy`)
- Untertitel, Kapitel und Anhänge (Fonts) werden übernommen; danach `EDIT_TAGS`, `REMUX_IF_NEEDED`, 5-s-Countdown. Fehlerfall: `.part.mkv` wird gelöscht, Quelle bleibt unverändert.

## Metadaten-Bereinigung (Tag-Edit)

Nach der Kodierung werden MKV-Metadaten via `mkvpropedit` normalisiert:

- **Video-Track:** Sprache `und`, Default/Forced-Flags 0, Name gelöscht
- **Audio:** erster deutscher Track (`ger`/`deu`) wird Default
- **Subtitles:** Forced-Tracks korrekt geflaggt (erster Forced = Default+Forced)
- **Track-Namen:** reine Sprachnamen (`Deutsch`, `English`), `Full`, `SDH`/`Forced` normalisiert oder gelöscht

## Debug-Modus

In der jeweiligen Wrapper-Datei im INIT-Bereich:

```cmd
set "DEBUG=1"
```

Aktiviert detaillierte Ausgabe der Crop-Erkennung, Encoder-Parameter und Zwischenergebnisse.

## Arbeitsablauf

1. Alle Videodateien im aktuellen Ordner werden nacheinander verarbeitet.
2. Pro Datei: Codec-Prüfung (bei `*.avs` entfällt sie) → ggf. Auto-Crop → Encoding nach `_Converted/<name>.mkv`.
3. Nach dem Encoding: 5 s Pause, dann nächste Datei.
4. Am Ende: Speicherersparnis (Quellgrößen vs. Ausgabegrößen); bei leerem Ordner keine Meldung.

## Fehlerbehandlung

- **Unbekannter Codec** → `_Check/` (nicht bei `*.avs`)
- **Crop-Probe fehlgeschlagen** → `_Check/` (bei `*.avs`: Warnung, Weiterkodierung ohne Crop)
- **Asymmetrische Balken / Windowbox / Anamorphie** → `_Check/`
- **Quelle zu klein** (< `960x464`) → `_Check/`
- **Tag-Edit fehlgeschlagen** → `_Check/`
- **Audio-Reencode fehlgeschlagen** → `.part.mkv` wird gelöscht, Quelle bleibt unverändert

## Technisch lösbare Unterschiede

Stand 2026-12-09 — nur Abweichungen, die ohne grundlegende Architekturänderung angleichbar wären:

| Merkmal | Nur in | Lösbar durch | Aufwand | Art |
|---|---|---|---|---|
| `av10` (AV1 10-bit) | FFmpeg | NVEncC: `--output-depth 10` beim `av1`-Token | gering | exakt (GPU-abhängig) |
| Decoder `hw` | NVEncC | FFmpeg: Alias `hw` → `auto` | trivial | exakt |
| `yadif`, `yadifbob` | FFmpeg | NVEncC: `--vpp-yadif` bzw. `mode=bob` | gering | exakt |
| `ivtc` | NVEncC | FFmpeg: `fieldmatch,decimate` | mittel | ähnlich |
| `bm3d` | NVEncC | FFmpeg: `bm3d`-Filter | gering | ähnlich |
| `deblock` | FFmpeg | NVEncC: `--vpp-deblock` | gering | Näherung |
| `brighter` | FFmpeg | NVEncC: `--vpp-curves preset=lighter` | gering | Näherung |
| `gauss5` | FFmpeg | NVEncC: `--vpp-gauss 5` | trivial | exakt |
| `reverb` | FFmpeg | NVEncC: `--audio-filter afftdn` (Test nötig) | mittel | Näherung |
| `text` | FFmpeg | NVEncC: `--vpp-subburn` mit generierter ASS-Datei | hoch | Näherung |
| `smooth31`, `smooth63` | FFmpeg | NVEncC: `--vpp-gauss`/`--vpp-smooth` (kein 31/63-px-Äquivalent) | mittel | nur Näherung |
| `superres`, `superreshq`, `ushrp*` | FFmpeg | NVEncC: `--vpp-resize` + `--vpp-unsharp` | mittel | Näherung |

Nicht ohne Weiteres lösbar: `vsr*` (NGX-VSR), `rtgmc*`, `framegen*`, `deHalo*` (kein direktes FFmpeg-Äquivalent), `median`/`largemedian` (NVEncC hat keinen Median-Filter), `cuda`/`cuvid`/`vp8`/`vp9`/`vpx`/`mpeg2`-Decoder (NVEncC bietet nur `--avhw`/`--avsw`), `av1`-High-Profil (FFmpeg nur Main für 4:2:0).

## Hilfsskripte im `bin`

| Skript | Aufgabe |
|--------|---------|
| `encode-all.cmd` | Batch-Lauf: `nvencc64_wrapper hevc ac3 auto auto` im aktuellen Ordner, danach `HQ`/`LQ`/`HEVC` und `_Various` (NVEncC-Wrapper) |
| `move-all.cmd` | verschiebt fertige `_Converted`-Dateien in Film-/Serienordner; die Pfade werden beim Deployment aus `.___PUSH___.cmd` eingesetzt; Serien-Heuristik `S[0-9][0-9]`/`S[0-9]E[0-9]` |
| `clean-all.cmd` | räumt lose Sidecars in Filmordnern auf („lose Datei gewinnt") und verschiebt Nachzügler; keine Log-Meldungen |

> `clean-all.cmd` nicht laufen lassen, solange Download/Kopie läuft: Bei `<Titel> (1).mkv` wird das Original gelöscht und die Kopie umbenannt.

## Beispiele

```cmd
nvencc64_wrapper hevc ac3
ffmpeg_wrapper hevc ac3
```
Standard: HEVC, AC3, Qualität def, kein Crop, kein Filter.

```cmd
nvencc64_wrapper hevc ac3 auto auto
ffmpeg_wrapper hevc ac3 auto auto
```
Automatische Qualität + automatischer Crop.

```cmd
nvencc64_wrapper hevc copy auto 1080 vsr
ffmpeg_wrapper hevc copy auto 1080 ushrp
```
HEVC, Audio Kopie, Auto-Qualität, 1080p; NVEncC mit VSR, FFmpeg mit Upscaling+Schärfen.

```cmd
nvencc64_wrapper he10 copy hq 1080 gauss sw false
ffmpeg_wrapper he10 copy hq 1080 gauss sw false
```
10-bit HEVC, Audio Kopie, hq, Gauss, Software-Decoder, immer neu kodieren.

```cmd
nvencc64_wrapper hevc eac3 auto none vsrDenoise auto false
ffmpeg_wrapper hevc eac3 auto auto ushrpdenoise auto false
```
HEVC, E-AC3, Auto-Qualität; NVEncC mit ngx-vsr-Denoise, FFmpeg mit Upscaling+Denoise.

```cmd
nvencc64_wrapper av1 aac lq 720p sharp
ffmpeg_wrapper av1 aac lq 720p sharp
```
AV1, AAC, lq, 720p-Höhe, Schärfung.

```cmd
nvencc64_wrapper hevc ac3 auto none none hdrToSDR
ffmpeg_wrapper hevc ac3 auto none none HDRtoSDR
```
HDR→SDR (BT.2390).

```cmd
nvencc64_wrapper hevc copy hq none vhsRestore
```
VHS-Restore (NVEncC only): Feldreparatur + Deinterlacing, doppelte Framerate.

```cmd
nvencc64_wrapper hevc ac3 auto none rtgmc none hw true seek=00:00:30.989
ffmpeg_wrapper hevc ac3 auto none yadif none sw true seek=00:00:30.989
```
Anfang abschneiden + Deinterlacing (NVEncC RTGMC, FFmpeg YADIF).

## Täglicher Gebrauch

```cmd
nvencc64_wrapper hevc ac3 auto auto
ffmpeg_wrapper hevc ac3 auto auto
```

## FFmpeg-Converter (FFmpeg only)

### Audio-Converter (`ffmpeg_audio_converter.cmd`)

Konvertiert/etikettiert Audiospuren; Video wird kopiert. Ausgabe `_Converted\<Name>.mkv` (bzw. `.mp3`), vorhandene Ausgaben werden übersprungen, Fehler → `_Check/`.

```
ffmpeg_audio_converter <profil> [select]
```

| Profil | Verhalten |
|--------|-----------|
| `ac3` | AC-3, 192k (≤2ch)/384k (>2ch); passende AC-3-Spuren werden kopiert |
| `ac351` | AC-3, Ziel 5.1, 384k |
| `ac351u` | wie `ac351`, 1–2ch-Quellen per UpMix auf 5.1 |
| `ac320` | AC-3, Ziel 2.0, 192k |
| `ac320d` | wie `ac320`, >2ch per DownMix auf 2.0 |
| `aac` / `aac20` | AAC, Ziel 2.0, 128k/256k |
| `aac20d` | wie `aac20`, >2ch per DownMix |
| `aac51` | AAC, Ziel 5.1 |
| `aac51u` | wie `aac51`, 1–2ch per UpMix |
| `eng` / `ger` | nur Taggen (Sprache `eng`/`ger`, kein Re-Encode) |
| `copy` | alle Spuren kopieren (mit `select` nur deu/ger/eng) |
| `mp3` | erster Audio-Track → MP3 320k Stereo ohne Video (`_Converted\<Name>.mp3`) |
| `silence` | hängt stummen AAC-Track (Stereo, 192k) an; vorhandene Streams werden kopiert |

**Matching:** kopiert nur bei passendem Codec **und** Kanal-Klasse (2.0 = 1–2ch, 5.1 = 3–6ch); 7.1 (8ch) wird bei 5.1-Ziel per `-ac 6` downgecodet. Up-/DownMix nur bei neu zu kodierenden Spuren.

**`select`** (optional): nur `ger`/`deu`- und `eng`-Spuren (DE zuerst, Quellreihenfolge).

```cmd
ffmpeg_audio_converter ac351 select
ffmpeg_audio_converter aac51u
ffmpeg_audio_converter copy select
ffmpeg_audio_converter mp3
ffmpeg_audio_converter silence
```

### Video-Converter (`ffmpeg_video_converter.cmd`)

```
ffmpeg_video_converter <profil> [param]
```

| Profil | Aufgabe | Ausgabe |
|--------|---------|---------|
| `srt_extract` | alle Untertitelspuren als SRT (`<Name>.DE\|EN\|UN[.Forced][.N].srt`) | `_Converted\*.srt` |
| `srt_burn` | `<Name>.srt` einbrennen | `_Converted\<Name>.mkv` |
| `srt_merge` | passende `<Name>.*.srt` muxen (DE, EN, UN; Forced zuerst) | `_Converted\<Name>.mkv` |
| `strip` | globale Tags, Kapitel, Stream-/Statistik-Tags entfernen (nur `*.mkv`); Attachments bleiben | `_Converted\<Name>.mkv` |
| `gif` | 2-Pass-GIF (`palettegen`/`paletteuse`) | `_Converted\<Name>.gif` |
| `lut <datei>` | LUT anwenden (`.cube`→`lut3d`, Bild→`haldclut`) | `_Converted\<Name>.mkv` |
| `mask` | Frame bei 05:00 → `<Name>_mask.png` + 30-s-Clip `<Name>_clip.mkv` | aktueller Ordner |
| `cut` | jede `*.mkv`/`*.mp4` → `<Name>_part_00.mkv`, … (300 s, stream-copy) | aktueller Ordner |
| `join` | alle `<Name>_part_*.mkv` → `<Name>.mkv` (concat, stream-copy) | aktueller Ordner |

**Skip-Verhalten:** `cut` prüft vorhandene Parts, `join` vorhandene `<Name>.mkv` → `SKIP: …`. Quelldateien/Parts werden nie gelöscht.

**Encoding (nur `srt_burn`/`lut`):** `hevc_nvenc` (main, `preset p7`, `tune hq`, `cq 26`, `multipass fullres`, spatial/temporal AQ, `lookahead 24`, `refs 4`, `bf 3`, `b_ref_mode middle`) auf `yuv420p`; Audio → AC3 (vorhandenes AC3 wird kopiert), Untertitel werden kopiert.

```cmd
ffmpeg_video_converter srt_extract
ffmpeg_video_converter srt_burn
ffmpeg_video_converter srt_merge
ffmpeg_video_converter strip
ffmpeg_video_converter gif
ffmpeg_video_converter lut haldclut_regrade.png
ffmpeg_video_converter mask
ffmpeg_video_converter cut
ffmpeg_video_converter join
```

## Start-Wrapper im `bin` (FFmpeg only)

`funac.cmd` bzw. `funvc.cmd` rufen die Converter mit `%*` auf; ohne Parameter zeigen sie die Usage:

```cmd
funac ac3 select
funvc strip
funvc lut haldclut_regrade.png
```

## Manual

Für weiterführende Fragen: [Wiki](https://github.com/rainman74/Video_Wrappers/wiki)

---

## Lizenz

Private use / experimental. No warranty.

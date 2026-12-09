# Projekt: FFmpeg_Wrapper

Batch-Wrapper für `ffmpeg.exe` (NVENC-Hardwareencoding) plus zwei Master-Converter für gezielte Audio-/Video-Aufgaben. Zielplattform: **Windows 11**, cmd.exe. Deployment über `.___PUSH___.cmd` im Monorepo-Root (xcopy aus `shared\`, `nvencc\` und `ffmpeg\` → `%CMDPATH%\bin`, dann `git commit/push`).

## Dateien im Repo

| Datei | Zweck |
|---|---|
| `ffmpeg_wrapper.cmd` | Haupt-Wrapper: Encoder/Audio/Qualität/Crop/Filter/Mode/Decoder + Token-Validierung, `_Converted`/`_Check`, EDIT_TAGS/REMUX |
| `ffmpeg_avs.cmd` | AviSynth-Batch: Auswahl 1 = H.264/AC3 (ARCHIVE), 2 = FFV1/AC3 (UPSCALE), 3 = HEVC/AC3 (STANDARD) |
| `ffmpeg_audio_converter.cmd` | Master für Audiospuren: konvertieren, up-/downmixen, taggen, MP3-Export, stumme Spur |
| `ffmpeg_video_converter.cmd` | Master für Video: SRT extrahieren/einbrennen/muxen, Metadaten strippen, GIF, LUT, Mask, Cut/Join |
| `README.md` | Nutzer-Doku (wird von `. ___PUSH___.cmd` **nicht** nach bin kopiert) |

**Nur im `bin` (nicht im Repo):** `funac.cmd`, `funvc.cmd` (Start-Wrapper mit `CALLER_NAME`), `cube.cmd`, `clut.cmd` (HaldCLUT/Cube-Erzeugung).

## Konventionen der Converter

- Aufbau: `:INIT` (Flags, Bitraten, Filter, `INPUT_GLOBS`) → `:SETPROFILE` → `:MAIN` → `RUN_*`-Helfer → `:VALIDATE-PARAMS` → `:USAGE` → `:END`
- **Keine REM-Zeilen** in den Converter-Skripten; Echos nur für Fortschritt/`WARNING`/`ERROR`/`SKIP`
- `setlocal enabledelayedexpansion`, Tabs als Einrückung, CRLF, ASCII
- Ausgabe immer `_Converted\<Name>.<ext>` (Ausnahme: `mask`, `cut`, `join` im aktuellen Ordner); vorhandene Ausgaben werden übersprungen; Konvertierungsfehler lassen die Quelle stehen (Teil-Ausgabe gelöscht, kein `_Check`-Move) — `_Check\` nur im `ffmpeg_wrapper` für Vorprüf-/Nachbearbeitungsfehler (siehe Abschnitt „Abbruch-/CTRL+C-Sicherheit")
- **Bei „nichts zu tun" wird keine Meldung ausgegeben** (kein `No files found.`, keine `[INFO] Savings`-Zeile — beides am 2026-11-12 entfernt)
- `USAGE`/Fehlermeldungen über `:PRINT_TOK` + `CALLER_NAME` (bei Aufruf über `funac`/`funvc` erscheint der Wrapper-Name)
- Zweiter Parameter: nur wo sinnvoll (`select`, LUT-Datei); sonst ERROR „takes no second parameter"

### Audio-Converter (`ffmpeg_audio_converter <profile> [select]`)

- Profile: `ac3 ac351 ac351u ac320 ac320d aac aac51 aac51u aac20 aac20d eng ger copy mp3 silence`
- Copy-Regel: Codec **und** Kanal-Klasse müssen passen (2.0 = 1–2ch, 5.1 = 3–6ch, >6ch = 7.1→immer `-ac 6`)
- Up-/DownMix per `-filter:a:N` nur auf tatsächlich zu kodierenden Spuren; `-ac` + `-rematrix_maxval 1.0` global
- DownMix-Filter: `pan` + `volume=0.5` + `alimiter=limit=0.95:level=0`; UpMix: `pan=5.1(side)` mit 0.3-Differenz-Surround
- `select`: nur deu/ger/eng, DE zuerst; `mp3`: erster Audio-Track → 320k Stereo ohne Video, `.mp3`-Inputs werden nur verschoben; `silence`: stummer AAC-Track am Ende, `select` ignoriert

### Video-Converter (`ffmpeg_video_converter <profil> [param]`)

- Profile: `srt_extract srt_burn srt_merge strip gif lut mask cut join`
- Encoding nur bei `srt_burn`/`lut`: `hevc_nvenc` main, p7, tune hq, cq 26, multipass fullres, spatial/temporal AQ, lookahead 24, refs 4, bf 3, `-pix_fmt yuv420p`; Audio → AC3 (copy bei AC3, sonst 192k/384k nach Kanalzahl)
- `srt_extract`: alle Subtitle-Spuren → `<Name>.<DE|EN|UN>[.Forced][.N].srt` (ger/deu→DE, eng→EN, sonst UN, Forced aus disposition)
- `srt_merge`: alle passenden SRTs einmuxen, Reihenfolge DE → EN → UN, Forced jeweils zuerst; Forced-Spuren `-disposition:s:N forced+default`; vorhandene eingebettete Subs bleiben
- `strip`: nur `*.mkv`; ffmpeg-Remux (`-map 0 -c copy -map_metadata -1 -map_chapters -1`, Attachment-`filename`-Metadata pro Attachment) + `mkvpropedit -t all: --delete-track-statistics-tags -e info -s writing-application= -s muxing-application=`; Attachments bleiben, Sprachen/Titel entfallen
- `cut`: jede `*.mkv`/`*.mp4` → `<Name>_part_%02d.mkv` (Segment 300 s, copy); Skip wenn Parts existieren (Wildcard)
- `join`: alle `<Name>_part_*.mkv` → `<Name>.mkv` (concat); Skip wenn `<Name>.mkv` existiert
- **Nie löschen**: Quellen, Parts und Ausgaben bleiben erhalten; nur die temporäre Concat-Liste in `%TEMP%` wird gelöscht

## Deployment / Push

- `.___PUSH___.cmd` im Monorepo-Root ausführen: kopiert `shared\*.cmd`, `nvencc\*.cmd` und `ffmpeg\*.cmd` → `%CMDPATH%\bin`, dann `git add .`, `git commit -m "Updates"`, `git push`
- **Repo ist maßgeblich:** `. ___PUSH___.cmd` überschreibt `bin` direkt mit der Repo-Version. **Custom Crops und Filter (`cX`/`fX`) sind nicht zu beachten** — im `ffmpeg_wrapper` (`c1`–`c6`/`f1`–`f6`) wie im `nvencc64_wrapper` des `nvencc\`-Ordners (`smooth`/`nlmeans`/`f1`–`f3`) sind das nur temporäre Werte, die jederzeit zurückgesetzt werden; maßgeblich ist immer die Repo-/Standardversion, kein Sichern/Zurückspielen nötig

## Fallstricke (aus der Praxis)

- Klammern in `echo`-Texten innerhalb von `if (...)`-Blöcken müssen escaped werden (`^(` `^)`), sonst cmd-Syntaxfehler
- In `for`-Schleifen keine `%%Duration…`-Templates (kollidiert mit For-Variablen) → solche Aufrufe in Unterroutinen auslagern
- `for /f`-Backquotes: `=`/`,` müssen mit `^` escaped werden (`stream^=index`); `-filter:a:N` statt globalem `-af` (Copy-Streams!)
- Dateinamen mit `!` sind wegen Delayed Expansion problematisch; LUT-Dateien werden als `_lut_tmp.<ext>` in den Ordner kopiert (Pfad-Escaping vermeiden)
- `-map_metadata -1` entfernt auch Stream-Tags (Sprach-/Titel-Tags) — beim `strip` gewollt, sonst nicht verwenden
- ffmpeg-Mappings: Audio-Codec-Argumente immer pro Stream (`-c:a:N`), sonst „Multiple -codec options specified"

## Zweistufige Codec-/Stream-Prüfung (Audio-Reencode-Pfad, 2026-11-27)

Stand `ffmpeg_wrapper.cmd`: **1256 Zeilen** (Stand 2026-12-09). Bei `CHECK_ENCODED=1` (Parameter 8 leer/`def`/`true`) und passendem Video-Codec wird zusätzlich das Audio geprüft: `:SETAUDIO` setzt `AUDIO_MODE` (Z. 93–113), die neue Routine `:CHECK_AUDIO_STREAMS` (Z. 266–313) liest `ffprobe -select_streams a -show_entries stream=index,codec_name,channels -of csv=p=0` und baut `FF_AUDIO_ARGS`/`FF_AUDIO_INFO`.

- **Fall A — `copy`/`copy1`/`copy2`/`copy12`/`copy23`:** `AUDIO_MODE=copy` → unverändertes Verschieben/Muxen nach `_Converted`, `SKIP_FILE=1`; Track-Filter werden bei bereits encodiertem Video ignoriert.
- **Fall B — `ac3`/`aac`/`eac3` (leer = ac3):** keine Audiospuren **oder** alle Spuren konform → bisheriges Verschieben (`TARGET_DIR`). Mindestens eine Spur abweichend → `TARGET_DIR` bleibt leer, `AUDIO_ONLY_FFMPEG=1` (Entscheidungsmatrix Z. 352–366).
- **Stream-Regeln:** nur abweichende Spuren werden neu encodiert, konforme bleiben `-c:a:<idx> copy` (auch bei abweichender Bitrate). `ac3`: ≤2ch 192k / >2ch 384k (`-ac:a:<idx> 6`, 7.1→5.1); `aac`: 128k/256k; `eac3`: 320k/640k. Ein `aacs`-Token existiert in diesem Wrapper nicht (`TOK_AUDIO` unverändert).
- **FFmpeg-Aufruf (Z. 401–408):** `-map 0:v -map 0:a? -map 0:s? -map 0:t? -map_chapters 0 -c:v copy -c:s copy -c:t copy <FF_AUDIO_ARGS>` → `_Converted\<Name>.part.mkv`; danach Rename, `EDIT_TAGS`, `REMUX_IF_NEEDED`, 5-s-Countdown. Quelle bleibt unangetastet; bei Fehler `.part.mkv` löschen + `WARNING: FFmpeg audio re-encoding failed or cancelled. Source not moved.` und `exit /b`. `FF_AUDIO_INFO` wird nach der Schleife um das abschließende `"; "` bereinigt (`!FF_AUDIO_INFO:~0,-2!`).
- **VIDEO_MATCH:** `hevc`/`he10` → `ENCODER=hevc_nvenc` → HEVC; `h264` → `h264_nvenc` → AVC; `av1`/`av10` → `av1_nvenc` → AV1.
- **Grenze:** `mediainfo --Inform=Video;%Format%` liefert bei mehreren Videospuren verketteten Text (z. B. `HEVCHEVC`) → kein Video-Match → normaler Encode-Pfad. Bewusst so: mehrdeutige Video-Lagen werden nicht automatisch verarbeitet.

**Tests (2026-11-27, real):** gemischt (`ac3` 2ch copy + `aac` 6ch → `ac3` 6ch 384k), alle konform → Verschieben, `copy`/`copy1` → Verschieben, ohne Audio → Verschieben, `aac`-/`eac3`-Ziel, `he10`-Ziel, `av1`/`av10`-Ziel (libsvtav1-Quelle) → Audio-Pfad mit Video-Copy; **Video-MD5 identisch**, Quelle bleibt, Untertitel + Font-Attachment erhalten, MP4-Quelle → MKV-Ausgabe, `CHECK_ENCODED=false` → normaler Encode-Pfad unverändert. Token-Tabellen und bestehende Routinen unverändert.

## Seek-Parameter (2026-11-30)

Optionaler 9. Parameter `seek=<hh:mm:ss.ms>` (alternativ `seek` als 9. Argument + Wert als 10.), analog `nvencc64_wrapper`:

- **Parsing:** `:INIT` setzt `SEEK_ARG=%~9`; bei getrenntem `seek` holt `:GET_ARG10` den 10. Parameter. `:VALIDATE-PARAMS` prüft per `:VALIDATE_SEEK` (PowerShell-Regex `^(?:[0-9]+:)?(?:[0-9]+:)?[0-9]+(?:\.[0-9]+)?$`); Fehler → `ERROR: Invalid/Missing value for seek at position 9…`.
- **Verwendung:** `SEEK_PARAM=-ss <wert>` wird vor `-i` gesetzt — im Haupt-Encode **und** im Audio-Reencode-Pfad (Video-Copy), damit Seek für beide Konvertierungen gilt.
- **Usage:** `[seek=<hh:mm:ss.ms>]` in `:USAGE`, eigener `:PRINT_TOK`-Eintrag (`TOK_SEEK`, Sonderfall wegen `<`/`>`), Beispiel `… seek=00:00:30.989`.
- **Tests (2026-11-30):** ohne Seek 30 s; `seek=00:00:10.000` → 20 s; `seek=10` → 20 s; `SEEK=00:00:05` → 25 s (case-insensitiv); `seek=abc`/`seek` ohne Wert → ERROR, keine Ausgabe.

## Auto-Crop & Crop-Tokens (Stand 2026-11-30)

`:SETCROP` (Z. 114–182) hat jetzt **59 Tokens** wie `nvencc64_wrapper` (`TOK_CROP` Z. 944). Neu 2026-11-30: `43`/`169` (`zscale=w=720:h=540` bzw. `960:540:filter=spline36`), `752`, `920`, `1408`, `1620`, 720p-vertikal `h464 h536 h540 h544 h580 h640 h692`, 720p-Pillarbox `h960 h988 h1080 h1196`. Crop-Werte sind absolute ffmpeg-Crops (`crop=W:H:X:Y`, 1080p- bzw. 720p-Basis); `43`/`169` skalieren per `zscale` spline36. Das Mapping ist **case-insensitiv** für **alle** Token-Parameter (`encoder`, `audio`, `quality`, `crop`, `filter`, `mode`, `decoder`, `chkenc`; `if /i`, z. B. `HEVC` = `hevc`, `1080P` = `1080p`), inkl. der Qualitäts-Fallbacks (`!ACTUAL_Q!`/`!REQ_Q!`); `1440` croppt zentriert (240 px je Seite), `1440f` skaliert wie NVEncC die volle Bildfläche (`zscale=w=1440:h=1080:filter=spline36`).

Auto-Crop (PS-Probe Z. 968–1166, `:RUN_PROBE` Z. 802–839, `:MAIN` Z. 457–488) ist an den NVEncC-Wrapper angeglichen:

- **Duale Whitelist:** 1080-Tabelle (TotalV 0/40/44/56/68/120/160/208/264/268/272/276/280/312/328/384) und 1080-Breiten (1348/1408/1420/1440/1480/1500/1620/1764/1772/1780/1788/1792/1800); 720-Tabelle (0/28/80/140/176/184/256) und 720-Breiten (960/988/1080/1196); Auswahl `$Use1080 = Breite ≥1600 oder Höhe ≥1000`.
- **Proben:** 3 relative Zeitpunkte 15/45/75 % der Laufzeit (min. 0,2 s; Fallback 0,2/0,6/1,0 s) — funktioniert auch bei kurzen Clips (<20 min).
- **cropdetect-Schwelle:** `limit=20` (seit 2026-12-09; vorher 24) — verhindert Fehlalarme in dunklen Szenen, echte (auch verrauschte) Balken werden weiter erkannt.
- **Vorprüfungen/Rejects:** ungerade Maße, zu klein (<960×464), SAR != 1:1 (Toleranz 0,5 %: 0,995-1,005, z. B. 481:480), Windowbox, vertikale Asymmetrie >10, einseitiger Crop, horizontale Asymmetrie >2, Toleranz über `SnapOver`/`SnapUnder` (4/8), kein Cropdetect-Ergebnis, unplausible Fenster (<50 %).
- **Contract:** Probe schreibt `SET PROBE_CROP_RECT=W:H:X:Y` bzw. `SET PROBE_REJECT=Grund`; `:RUN_PROBE` liefert `AUTO_RECT`/`PROBE_REASON`; `:MAIN` setzt `CROP_VAL=crop=!AUTO_RECT!` und warnt mit Grund (`WARNING: Auto-crop rejected (…). Moving file to _Check.`; bei AVS weiter ohne Crop). Kein `_Check`-Move bei Erfolg, keine hardcodierte 1920/1080-Basis mehr. PS-Aufruf mit `-NoProfile -NonInteractive` (wie NVEncC).
- **Tests (2026-11-30):** 84/84 Fälle grün — 51 Tokens (exakte Zielmaße), 30 Auto-Crop-Szenarien (1080/720 letterbox+pillarbox, No-Crop, 7 Rejects mit Grund inkl. No-Cropdetect), 2 Regression (Crop+Filter, zscale), 1 Case-Test (`720P`). Quelle bleibt bei Reject erhalten, `_Check`-Move nur mit Grund.
- **Tests `limit=20` (2026-12-09):** `The Chosen - S06E01` (1920×800, dunkle Szenen) → `PROBE_CROP_RECT=1920:800:0:0` (vorher mit 24: Reject); synthetische Balken 140/140 (sauber und verrauscht) → `1920:800:0:140`.
- **Tests SAR-Toleranz (2026-12-09):** `How to Rob A Bank` (1920×1040, SAR 481:480) → `PROBE_CROP_RECT=1920:1040:0:0` (vorher Anamorph-Reject); `51:50`/`64:45` weiterhin Reject.

### Reminder / Backlog (nicht implementiert)

Falls `limit=20` in dunklen Szenen weiterhin Fehlalarme erzeugt, sind zwei Eskalationsstufen vorgesehen:

1. **`limit=16`** — nur echte Schwarzwerte (Limited-Range 16 / Full-Range 0); empfindlich gegen Rauschen/Ringing in echten Balken.
2. **Konsistenzprüfung:** Messfenster verwerfen, wenn `TotalV`/`TotalH` der drei Läufe um mehr als ~4 px streuen; bleibt danach kein plausibles Fenster → **Passthrough statt Reject** (kein `_Check`-Move).

## Toter Code im `ffmpeg_wrapper.cmd` (Stand 2026-11-30)

**Aktuell kein toter Code bekannt.** Entfernt: 2026-11-25 `RESIZE_PARAM`/`RESIZE_REQUIRED`/`FILTER_HAS_RESIZE`/`FILTER_HAS_SCALE_CUDA`/`FILTER_HAS_HWUPLOAD`; 2026-11-30 die ehemalige NVEncC-Resize-Kette `NVEnc_Res`/`AUTO_RES`/`TEMP_RES` (Probe schreibt nur `PROBE_CROP_RECT`), Debug-`!CROP!` (nutzt `CROP_VAL`), `AUTO_RES_W`/`AUTO_RES_H` und `FOUND` (nie gelesen). Verifikation: `git grep` auf die Namen → 0 Treffer; Smoke-Test (Token- und Auto-Crop-Encode) unauffällig.

## Historie (Auszug)

- 2026-11-12: `ffmpeg_converter.cmd` → `ffmpeg_audio_converter.cmd` umbenannt (der alte Dateiname existiert nicht mehr; Profile ac3/aac/ac32x/ac51x/eng/ger/copy + `mp3`, `silence`; `dual`/`ac3eng`/`aaceng` entfernt)
- 2026-11-12: `ffmpeg_video_converter.cmd` neu (srt_extract/srt_burn/srt_merge/strip/gif/lut/mask/cut/join); `funvc.cmd` im bin
- 2026-11-12: `No files found.` und `[INFO] Savings`-Ausgaben aus Wrapper und Convertern entfernt
- 2026-11-13: Filter `median` und `largemedian` in `ffmpeg_wrapper.cmd` ergänzt (`median=radius=1:radiusV=1:planes=7` bzw. `radius=2`); README-Tabelle nachgezogen
- 2026-11-13: `ffmpeg_avs.cmd` CTRL+C-Handling an `ffmpeg_wrapper` angeglichen (`RC=!ERRORLEVEL!`, Warntext „Encoding failed…", Rename-Check; Commits `87b316e`/`ae41055`)
- 2026-11-25: Doku-Drift in dieser Datei korrigiert (Warntexte, `_Check`-Scope, Start-Cleanup je Skript, `cube`/`clut`-Ausnahmen) und Abschnitt „Toter Code im `ffmpeg_wrapper.cmd`" ergänzt
- 2026-11-25: Toten Code aus `ffmpeg_wrapper.cmd` entfernt (`RESIZE_PARAM`, `RESIZE_REQUIRED`, `FILTER_HAS_*`); die 9 Auflösungs-Profile in `:SETCROP` von `scale=` auf `zscale=…:filter=spline36` umgestellt (echtes Spline36 via zimg, NVEncC-Parität)
- 2026-11-25: Horizontale Auto-Erkennung um Standardbreite `1772` ergänzt (`$StandardWidths` im Probe) und Crop-Profil `1772` (`crop=1772:1080:74:0`) inkl. Token/README aufgenommen
- 2026-11-27: Zweistufige Codec-/Stream-Prüfung im `ffmpeg_wrapper`: bei `CHECK_ENCODED=1` werden Audiospuren geprüft (`:SETAUDIO` mit `AUDIO_MODE`, neue Routine `:CHECK_AUDIO_STREAMS`, Entscheidungsmatrix in `:MAIN`); abweichende Spuren werden per FFmpeg-Audio-Reencode (Video `copy`, Quelle bleibt erhalten) neu encodiert, konforme Spuren/`copy`-Fälle verschieben wie bisher
- 2026-11-30: `ffmpeg_wrapper.cmd` Auto-Crop auf NVEncC-Parität umgebaut (duale 1080/720-Tabellen, relative Probe-Zeiten, SAR/Odd/Windowbox/Toleranz-Rejects, `PROBE_CROP_RECT`/`PROBE_REASON`); Crop-Tokens auf 59 erweitert (`43`, `169`, `752`, `920`, `1408`, `1620`, 720p-Basis `h*`); `NVEnc_Res`/`AUTO_RES` entfernt; Embedded-PS1 nur minimalinvasiv gepatcht; Testmatrix 84/84
- 2026-11-30: README (Crop-Tabellen, Auto-Crop-Beschreibung) und diese Datei (Auto-Crop-Abschnitt, Toter-Code-Liste) nachgezogen
- 2026-11-30: Restlichen toten Code entfernt (`AUTO_RES_W`/`AUTO_RES_H` 3 Zeilen, `FOUND` 2 Zeilen); Smoke-Test (Token `800`, Auto-letterbox) grün; `ffmpeg_wrapper.cmd` 1183 Zeilen
- 2026-11-30: Crop-Mapping auf `if /i` umgestellt (case-insensitiv wie NVEncC, z. B. `1080P` = `1080p`) und `1440f` auf Skalierung der vollen Fläche korrigiert (`zscale=w=1440:h=1080:filter=spline36`, vorher Links-Crop); verifiziert per Großschreibungs-Token und Pixel-Test (rechte Bildkante nach Skalierung vorhanden)
- 2026-11-30: Auto-Crop-Diagnose 1:1 zu NVEncC: fehlendes Cropdetect-Ergebnis schreibt `SET PROBE_REJECT=no cropdetect result at probe positions` (vorher nur `ExitCode=4`/generische Warnung); Test mit 1-Frame-Quelle → `WARNING: Auto-crop rejected (no cropdetect result at probe positions)`
- 2026-11-30: Probe-Variablen neutral umbenannt (`PROBE_CROP_RECT`/`PROBE_REJECT` statt der NVEncC-Namen `NVEnc_CropRect`/`NVEnc_Reject`); Smoke (Diagnose-Reject, Auto-Crop, Tokens `800`/`1440f`/`720P`) grün
- 2026-12-09: `cropdetect`-Schwelle von `limit=24` auf `limit=20` gesenkt (dunkle Szenen wurden als Balken erkannt); Test The Chosen (1920×800) → Passthrough, echte/verrauschte Balken weiter erkannt; SAR-Toleranz 0,5 % (0,995-1,005, z. B. 481:480) ergänzt (How to Rob A Bank 1920×1040 → Passthrough)
- 2026-11-30: `:RUN_PROBE`-PowerShell-Aufruf 1:1 zu NVEncC mit `-NoProfile -NonInteractive`
- 2026-11-30: **alle** Token-Mappings case-insensitiv (`if /i` für `encoder`/`audio`/`quality`/`crop`/`filter`/`mode`/`decoder`/`chkenc`, inkl. Qualitäts-Fallbacks); Großschreibungs-Smoke (`HEVC AC3 HQ NONE GAUSS DEINT SW TRUE`) grün
- 2026-11-30: Optionaler Parameter 9 `seek=<hh:mm:ss.ms>` analog `nvencc64_wrapper` (Parsing via `:GET_ARG10`, Validierung `:VALIDATE_SEEK`, `-ss` vor `-i` in Haupt-Encode und Audio-Reencode-Pfad, Usage/Beispiel); Tests: 30 s → 20 s (`seek=10`), 25 s (`SEEK=00:00:05`), ungültig/fehlend → ERROR

## Abbruch-/CTRL+C-Sicherheit (Stand 2026-11-13)

Bei CTRL+C während der Konvertierung bleiben keine unvollständigen Dateien unter dem finalen Namen liegen und die Quelle wird nicht mehr nach `_Check` verschoben:

- **Temp-Datei + Rename**: Jede Ausgabe wird zuerst als `<Name>.part.<ext>` geschrieben (in `_Converted`, bei `mask`/`join`/`cut` im Arbeitsordner) und **erst nach Erfolg** auf den finalen Namen umbenannt.
- **Fehlerpfad**: Bei ffmpeg-Fehler/Abbruch wird die Teil-Ausgabe **gelöscht**, eine WARNUNG ausgegeben und die **Quelle bleibt stehen**. Warntext je Skript: `ffmpeg_wrapper`/`ffmpeg_avs` → `WARNING: Encoding failed or cancelled. Source not moved.`; `ffmpeg_audio_converter`/`ffmpeg_video_converter` → `WARNING: Conversion failed or cancelled. Source not moved.` (bei `join`/`cut` → `Join failed or cancelled`/`Cut failed or cancelled`). Kein `_Check`-Move mehr.
- **Exitcode-Auswertung**: Nicht mehr `if errorlevel 1`, sondern `set "RC=!ERRORLEVEL!"` + `if not "!RC!"=="0"` — damit wird **jeder** Code ≠ 0 als Fehler/Abbruch erkannt, auch der CTRL+C-Status `0xC000013A` (als `-1073741510`). Vorher wurde ein Abbruch mit negativem Exitcode übersehen (Teil-Datei wurde dann als final umbenannt). Umgestellt: `ffmpeg_wrapper`, `ffmpeg_audio_converter`, `ffmpeg_video_converter` (Commit `9aea16d`) und `ffmpeg_avs` (Commit `ae41055`, 2026-11-13); `bin\cube.cmd` nutzt weiter `if errorlevel 1`, `bin\clut.cmd` prüft nur die Existenz der Teil-Datei — dort also keine CTRL+C-Erkennung.
- **`_Check`-Verwendung** (nur `ffmpeg_wrapper`; die drei Converter nutzen kein `_Check`): Vorprüf-Fehler — Codec nicht erkannt (Zeilen 346–348), Probe fehlgeschlagen/Reject (475–477) — sowie Nachbearbeitungs-/Remux-Fehler: EDIT_TAGS-PowerShell- oder mkvpropedit-Fehler (Ausgabe → `_Check`, 668, 675, 701) und defekter Re-Mux mit 0 Streams (Quelle → `_Check`, 745).
- **Aufräumen beim Start** (je Skript in `MAIN`): `ffmpeg_wrapper`/`ffmpeg_avs` → `_Converted\*.part.mkv`; `ffmpeg_audio_converter` → `_Converted\*.part.*`; `ffmpeg_video_converter` → `_Converted\*.part.*`, `*.part.mkv`, `*.part.gif`, `*_mask.part.png`, `*_clip.part.mkv` (läuft **nicht** bei `cut`/`join` — `MAIN` springt vorher zu `RUN_CUT`/`RUN_JOIN`); `bin\cube.cmd` → `*.part.cube`, `*_512.part.png`; `bin\clut.cmd` → `*_haldclut*.part.png`.
- **Grenze**: Die „Terminate batch job (Y/N)"-Beendigung von cmd lässt sich nicht abfangen — dann bleibt höchstens ein `.part`-Rest liegen, der beim nächsten Lauf entfernt wird.
- **Betroffen**: `ffmpeg_audio_converter` (normal/`mp3`/`silence`), `ffmpeg_video_converter` (burn/gif/lut/mask/extract/srt_merge/strip/cut/join), `ffmpeg_wrapper` (Encode + mkvmmerge-Re-Mux im Check-Encoded-Block), `ffmpeg_avs`; im NVEncC-Repo analog `nvencc64_wrapper`; dazu `bin\cube.cmd` und `bin\clut.cmd` (Part-Handling ja, aber ohne `RC=!ERRORLEVEL!`-Auswertung).

## Rollback: Version ohne Part-Handling

- **Part-Handling eingeführt**: Commit **`b511ade`** (Temp-Datei `.part.*` + Rename, Fehlerpfad ohne `_Check`-Move); danach **`9aea16d`** (Exitcode-Auswertung `RC=!ERRORLEVEL!` inkl. CTRL+C-Status `0xC000013A`; damals nur `ffmpeg_wrapper`/`ffmpeg_audio_converter`/`ffmpeg_video_converter` — `ffmpeg_avs` folgte mit `87b316e`/`ae41055` am 2026-11-13).
- **Letzter Stand OHNE Part-Handling: Commit `803938d`** (davor: `21364cf`/`362410c` = nur CLAUDE.md-Doku).
- **Rollback der Skripte**:
  ```
  git show 803938d:ffmpeg_audio_converter.cmd > ffmpeg\ffmpeg_audio_converter.cmd` usw. (analog für die anderen drei Dateien)
  ```
  danach committen/pushen (Repo `Video_Wrappers`).
- **Achtung**: `bin\cube.cmd` und `bin\clut.cmd` sind **nicht** versioniert (nur im `bin`) — für einen Rollback dort die Vor-Version manuell wiederherstellen (Part-Handling: `_512.part.png`/`.part.cube` bzw. `*_haldclutN.part.png`).

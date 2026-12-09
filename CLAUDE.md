# Projekt: Video_Wrappers (Monorepo)

Monorepo für zwei Encoding-Wrapper plus gemeinsame Hilfsskripte. Dieses Dokument ist die **einzige CLAUDE.md** und gilt für das gesamte Repo.

## Struktur

```
\
├─ README.md                     (Monorepo-Übersicht)
├─ CLAUDE.md                     (diese Datei)
├─ test.mkv                      (gemeinsame Testdatei, 1280x720)
├─ .___PUSH___.cmd               (lokal, nicht versioniert: Deploy + Commit/Push)
├─ nvencc\
│  └─ nvencc64_wrapper.cmd       (1282 Zeilen)
├─ ffmpeg\
│  ├─ ffmpeg_wrapper.cmd         (1280 Zeilen)
│  ├─ ffmpeg_audio_converter.cmd
│  ├─ ffmpeg_avs.cmd
│  └─ ffmpeg_video_converter.cmd
└─ shared\
   ├─ clean-all.cmd
   ├─ encode-all.cmd
   └─ move-all.cmd
```

- Zielplattform: **Windows 11**, cmd.exe, PowerShell 5.1+.
- `test.mkv` ist die einzige Testdatei; keine Kopien in den Modulordnern.
- `.backup\` ist lokal/ignoriert; die alte NVEncC-Basis liegt in `nvencc\.backup\`.

## Deployment (Pflichtschritt)

`.___PUSH___.cmd` im Repo-Root ausführen:

```
shared\*.cmd  -> %CMDPATH%\bin\
nvencc\*.cmd  -> %CMDPATH%\bin\
ffmpeg\*.cmd  -> %CMDPATH%\bin\
```

danach `git add .`, Commit „Updates", `git push`. **Jede Änderung an einer `.cmd` sofort syncen** — der Alltag ruft ausschließlich die `bin`-Kopien auf. Reiner Sync ohne Commit: die drei `xcopy`-Zeilen aus `.___PUSH___.cmd` ausführen.

## Konventionen

- Neue Wrapper/Converter in den jeweiligen Modulordner; gemeinsame Skripte nach `shared\`.
- Neue Tokens: immer in `TOK_*` **und** als Branch in der passenden `:SETxxx`-Routine; Usage-Liste und README mitpflegen.
- Auto-Crop-/Reject-Änderungen: Schwellen als geschlossene Partition definieren, Grenzwerte ±1 px testen, Reject-Grund bis zur Konsole propagieren.
- Doku bei Codeänderungen mitpflegen; Nutzer-Doku ist die zentrale `README.md`.
- `.___PUSH___.cmd`/`.___CLAUDE___.cmd` sind lokal (`.gitignore`).
- GitHub-Repo: `rainman74/Video_Wrappers`; `rainman74/FFmpeg_Wrapper` ist archiviert.

## NVEncC-Wrapper (`nvencc\nvencc64_wrapper.cmd`)

Wrapper um `nvencc64.exe` 9.41; HEVC/H.264/AV1, Auto-Crop, Filter/Mode, Audio-Reencode.

### Pfad-/Modell-Setup
```
set "VFX_MODEL_DIR=%CMDPATH%\bin\nvvfx_models"
set "ONNX_MODEL_DIR=%CMDPATH%\bin\onnx_models"
set "NV_FLAGS=--vpp-onnx-model-dir "%ONNX_MODEL_DIR%" --vpp-nvvfx-model-dir "%VFX_MODEL_DIR%""
```
Voraussetzung: `%CMDPATH%` zeigt auf das Verzeichnis mit `bin\nvvfx_models` und `bin\onnx_models` (i. d. R. `D:\Apps\Commands`). Wrapper ist **nicht** skript-relativ.

### Tokens (Stand 2026-12-09)
- `TOK_ENCODER` 6, `TOK_AUDIO` 9, `TOK_QUALITY` 6, `TOK_CROP` **59**, `TOK_FILTER` 35, `TOK_MODE` 30, `TOK_DECODER` 4, `TOK_CHKENC` 3, `TOK_SEEK` 1.
- Crop-Tokens (Auszug): `none`, `auto`; `696`–`1040` = reiner V-Crop; `920` = `--crop 0,80,0,80` (1920x920); `1440` = `--crop 240,0,240,0 --output-res 1440x1080`, `1440f` nur Resize; Seiten-Crops `1348`–`1800` inkl. `1772`; HD-Tokens `h464`–`h1196`; `c1`–`c6` reserviert.
- Filter/Mode: u. a. `smooth`, `nlmeans`, `gauss`, `bm3d`, `vsr*`, `deHalo*`, `vhsRestore`, `deint`, `ivtc`, `rtgmc*`, `framegen*`, `hdrToSDR*`.
- Usage ist for-Loop-basiert (~250 ms statt ~870 ms mit früherer goto-Schleife); `TOK_SEEK` wird separat behandelt, damit `=` nicht als Trenner wirkt.

### Auto-Crop (PS-Probe)
- 3 relative Zeitpunkte 15/45/75 % (Clips <1,5 s: 0.2/0.6/1.0 s), 5-s-Fenster, Median.
- `cropdetect=limit=20:round=2:reset=0` (seit 2026-12-09; vorher 24) — dunkle Szenen erzeugen keine Fehlbalken mehr.
- Tabellen: Full-HD (`Breite ≥1600` oder `Höhe ≥1000`) `$StandardResolutions1080`/`$StandardWidths1080`; HD `$StandardResolutions720`/`$StandardWidths720`.
- Snap-Fenster: Über-Crop ≤4 px, Unter-Crop ≤8 px; außerhalb → Reject (Exit 8) → `_Check`.
- Schwellen: Passthrough `TotalV ≤4` **und** `TotalH ≤10`; Pillarbox `TotalV ≤4`; Windowbox `TotalV >4` **und** `TotalH >10`; horizontale Asymmetrie nur `TotalH >10` und `TotalV ≤4`.
- **SAR-Toleranz:** `SAR != 1:1|0:1` wird abgelehnt, **außer** der SAR liegt in `0,995–1,005` (`$SarTolerance = 0.005`). Beispiel: 1920×1040 mit SAR 481:480 (DAR 1,85) → Passthrough `0:0:0:0`/`1920x1040`. Echte Anamorphie (z. B. 64:45, 51:50) bleibt Reject.
- Reject-Grund: `SET NVEnc_Reject=<Grund>` → `:RUN_PROBE` → `PROBE_REASON` → `WARNING: Auto-crop rejected (<Grund>)`; Datei nach `_Check`.
- Ungerade Crop-Offsets sind erlaubt (kein Mod2-Reject); 10-bit-Quellen sind bei Auto-Crop weiterhin eine bekannte Grenze (rohe Samples).

### Audio-Reencode (`CHECK_ENCODED=1`)
- `AUDIO_MODE=copy*` → Verschieben/Muxen wie bisher, Track-Filter ignoriert.
- Ziel-Codec `ac3`/`aac`/`aacs`/`eac3`: nur abweichende Spuren werden per FFmpeg neu kodiert (Video `copy`); konforme Spuren `copy`.
- Regeln: ac3 2ch 192k / >2ch 384k (`-ac:a:<idx> 6`); aac 2ch 128k / >2ch 256k; aacs immer aac 2ch 128k; eac3 2ch 320k / >2ch 640k.
- Ausgabe `_Converted\<Name>.part.mkv`, Rename erst nach Erfolg; Quelle bleibt bei Fehler stehen.

### HD/Full-HD-Fassung
- Full-HD inkl. nativ gecroppter Derivate (`1920x800`), HD (`1280x720`, `1280x536`, `960x720`, `1440x1080`).
- `--crop` + `--output-res` auf gecroppte Größe ⇒ keine Skalierung; SAR 1:1.
- `--avhw` + Links-Crop empirisch geprüft (9.41): funktioniert, kein `avsw`-Fallback nötig.
- VSR + Auto-Crop: Hinweis/Warnung, echter VSR nur mit explizitem Resize-Token.

### Tests NVEncC
- 43 PS-Unit-Fälle (Letterbox/Pillarbox, Snap-Kanten, Rejects, Anamorph, Windowbox, 1-s-Clip, `TotalV=4`-Rauschen, `TotalH=10`).
- E2E: `auto` → `1280x536`/`1920x800`/`960x720`; `h536`/`h988`/`h464`/`h960`; Reject-/VSR-/`PROBE_REASON`-Ausgabe; Audio-Reencode 8 Fälle.
- 2026-12-09: `limit=20` (The Chosen 1920×800 → Passthrough) und SAR-Toleranz (How to Rob A Bank 1920×1040 → Passthrough; 51:50/64:45 Reject).

### Rollback NVEncC
```
git show a145433:nvencc64_wrapper.cmd > nvencc\nvencc64_wrapper.cmd
```
Stand ohne Part-Handling: Commit `a145433`.

## FFmpeg-Wrapper (`ffmpeg\`)

### Dateien
- `ffmpeg_wrapper.cmd` — Haupt-Wrapper (Encoder/Audio/Qualität/Crop/Filter/Mode/Decoder, `_Converted`/`_Check`, EDIT_TAGS/REMUX).
- `ffmpeg_audio_converter.cmd`, `ffmpeg_avs.cmd`, `ffmpeg_video_converter.cmd` — Master-Converter (Audio, AviSynth, Video).

### Tokens/Aufruf
`ffmpeg_wrapper <encoder> [audio] [quality] [crop] [filter] [mode] [decoder] [chkenc] [seek=<hh:mm:ss.ms>]`
- Zähler: `TOK_ENCODER` 6, `TOK_AUDIO` 9, `TOK_QUALITY` 6, `TOK_CROP` 59, `TOK_FILTER` 33, `TOK_MODE` 24, `TOK_DECODER` 10.
- `TOK_AUDIO` wie NVEncC inkl. `aacs` (AAC 2ch 128k; im Audio-Reencode bleiben konforme AAC-≤2ch-Spuren `copy`). Audio-Targets verhalten sich wie NVEncC: passende Spuren `copy`, andere encodiert; `ac3` >2ch → 5.1.
- Neu 2026-12-09: `bm3d` (`bm3d=sigma=1`), `ivtc` (`fieldmatch,decimate`), `hw` (Alias `-hwaccel auto`); `reverb` nutzt jetzt `AF_PARAM` (`-af afftdn`) statt eines ungültigen Video-Filters.
- Crop-Tokens wie NVEncC (59), aber eigene Umsetzung: `crop=…` bzw. `zscale=…:filter=spline36` für Resize-Profile (`720*`, `1080*`, `2160*`, `43`, `169`).
- `1440f` skaliert die volle Fläche (`zscale=w=1440:h=1080`), `1440` croppt zentriert.
- Case-insensitiv (`if /i`) für alle Token-Parameter.

### Auto-Crop (Parität zu NVEncC)
- PS-Probe mit dualen 1080/720-Tabellen, relativen Probe-Zeiten, `cropdetect=limit=20`.
- Contract: `SET PROBE_CROP_RECT=W:H:X:Y` bzw. `SET PROBE_REJECT=Grund`; `:RUN_PROBE` liefert `AUTO_RECT`/`PROBE_REASON`.
- Schwellen/Rejects wie NVEncC, inkl. **SAR-Toleranz 0,995–1,005**.
- Tests: 84/84 (Tokens, 30 Auto-Crop-Szenarien, Rejects, Regression, Case); 2026-12-09 zusätzlich `limit=20` (The Chosen/Balken) und SAR-Toleranz (How to Rob A Bank).
- `aacs` (2026-12-09): normaler Encode → alle Spuren AAC 2ch 128k; Audio-Reencode → 2ch `copy`, 6ch → AAC 2ch 128k. Dabei Fix: `:APPLY_DYNAMIC_AUDIO` bekam bisher `%2` aus `call :MAIN` (leer) statt `!AUDIO_MODE!` → ac3/aac/eac3 liefen im Normalpfad immer als ac3.

### Rollback FFmpeg
```
git show 803938d:ffmpeg_audio_converter.cmd > ffmpeg\ffmpeg_audio_converter.cmd
# analog für ffmpeg_video_converter.cmd, ffmpeg_wrapper.cmd, ffmpeg_avs.cmd
```
Stand ohne Part-Handling: Commit `803938d`.

## Gemeinsame Hilfsskripte (`shared\`)

- `encode-all.cmd` — Batch-Lauf: `nvencc64_wrapper hevc ac3 auto auto` im aktuellen Ordner, dann `HQ`/`LQ`/`HEVC` und `_Various`.
- `move-all.cmd` — verschiebt fertige Dateien in Film-/Serienordner; die Pfad-Platzhalter `@MOVE_FILME@`/`@MOVE_SERIEN@` werden beim Deployment durch die Werte aus `.___PUSH___.cmd` ersetzt; Serien-Heuristik `S[0-9][0-9]`/`S[0-9]E[0-9]`; keine `.checked`-Marker mehr.
- `clean-all.cmd` — sortiert lose Dateien/Sidecars in Filmordner; Policy „lose Datei gewinnt"; Vorsicht bei `<Titel> (1).mkv`.

Alle drei werden wie die Wrapper nach `%CMDPATH%\bin\` deployt.

## Übergreifend: Abbruch-/CTRL+C-Sicherheit

- Ausgabe zuerst als `_Converted\<Name>.part.mkv`, Rename erst nach Erfolg.
- Fehler/Abbruch: Teil-Ausgabe löschen, `WARNING: Encoding failed or cancelled. Source not moved.`, **kein** `_Check`-Move.
- Exitcode: `set "RC=!ERRORLEVEL!"` + `if not "!RC!"=="0"` (erkennt auch `0xC000013A`).
- `_Check` nur für echte Vorprüf-Fehler (Codec nicht erkannt, Probe fehlgeschlagen/Reject).
- Beim Start alte `_Converted\*.part.mkv`-Reste löschen.

## Umgesetzte Angleichungen (2026-12-09)

- NVEncC: `av10` (`--output-depth 10`), `deblock` (`--vpp-deblock`), `gauss5` (`--vpp-gauss 5`), `yadif`/`yadifbob` (`--vpp-yadif`), `brighter` (`--vpp-curves preset=lighter`), `reverb` (`--audio-filter afftdn`).
- FFmpeg: `hw` (Alias auf `-hwaccel auto`), `ivtc` (`fieldmatch,decimate`), `bm3d` (`bm3d=sigma=1`).
- Tests: `deblock`, `gauss5`, `reverb` (NVEncC und FFmpeg), `yadif`, `yadifbob` (50fps), `brighter`, `hw`, `ivtc` (20fps), `bm3d` → Ausgaben erzeugt. `av10` wird akzeptiert, scheitert auf RTX 3080 erwartungsgemäß an fehlendem AV1-Encoder.

## Bewusst nicht umgesetzt

- `text` (kein 1:1-NVEncC-Äquivalent), `smooth31/63`, `superres*/ushrp*` (nur Näherungen), `vhsRestore` (FFmpeg dnn/ONNX).
- `vsr*`, `rtgmc*`, `framegen*`, `deHalo*`, `median/largemedian`, CUVID-Codec-Decoder, AV1-High (FFmpeg nur Main).

## Toter Code / bekannte Reste

- NVEncC: `FOUND` (nie gelesen), tote `:EDIT_TAGS_CLEANUP`-Marke, `set /a E=E`, tote Bedingungen (`CROP!="--crop 0,0,0,0"`, `SEEK_ARG=="seek"`, `defined FF_STREAMS`), `CROP_L`/`CROP_R`; `%DBG%`/`:DEBUG` bewusst behalten (47 Stellen).
- `PS_STATUS_FILE` ist ein immer noch ungenutzter Diagnosekanal (Reject-Grund läuft heute über `PROBE_REASON`).
- FFmpeg: aktuell kein toter Code bekannt (2026-11-30 entfernt: `RESIZE_PARAM`/`RESIZE_REQUIRED`/`FILTER_HAS_*`, `AUTO_RES_*`, `FOUND`).

## Tests gesamt

- `test.mkv` (1280×720) als gemeinsame Testdatei.
- Beide Wrapper: Usage, Token `920`, `auto`-Crop (synthetische Balken), Reject-Fälle, Audio-Reencode.
- Vor jedem Push: `nvencc64_wrapper.cmd`, `ffmpeg_wrapper.cmd`, `clean-all.cmd` und `encode-all.cmd` hash-identisch prüfen; `move-all.cmd` wird beim Deployment mit den echten Pfaden erzeugt (bewusst nicht hash-identisch).

## GitHub

- Monorepo: `rainman74/Video_Wrappers`; Tags `1.0`–`3.1`.
- Altes Repo `rainman74/FFmpeg_Wrapper` ist archiviert.

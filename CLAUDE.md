# Project: Video_Wrappers (monorepo)

Monorepo for two encoding wrappers plus shared helper scripts. This is the **only CLAUDE.md** and applies to the entire repo.

## Structure

```
\
├─ README.md                     (monorepo overview)
├─ CLAUDE.md                     (this file)
├─ test.mkv                      (shared test file, 1280x720)
├─ .___PUSH___.cmd               (local, not versioned: deploy + commit/push)
├─ nvencc\
│  └─ nvencc64_wrapper.cmd       (1628 lines)
├─ ffmpeg\
│  ├─ ffmpeg_wrapper.cmd         (1654 lines)
│  ├─ ffmpeg_audio_converter.cmd
│  ├─ ffmpeg_avs.cmd
│  ├─ ffmpeg_video_converter.cmd
│  └─ ffmpeg_container_converter.cmd
└─ shared\
   ├─ clean-all.cmd
   ├─ encode-all.cmd
   └─ move-all.cmd
```

- Target platform: **Windows 11**, cmd.exe, PowerShell 5.1+.
- `test.mkv` is the only test file; no copies in the module folders.
- `.backup\` is local/ignored; the old NVEncC baseline is in `nvencc\.backup\`.

## Deployment (required step)

Run `.___PUSH___.cmd` in the repo root:

```
shared\*.cmd  -> %CMDPATH%\bin\
nvencc\*.cmd  -> %CMDPATH%\bin\
ffmpeg\*.cmd  -> %CMDPATH%\bin\
```

then `git add .`, commit "Updates", `git push`. **Sync every `.cmd` change immediately** — daily use calls only the `bin` copies. Pure sync without a commit: run the three `xcopy` lines from `.___PUSH___.cmd`.

## Conventions

- New wrappers/converters go into their module folder; shared scripts go into `shared\`.
- New tokens: always in `TOK_*` **and** as a branch in the matching `:SETxxx` routine; update the usage list and README.
- Auto-crop/reject changes: define thresholds as a closed partition, test limits at ±1 px, propagate the reject reason to the console.
- Update docs with code changes; user documentation is the central `README.md`.
- Konsolenfarben: `WARNING:` immer gelb (`%ESC%[93m`), `ERROR:` immer rot (`%ESC%[91m`); auch PowerShell-Meldungen müssen die passenden ANSI-Codes ausgeben.
- `.___PUSH___.cmd`/`.___CLAUDE___.cmd` are local (`.gitignore`).
- The PS probe (`#PS_RUN_PROBE_BEGIN#`…`#PS_RUN_PROBE_END#`) is **hash-identical** in both wrappers; it writes `NVEnc_*` and `PROBE_*` in parallel.
- Parameter validation collects all invalid arguments and aborts only afterwards (both wrappers).
- GitHub repo: `rainman74/Video_Wrappers`; `rainman74/FFmpeg_Wrapper` is archived.

## NVEncC wrapper (`nvencc\nvencc64_wrapper.cmd`)

Wrapper around `nvencc64.exe` 9.44 (r4350); HEVC/H.264/AV1, auto-crop, filter/mode, audio re-encode.

### Path/model setup
```
set "VFX_MODEL_DIR=%CMDPATH%\bin\nvvfx_models"
set "ONNX_MODEL_DIR=%CMDPATH%\bin\onnx_models"
set "NV_FLAGS=--vpp-onnx-model-dir "%ONNX_MODEL_DIR%" --vpp-nvvfx-model-dir "%VFX_MODEL_DIR%""
```
Requirement: `%CMDPATH%` points to the directory containing `bin\nvvfx_models` and `bin\onnx_models` (usually `D:\Apps\Commands`). The wrapper is **not** script-relative.

### Tokens (as of 2026-12-09)
- `TOK_ENCODER` 6, `TOK_AUDIO` 9, `TOK_QUALITY` 6, `TOK_CROP` **59**, `TOK_FILTER` 35, `TOK_MODE` 30, `TOK_DECODER` 4, `TOK_CHKENC` 3, `TOK_SEEK` 1.
- Crop tokens (excerpt): `none`, `auto`; `696`–`1040` = pure V-crop; `920` = `--crop 0,80,0,80` (1920x920); `1440` = `--crop 240,0,240,0 --output-res 1440x1080`, `1440f` resize only; side crops `1348`–`1800` incl. `1772`; HD tokens `h464`–`h1196`; `c1`–`c6` reserved.
- Filter/mode: includes `smooth`, `nlmeans`, `gauss`, `bm3d`, `vsr*`, `deHalo*`, `vhsRestore`, `deint`, `ivtc`, `rtgmc*`, `framegen*`, `hdrToSDR*`.
- Usage is for-loop-based (~250 ms instead of ~870 ms with the earlier goto loop); `TOK_SEEK` is handled separately so `=` is not treated as a separator.

### Auto-crop (PS probe)
- 3 relative positions 15/45/75 % (clips <1.5 s: 0.2/0.6/1.0 s), 5-s window, median.
- `cropdetect=limit=20:round=2:reset=0` (since 2026-12-09; previously 24) — dark scenes no longer produce false bars.
- Tables: Full HD (`width ≥1600` or `height ≥1000`) `$StandardResolutions1080`/`$StandardWidths1080`; HD `$StandardResolutions720`/`$StandardWidths720`.
- Snap window: over-crop ≤4 px, under-crop ≤8 px; outside → reject (exit 8) → `_Check`.
- Thresholds: passthrough `TotalV ≤4` **and** `TotalH ≤10`; pillarbox `TotalV ≤4`; windowbox `TotalV >4` **and** `TotalH >10`; horizontal asymmetry only `TotalH >10` and `TotalV ≤4`.
- **SAR tolerance:** `SAR != 1:1|0:1` is rejected **unless** the SAR is within `0.995–1.005` (`$SarTolerance = 0.005`). Example: 1920×1040 with SAR 481:480 (DAR 1.85) → passthrough `0:0:0:0`/`1920x1040`. True anamorphic sources (e.g. 64:45, 51:50) remain rejected.
- Reject reason: `SET NVEnc_Reject=<reason>` → `:RUN_PROBE` → `PROBE_REASON` → `WARNING: Auto-crop rejected (<reason>)`; file moved to `_Check`.
- Odd crop offsets are allowed (no mod2 reject); 10-bit sources remain a known limitation for auto-crop (raw samples).

### Audio re-encode (`CHECK_ENCODED=1`)
- `AUDIO_MODE=copy*` → move/mux as before, track filter ignored.
- Target codec `ac3`/`aac`/`aacs`/`eac3`: only non-conforming tracks are re-encoded via FFmpeg (video `copy`); conforming tracks `copy`.
- Rules: ac3 2ch 192k / >2ch 384k (`-ac:a:<idx> 6`); aac 2ch 128k / >2ch 256k; aacs always aac 2ch 128k; eac3 2ch 320k / >2ch 640k.
- Output `_Converted\<name>.part.mkv`, rename only after success; source remains on error.

### HD/Full HD version
- Full HD incl. natively cropped derivatives (`1920x800`), HD (`1280x720`, `1280x536`, `960x720`, `1440x1080`).
- `--crop` + `--output-res` to the cropped size ⇒ no scaling; SAR 1:1.
- `--avhw` + left crop empirically tested (9.41): works, no `avsw` fallback needed.
- VSR + auto-crop: hint/warning, real VSR only with an explicit resize token.

### NVEncC tests
- 43 PS unit cases (letterbox/pillarbox, snap edges, rejects, anamorphic, windowbox, 1-s clip, `TotalV=4` noise, `TotalH=10`).
- E2E: `auto` → `1280x536`/`1920x800`/`960x720`; `h536`/`h988`/`h464`/`h960`; reject/VSR/`PROBE_REASON` output; audio re-encode 8 cases.
- 2026-12-09: `limit=20` (The Chosen 1920×800 → passthrough) and SAR tolerance (How to Rob A Bank 1920×1040 → passthrough; 51:50/64:45 reject).

### NVEncC rollback
```
git show a145433:nvencc64_wrapper.cmd > nvencc\nvencc64_wrapper.cmd
```
State without part handling: commit `a145433`.

## FFmpeg wrapper (`ffmpeg\`)

### Files
- `ffmpeg_wrapper.cmd` — main wrapper (encoder/audio/quality/crop/filter/mode/decoder, `_Converted`/`_Check`, EDIT_TAGS/REMUX).
- `ffmpeg_audio_converter.cmd`, `ffmpeg_avs.cmd`, `ffmpeg_video_converter.cmd`, `ffmpeg_container_converter.cmd` — master converters (audio, AviSynth, video, container).

### Tokens/usage
`ffmpeg_wrapper <encoder> [audio] [quality] [crop] [filter] [mode] [decoder] [chkenc] [seek=<hh:mm:ss.ms>]`
- Counts: `TOK_ENCODER` 6, `TOK_AUDIO` 9, `TOK_QUALITY` 6, `TOK_CROP` 59, `TOK_FILTER` 33, `TOK_MODE` 24, `TOK_DECODER` 10.
- `TOK_AUDIO` like NVEncC incl. `aacs` (AAC 2ch 128k; during audio re-encode conforming AAC ≤2ch tracks stay `copy`). Audio targets behave like NVEncC: matching tracks `copy`, others encoded; `ac3` >2ch → 5.1.
- New 2026-12-09: `bm3d` (`bm3d=sigma=1`), `ivtc` (`fieldmatch,decimate`), `hw` (alias `-hwaccel auto`); `reverb` now uses `AF_PARAM` (`-af afftdn`) instead of an invalid video filter.
- Crop tokens like NVEncC (59), but with its own implementation: `crop=…` or `zscale=…:filter=spline36` for resize profiles (`720*`, `1080*`, `2160*`, `43`, `169`).
- `1440f` scales the full frame (`zscale=w=1440:h=1080`), `1440` crops centered.
- Case-insensitive (`if /i`) for all token parameters.

### Converters (Stand 2026-12-17)
- `ffmpeg_audio_converter.cmd` – `mp3`: Ist der erste Audio-Track bereits `mp3`, wird er per `-c:a copy` als `.mp3` extrahiert (auch Mono/andere Bitrate); sonst Encode MP3 320k stereo. Reine `.mp3`-Dateien werden weiterhin verschoben.
- `ffmpeg_video_converter.cmd` – neues Profil `animgif` (ersetzt das bin-only `makeanimgif.cmd`): Einzelbild-GIFs `<Name>_anim_%03d.gif` im aktuellen Ordner, 20 fps, `scale=-1:-1:sws_dither=a_dither`, explizit `-c:v gif -f image2` (ffmpeg 9.1 expandiert das Muster sonst nicht); Zwischennamen `*.part.gif`, Rename erst nach Erfolg, Skip bei vorhandenem `<Name>_anim_001.gif`. Kein animiertes Einzel-GIF (das bleibt `gif`).
- `ffmpeg_video_converter.cmd` – `strip` Clean-Fast-Path: `:STRIP_CLEAN` prüft per `mkvmerge -J`/PowerShell, ob die Quelle bereits sauber ist (keine Global-/Track-Tags, keine Kapitel, Writing-/Muxing-App leer, Container-Titel leer, alle Track-Sprachen `und`, keine Track-Namen/`tag_duration`/`tag_encoder`). Dann nur `MOVE: <Name> already clean.` nach `_Converted`; sonst unverändert FFmpeg-Remux + `mkvpropedit` (Sprachtags/Track-Titel werden weiter entfernt).
- `ffmpeg_container_converter.cmd` – Container-Master mit `<profile>` `mkv`/`mp4`/`webm`; Ausgabe `_Converted\<Name>.<ext>` mit `.part`-Zwischenname, Quelle bleibt immer erhalten, Skip bei vorhandener Ausgabe, Fehler/Abbruch löscht `.part` und lässt die Quelle stehen.
  - `mkv`: `mkvmerge` aus `*.avi *.mov *.mp4 *.webm`, alle Streams copy; mkvmerge-RC 0/1 = Erfolg (Warnungen), sonst Fehler.
  - `mp4`: FFmpeg `-map 0:v:0? -map 0:a:0? -c copy` aus `*.mkv` (wie altes `mp4.cmd`: nur erste Video-/Audiospur); sind Quellstreams nicht enthalten, WARNUNG mit Anzahl.
  - `webm`: voller VP9/Opus-Encode aus `*.mkv *.mp4` wie altes `webm.cmd` (`libvpx-vp9 -crf 32 -b:v 0 -deadline realtime -cpu-used 8 -row-mt 1 -tile-columns 4 -tile-rows 2 -threads 16 -c:a libopus -b:a 160k -vbr on`), Default-Mapping; WARNUNG bei nicht übernommenen Streams.
- Bin-only aufgeräumt: `mkvclean.cmd`, `mkvtagsremove.cmd`, `mkvtagsremoveall.cmd`, `mkvdeletetitle.cmd`, `mp4join.cmd`, `makeanimgif.cmd`, `webmvp9.cmd`, `demuxm4a.cmd`, `mkvsubsremove.cmd`, `mkvsubsremoveall.cmd`, `mkvsetaspect.cmd`, `mkvsetaspect-delete.cmd`, `set16to9.cmd`, `nv_subtitles-force.cmd`, `mkvtagsrename.cmd`, `mkvsyncaudio.cmd` aus `%CMDPATH%\bin` gelöscht. Behalten: `mp3join.cmd`, `mp3joinrecursive.cmd`.
- Bin-Wrapper `mkv.cmd`, `mp4.cmd`, `webm.cmd` rufen `ffmpeg_container_converter` mit festem Profil und `%*` auf.
- Bewusst offen/gelassen (Entscheidung 2026-12-17): `srt_merge`-Duplikaterkennung, `eng`/`ger`-Fast-Path, Erhalt weiterer Videospuren/Attachments, `force`-Kanalzahl, `select`-Sprachaliasse, `chkenc`-Striktprüfung (für später geparkt).
- Tests 2026-12-17: `mp3` AAC→320k stereo neu encodiert, MP3 mono 96k bitidentisch kopiert; `strip` mit Test.mkv normal bereinigt, saubere Ausgabe per Fast-Path unverändert verschoben, Sprach-/Titel-/Track-Titel-Varianten normal bereinigt; `animgif` echte GIF89a-Einzelbilder (160x120, 8 Frames bei 0,4 s/20 fps), Skip beim 2. Lauf, Fehlerpfad ohne Reste; Container `mkv`/`mp4`/`webm` inkl. Bin-Wrapper, Skip, mp4/webm-Warnung bei weggelassenen Streams, Fehlerpfade ohne Reste.

### Audio-Precheck (2026-12-17)
- Kein externer Helper mehr: Der PS-Block `#PS_AUDIO_PRECHECK_BEGIN#`…`#PS_AUDIO_PRECHECK_END#` ist in beiden Wrappern **am Dateiende nach `#PS_EDIT_TAGS_END#`** integriert (Hash-identisch). `:AUDIO_PRECHECK` bzw. `:AUDIO_VERIFY` extrahieren ihn per `findstr /n` aus `%~f0` nach `%TEMP%\audio_pre_*.ps1`/`audio_ver_*.ps1`, rufen ihn mit `-Action pre|verify` auf und löschen die Temp-PS1 danach. Keine neuen Tokens.
- **Detektion:** nur wenn die erste Audiospur (Reihenfolge der Audiospuren) `ger`/`deu` ist. Referenz ist der erste Video-Packet-PTS; geprüft wird der erste Audio-Packet-PTS (`ffprobe -select_streams a:0 -read_intervals 0%+#1 ... packet=pts_time`; NICHT `stream.start_time` verwenden, das ist irreführend 0). `delayMs = round((a0 - v0)*1000)`. Schwelle fest `1000 ms`; ≤1000 → OK. Erste Audiospur nicht `ger`/`deu` → keine Detektion, normal encoden.
- **Aktion bei Verspätung >1000 ms und erster Spur `ger`/`deu`:**
  - genau eine GER/DEU-Audiospur und Audio-Modus nicht `copy*` → `FIXED`: temporäre Datei `_Converted\<Name>.audionorm.mkv`; nur Audiospur `a:0` wird mit `-filter:a:0 "aresample=async=1:first_pts=0"` und Zielcodec/-bitrate neu encodiert (ac3 192/384k, aac 128/256k, aacs aac 128k 2ch, eac3 320/640k), alle anderen Streams `-c copy`, Stille wird vorangestellt (PTS0, Sync erhalten). Encode nutzt temporäre Datei via `AUDIO_ENC_SRC`; Quelle bleibt unverändert; Temp wird nach Erfolg/am Dateiende gelöscht, Startup-Cleanup `_Converted\*.audionorm.mkv`.
  - mehrere GER/DEU-Spuren → `MOVE_CHECK`: WARNUNG + Original nach `_Check\` (Datei nicht encoden, manuelle Prüfung).
  - Audio-Modus `copy`/`copy1`/`copy2`/`copy12`/`copy23` → `WARN_COPY`: nur WARNUNG, keine Normalisierung.
  - Fehler bei Detektion/Normalisierung → WARNUNG, Datei überspringen, Quelle bleibt.
  - Erste Audiospur nicht `ger`/`deu` (auch wenn später deutsche Spuren folgen) → KEINE Detektion, KEIN Abbruch, normal encoden.
- **Output-Verifikation:** Nach Encode (full und audio-only, beide Wrapper) ruft `:AUDIO_VERIFY` den integrierten PS-Block mit `-Action verify ...` auf: erwartete Audiospuren je Token (copy1/2/12/23 subset, sonst alle), vergleicht Anzahl und Sprachreihenfolge (ger/deu kanonisiert); ohne `seek` zusätzlich Container-Dauer mit Toleranz max(5 s, 0.2 %). Bei Abweichung WARNUNG + ungültige Ausgabe löschen, Quelle bleibt. `*.avs` ist von Precheck und Verifikation ausgenommen.
- **CTRL+C:** Beim `Terminate batch job (Y/N)?` von cmd gilt: `N` → der Wrapper erkennt Encoder-Exitcode `-1073741510`/`3221225786` (`0xC000013A`), löscht `_Converted\<Name>.part.mkv` und `_Converted\<Name>.audionorm.mkv` der aktuellen Datei und startet die aktuelle Datei per `call "%~f0" !WRAPPER_ARGS!` von vorn neu (danach normal weiter). `Y` → cmd beendet die Batch sofort, Reste werden erst beim nächsten Wrapper-Start gelöscht (akzeptiert). Auch alle anderen Encode-Fehlerpfade löschen die audionorm-Datei jetzt sofort; `WRAPPER_ARGS` wird am INIT aus `%*` gespeichert.
- **Referenz:** Tag `pre-audio-precheck-2026-12-17` (Commit `3f6ff91`) vor dieser Änderung, nach origin gepusht – nur als Vergleichs-/Suchhilfe, **nicht** zum pauschalen Zurückgehen (siehe Rückbau-Merkzettel unten).
- Tests 2026-12-17: 40-s-Slice mit 16,2 s verzögerter erster `ger`-AC3-Spur → beide Wrapper normalisieren, encoden (NVEncC HEVC+AC3, FFmpeg HEVC+AC3), Output hat beide Audiospuren, `ger` beginnt bei ~0,03 s, Dauer korrekt, kein Temp-Rest; die `WARNING: First audio track ... normalizing with leading silence.` wird vom integrierten PS-Block **vor** der Temp-Erstellung ausgegeben (genau einmal, nicht mehr vom Wrapper); `pre` auf sauberer Spur (27 ms) → OK ohne Änderung; erste `eng`-Spur → OK; `copy` → WARN_COPY, NVEncC verliert Spur und Output wird durch Verifikation gelöscht; mehrere `ger` → MOVE_CHECK, Datei nach `_Check\`, kein Encode; Verify fehlende Spur → FAIL `audio track count source=2 output=1`, normal → OK; CTRL+C-Retries per Fake-Encoder (Exitcode `0xC000013A`): beide Wrapper rufen den Encoder erneut mit derselben aktuellen Datei auf, Part + audionorm werden vorher gelöscht; bei endgültigem Fehler bleibt kein audionorm-Rest; Integration mit eingebettetem PS-Block erneut erfolgreich mit beiden Wrappern getestet (kein externer Helper).

### Rückbau-Merkzettel: Workaround für rigaya/NVEnc#828

Sobald https://github.com/rigaya/NVEnc/issues/828 upstream behoben ist (NVEncC verliert keine verzögert beginnende erste Audiospur mehr), den Workaround wieder ausbauen. Vorher mit einer Testdatei (erste `ger`-Spur startet z. B. 16,2 s nach dem Video) in beiden Wrappern prüfen, dass NVEncC die Spur nun korrekt mit ausgibt.

**Wichtig:** Der Tag `pre-audio-precheck-2026-12-17` (`3f6ff91`) und die Workaround-Commits `c7842d2` (Audio-Precheck + Verifikation), `f7760a9` (Warnung vor Temp-Erstellung + CTRL+C-N-Auto-Restart + audionorm-Cleanup), `d54e8b4` (PS-Block in die Wrapper integriert, externer `audio_precheck.cmd` gelöscht) und `374c48a` (Farben) dienen **nur als Vergleichs-/Suchhilfe**. Nicht per `git checkout`/`git revert` auf den Tag oder pauschal auf diese Commits zurückgehen: Die CTRL+C-Logik (Y/N) und andere Verfeinerungen sollen erhalten bleiben. Nur gezielt die #828-Workaround-Teile entfernen und danach `.___PUSH___.cmd` ausführen. Fertiger Workaround-Stand: Tag `audio-precheck-2026-12-17`.

**Entfernen:**
- Den integrierten PS-Block `#PS_AUDIO_PRECHECK_BEGIN#`…`#PS_AUDIO_PRECHECK_END#` in beiden Wrappern (jeweils komplett am Dateiende nach `#PS_EDIT_TAGS_END#`). Ein externer `shared\audio_precheck.cmd` existiert nach der Integration nicht mehr; falls in `bin` noch eine alte Kopie liegt, löschen.
- In beiden Wrappern:
  - INIT: `set "AUDIO_TOKEN=%~2"`.
  - Startup-Cleanup: `if exist "_Converted\*.audionorm.mkv" del /Q ...`.
  - Pro-Datei-Init: `AUDIO_FIX_FILE`, `AUDIO_ENC_SRC`.
  - Aufruf `if not defined SKIP_FILE call :AUDIO_PRECHECK ...`.
  - Die Gates `if not defined SKIP_FILE` vor dem `AUDIO_ONLY_FFMPEG`-Block wieder entfernen (Original: `if "!AUDIO_ONLY_FFMPEG!"=="1" (`).
  - Encode-Eingabe zurückstellen: in `nvencc64_wrapper.cmd` `!AUDIO_ENC_SRC!` → `!INFILE!`; in `ffmpeg_wrapper.cmd` `!AUDIO_ENC_SRC!` → `%%I` (jeweils Full-Encode und Audio-Only-Pfad).
  - Beide Aufrufe `call :AUDIO_VERIFY ...` pro Wrapper.
  - Die Subroutinen `:AUDIO_PRECHECK` und `:AUDIO_VERIFY` (jeweils gesamter Block vor `:VALIDATE-PARAMS`).
  - In den Encode-Fehlerzweigen (Full-Encode und Audio-Only) sowie im `No output file`-Zweig jeweils nur die Zeile `if defined AUDIO_FIX_FILE if exist ... del ...` (audionorm-Löschung) entfernen.
- Dokumentation: README-Abschnitt `## Audio delay precheck (both wrappers)`, Feature-Bullet `Audio delay precheck`; in dieser CLAUDE.md der Abschnitt `### Audio-Precheck (2026-12-17)` (inkl. dieses Merkzettels), Zeilenzahlen anpassen. CTRL+C-Beschreibungen nur von audionorm-Bezügen befreien (Part-Löschung, Neustart und Y-Verhalten bleiben).

**Nicht entfernen – bleibt als allgemeine Verbesserung erhalten:**
- `set "WRAPPER_ARGS=%*"` und die gesamte CTRL+C-N-Logik in den Encode-Fehlerzweigen: `CANCEL_RETRY`-Prüfung auf `-1073741510`/`3221225786`, Restart-Warnung, `call "%~f0" !WRAPPER_ARGS!`, danach `exit /b`; ebenso die normale Fehlerwarnung und der Startup-Cleanup für `*.part.mkv`. Die `AUDIO_FIX_FILE`-Del-Zeile in diesen Zweigen entfällt nur, weil es keine audionorm-Datei mehr gibt.
- `y`-Verhalten (cmd beendet sofort, Startup-Cleanup) bleibt; Startup-Cleanup für `*.part.mkv` bleibt.
- `AUDIO_ENC_SRC`/`AUDIO_FIX_FILE`/`AUDIO_TOKEN` kommen nach dem Ausbau nirgends mehr vor; `encode-all.cmd`, `move-all.cmd`, `clean-all.cmd` und der Container-Master waren nicht betroffen.

### Auto-crop (parity with NVEncC)
- PS probe with dual 1080/720 tables, relative probe times, `cropdetect=limit=20`.
- Contract: `SET PROBE_CROP_RECT=W:H:X:Y` or `SET PROBE_REJECT=reason`; `:RUN_PROBE` returns `AUTO_RECT`/`PROBE_REASON`.
- Thresholds/rejects like NVEncC, incl. **SAR tolerance 0.995–1.005**.
- Tests: 84/84 (tokens, 30 auto-crop scenarios, rejects, regression, case); 2026-12-09 additionally `limit=20` (The Chosen/bars) and SAR tolerance (How to Rob A Bank).
- `aacs` (2026-12-09): normal encode → all tracks AAC 2ch 128k; audio re-encode → 2ch `copy`, 6ch → AAC 2ch 128k. Fix: `:APPLY_DYNAMIC_AUDIO` previously received `%2` from `call :MAIN` (empty) instead of `!AUDIO_MODE!`, so ac3/aac/eac3 always ran as ac3 in the normal path.

### FFmpeg rollback
```
git show 803938d:ffmpeg_audio_converter.cmd > ffmpeg\ffmpeg_audio_converter.cmd
# likewise for ffmpeg_video_converter.cmd, ffmpeg_wrapper.cmd, ffmpeg_avs.cmd
```
State without part handling: commit `803938d`.

## Shared helper scripts (`shared\`)

- `encode-all.cmd` — batch run: `nvencc64_wrapper hevc ac3 auto auto` in the current folder, then `HQ`/`LQ`/`HEVC` and `_Various`.
- `move-all.cmd` — moves finished files to movie/series folders; path placeholders `@MOVE_FILME@`/`@MOVE_SERIEN@` are replaced at deployment with values from `.___PUSH___.cmd`; series heuristic `S[0-9][0-9]`/`S[0-9]E[0-9]`; no `.checked` markers anymore.
- `clean-all.cmd` — sorts loose files/sidecars into movie folders; policy "loose file wins"; caution with `<title> (1).mkv`.

All three are deployed to `%CMDPATH%\bin\` like the wrappers.

## Cross-cutting: cancel/CTRL+C safety

- Output first as `_Converted\<name>.part.mkv`, rename only after success.
- Error/cancel: delete partial output, `WARNING: Encoding failed or cancelled. Source not moved.`, **no** `_Check` move.
- Exit code: `set "RC=!ERRORLEVEL!"` + `if not "!RC!"=="0"` (also catches `0xC000013A`). Bei CTRL+C und Antwort `N`: aktuelles Part + audionorm löschen, aktuelle Datei per `call "%~f0" !WRAPPER_ARGS!` neu starten; bei `Y` beendet cmd sofort, Startup-Cleanup räumt später auf.
- `_Check` only for real pre-check failures (codec not detected, probe failed/reject).
- On startup, delete old `_Converted\*.part.mkv` and `_Converted\*.audionorm.mkv` leftovers.

## Dead code / known remnants

- NVEncC: `FOUND` (never read), dead `:EDIT_TAGS_CLEANUP` label, `set /a E=E`, dead conditions (`CROP!="--crop 0,0,0,0"`, `SEEK_ARG=="seek"`, `defined FF_STREAMS`), `CROP_L`/`CROP_R`; `%DBG%`/`:DEBUG` intentionally kept (47 places).
- `PS_STATUS_FILE` is still an unused diagnostic channel (reject reason currently goes through `PROBE_REASON`).
- FFmpeg: no dead code currently known (removed 2026-11-30: `RESIZE_PARAM`/`RESIZE_REQUIRED`/`FILTER_HAS_*`, `AUTO_RES_*`, `FOUND`).

## Overall tests

- `test.mkv` (1280×720) as the shared test file.
- Both wrappers: usage, token `920`, `auto` crop (synthetic bars), reject cases, audio re-encode; PS blocks hash-identical, auto-crop E2E 1920×800; 8 invalid arguments → both report all 8, valid run ok.
- Before every push: verify `nvencc64_wrapper.cmd`, `ffmpeg_wrapper.cmd`, `clean-all.cmd`, and `encode-all.cmd` are hash-identical; `move-all.cmd` is generated at deployment with the real paths (intentionally not hash-identical).

## GitHub

- Monorepo: `rainman74/Video_Wrappers`; tags `1.0`–`3.1`.
- Old repo `rainman74/FFmpeg_Wrapper` is archived.

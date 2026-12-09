# Video_Wrappers

Monorepo für die beiden Encoding-Wrapper und ihre gemeinsamen Hilfsskripte. Es entstand am 2026-12-09 aus den vormals getrennten Repositories `NVEncC64_Wrapper` und `FFmpeg_Wrapper` (letzteres ist archiviert).

## Aufbau

| Pfad | Inhalt |
|---|---|
| `nvencc\` | `nvencc64_wrapper.cmd` (NVIDIA NVEncC) inkl. Doku |
| `ffmpeg\` | `ffmpeg_wrapper.cmd`, `ffmpeg_audio_converter.cmd`, `ffmpeg_avs.cmd`, `ffmpeg_video_converter.cmd` inkl. Doku |
| `shared\` | gemeinsame Hilfsskripte: `clean-all.cmd`, `encode-all.cmd`, `move-all.cmd` |
| `test.mkv` | gemeinsame Testdatei für beide Wrapper |

## Wrapper

- **NVEncC:** `nvencc\nvencc64_wrapper.cmd` — Hardware-Encoding mit `nvencc64.exe` (HEVC/H.264/AV1), Auto-Crop, Audio-Reencode, Filter-/Mode-Tokens. Details: [`nvencc/README.md`](nvencc/README.md).
- **FFmpeg:** `ffmpeg\ffmpeg_wrapper.cmd` — Software-/NVENC-Encoding über `ffmpeg.exe`, Auto-Crop, Filter, Audio. Details: [`ffmpeg/README.md`](ffmpeg/README.md).

## Gemeinsame Hilfsskripte

`shared\clean-all.cmd`, `shared\encode-all.cmd` und `shared\move-all.cmd` werden wie die Wrapper nach `%CMDPATH%\bin\` deployt und dort im Alltag aufgerufen.

## Deployment

`.___PUSH___.cmd` im Repo-Root (lokal, nicht versioniert):

1. kopiert `shared\*.cmd`, `nvencc\*.cmd` und `ffmpeg\*.cmd` nach `%CMDPATH%\bin\` (überschreibt dort),
2. committet alle Änderungen („Updates“) und pusht nach GitHub.

Jede Änderung an einer `.cmd` wird so sofort nach `bin` gesynct; der Alltagsworkflow ruft ausschließlich die `bin`-Kopien auf.

## Tests

`test.mkv` (1920×1080, 30 s) ist die gemeinsame Testdatei für beide Wrapper. Beispiel:

```bat
nvencc64_wrapper hevc ac3 auto auto
ffmpeg_wrapper hevc ac3 auto auto
```

## Historie

Die vollständige Git-Historie beider Vorgänger-Repos ist enthalten; `FFmpeg_Wrapper` wurde per `git subtree` unter `ffmpeg\` eingemergt. Das alte GitHub-Repo `rainman74/FFmpeg_Wrapper` ist archiviert und verweist hierher.

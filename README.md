# Video_Wrappers

Monorepo für die beiden Encoding-Wrapper und ihre gemeinsamen Hilfsskripte.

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

`shared\clean-all.cmd`, `shared\encode-all.cmd` und `shared\move-all.cmd` werden wie die Wrapper nach `%CMDPATH%\bin\` deployt.

## Tests

`test.mkv` (1280×720) ist die gemeinsame Testdatei für beide Wrapper. Beispiel:

```bat
nvencc64_wrapper hevc ac3 auto auto
ffmpeg_wrapper hevc ac3 auto auto
```

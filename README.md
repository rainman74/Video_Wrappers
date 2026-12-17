<img width="1608" alt="image" src="https://github.com/user-attachments/assets/11dc998f-f98d-4c69-8427-bb2e80db4fce" />

# Video_Wrappers

Batch video transcoding wrappers for **NVEncC64** and **FFmpeg** with a professional-grade auto-crop that no other tool currently offers: it aligns every source with film-industry standard formats and unifies the output accordingly — without losing a single real pixel. Automatic quality selection, audio handling, and metadata cleanup are included. Both wrappers share the same command syntax; differences are marked in parentheses.

> ### ⚡ Daily Use
>
> **`nvencc64_wrapper hevc ac3 auto auto`** covers about 99 % of all use cases: HEVC video, AC3 for every audio track, and automatic cropping to standard video dimensions. Audio tracks are only re-encoded when their format differs; matching tracks are copied. If your library is stored as H.264/AAC, use `nvencc64_wrapper h264 aac auto auto` instead. The wrapper ensures the correct defaults for all tracks.

## Features

- **Auto-crop** — `ffmpeg cropdetect` at 3 relative positions (15/45/75 %), median, strict snapping to standard resolutions (Full HD and HD tables; no free-form cropping)
- **Auto-quality** — quality level based on the decade in the filename (`(19xx)` = hq, `(20xx)` = def)
- **Auto-skip** — files already in the target codec are moved; non-conforming audio tracks are re-encoded (video stays `copy`)
- **Audio encoding** — AC3, AAC, E-AC3, or direct copy (including selective streams)
- **Filter/mode** — denoise, sharpening, super-resolution, VSR, deinterlacing, HDR→SDR, and more
- **VHS restore** — field repair + deinterlacing for VHS captures (`vhsRestore`, ONNX model PAL/SECAM; NVEncC only)
- **Start position** — trim the beginning via optional 9th parameter `seek=<hh:mm:ss.ms>`
- **AviSynth** — `*.avs` scripts are read directly without codec detection
- **Tag cleanup** — automatic MKV metadata normalization via `mkvpropedit`
- **Error handling** — files that cannot be analyzed (except `*.avs`) go to `_Check/`
- **Helper scripts** — `encode-all`, `move-all`, `clean-all` in `bin`
- **Audio converter** — `ffmpeg_audio_converter.cmd`: convert audio tracks, up/downmix, tag, export MP3, add a silent track (FFmpeg only)
- **Video converter** — `ffmpeg_video_converter.cmd`: extract/burn/mux SRT, strip metadata, GIF/animated frame export, LUT, mask/preview, cut/join (FFmpeg only)
- **Container converter** — `ffmpeg_container_converter.cmd`: remux to MKV/MP4 and VP9/Opus WebM encoding
- **Audio delay precheck** — both wrappers detect a delayed first GER/DEU audio track, normalize it with leading silence, and verify the output audio tracks against the source
- **Debug mode** — detailed output via `set "DEBUG=1"` in the respective wrapper file

## Requirements

Available on `PATH`:

| Executable | Repository |
|---|---|
| `ffmpeg.exe` | [FFmpeg/FFmpeg](https://github.com/FFmpeg/FFmpeg) |
| `ffprobe.exe` | [FFmpeg/FFmpeg](https://github.com/FFmpeg/FFmpeg) |
| `mediainfo.exe` | [MediaArea/MediaInfo](https://github.com/MediaArea/MediaInfo) |
| `mkvpropedit.exe` | [mbunkus/mkvtoolnix](https://github.com/mbunkus/mkvtoolnix) |
| `mkvmerge.exe` | [mbunkus/mkvtoolnix](https://github.com/mbunkus/mkvtoolnix) |
| `nvencc64.exe` | [rigaya/NVEnc](https://github.com/rigaya/NVEnc) |

## Input formats

The working directory processes `*.mkv`, `*.mp4`, `*.mpg`, `*.mov`, `*.avi`, `*.webm`, and `*.avs`; output is written to `_Converted\<filename>.mkv`.

**AviSynth (`*.avs`):** mediainfo codec detection is skipped. NVEncC uses the AviSynth reader (`--avs`, regardless of the `decoder` parameter); FFmpeg reads the script directly (no `-hwaccel`, audio mapping optional). The `chkenc` check is skipped. If the probe fails with `crop=auto`, encoding continues without auto-crop; the script is **not** moved to `_Check`.

## Usage

```
nvencc64_wrapper  <encoder> [audio] [quality] [crop] [filter] [mode] [decoder] [chkenc] [seek=<hh:mm:ss.ms>]
ffmpeg_wrapper    <encoder> [audio] [quality] [crop] [filter] [mode] [decoder] [chkenc] [seek=<hh:mm:ss.ms>]
```

| Pos | Parameter | Default | Description |
|-----|-----------|---------|-------------|
| 1 | **encoder** | (required) | Video encoder |
| 2 | **audio** | `ac3` | Audio handling |
| 3 | **quality** | `def` | Quality level (NVEncC: QVBR; FFmpeg: CQ) |
| 4 | **crop** | `none` | Crop mode / target resolution |
| 5 | **filter** | `none` | Filter chain |
| 6 | **mode** | `none` | Special modes (deinterlace, FPS, HDR→SDR, Dolby Vision) |
| 7 | **decoder** | NVEncC: `hw`, FFmpeg: `auto` | Hardware/software decoder |
| 8 | **chkenc** | `true` | Detect already encoded files |
| 9 | **seek** | (optional) | Trim the beginning: `seek=<hh:mm:ss.ms>` |

### encoder (position 1)

| Value | Codec | Profile |
|-------|-------|---------|
| `def` / `hevc` | HEVC (H.265) | main |
| `he10` | HEVC (H.265) | main10, 10-bit |
| `h264` | H.264 | high |
| `av1` | AV1 | NVEncC: high; FFmpeg: main |
| `av10` | AV1 10-bit | both (NVEncC: `--output-depth 10`) |

### audio (position 2)

| Value | Behavior |
|-------|----------|
| `ac3` (default) | AC3: stereo → 192k, 5.1 → 384k, 7.1 → 5.1 downmix. Both wrappers: matching tracks `copy`, others re-encoded |
| `aac` | AAC: stereo → 128k, 5.1 → 256k. Both wrappers: matching tracks `copy`, others re-encoded |
| `aacs` | AAC, all tracks 2ch 128k; during audio re-encode, conforming AAC ≤2ch tracks stay `copy` |
| `eac3` | E-AC3: stereo → 320k, 5.1 → 640k. Both wrappers: matching tracks `copy`, others re-encoded |
| `copy` | Copy all audio streams unchanged |
| `copy1` | Copy only stream 1 |
| `copy2` | Copy only stream 2 |
| `copy12` | Copy streams 1 and 2 |
| `copy23` | Copy streams 2 and 3 |

### quality (position 3)

<table>
<thead>
<tr><th>Level</th><th>NVEncC HEVC</th><th>NVEncC H.264</th><th>FFmpeg HEVC</th><th>FFmpeg H.264</th><th>FFmpeg AV1</th></tr>
</thead>
<tbody>
<tr><td><code>uhq</code></td><td>24</td><td>20</td><td>22</td><td>20</td><td>22</td></tr>
<tr><td><code>hq</code></td><td>26</td><td>22</td><td>24</td><td>22</td><td>24</td></tr>
<tr><td><code>def</code> (default)</td><td>28</td><td>24</td><td>26</td><td>24</td><td>26</td></tr>
<tr><td><code>lq</code></td><td>30</td><td>26</td><td>28</td><td>26</td><td>28</td></tr>
<tr><td><code>ulq</code></td><td>32</td><td>28</td><td>30</td><td>28</td><td>30</td></tr>
<tr><td><code>auto</code></td><td colspan="5">Automatic based on the year in the filename: <code>(19xx)</code> → hq, <code>(20xx)</code> → def, otherwise def</td></tr>
</tbody>
</table>

> NVEncC uses the same levels for AV1 as for HEVC.

### crop (position 4)

**Automatic:**

| Value | Behavior |
|-------|----------|
| `auto` | `cropdetect` at 3 relative positions (15/45/75 %), median; snapping to standard resolutions (Full HD/HD tables); outside tolerance → `REJECTED` to `_Check`; reason printed as `WARNING: Auto-crop rejected (<reason>).` |
| `none` | No crop |

**Vertical crop (black bars top/bottom, target width 1920):**
`696`, `752`, `768`, `800`, `804`, `808`, `812`, `816`, `872`, `920`, `960`, `1012`, `1024`, `1036`, `1040`

**Resolutions (no active crop, scaling only):**

| Value | Resolution |
|-------|------------|
| `43` | 720x540 (4:3 downscale; NVEncC `--output-res`, FFmpeg `zscale` spline36) |
| `169` | 960x540 (16:9 downscale; NVEncC `--output-res`, FFmpeg `zscale` spline36) |
| `720` | 1280x-2 (fixed width) |
| `720p` | -2x720 (fixed height) |
| `720f` | 1280x720 (fixed) |
| `1080` | 1920x-2 (fixed width) |
| `1080p` | -2x1080 (fixed height) |
| `1080f` | 1920x1080 (fixed) |
| `1440f` | 1440x1080 (fixed; FFmpeg scales the full frame) |
| `2160` | 3840x-2 (fixed width) |
| `2160p` | -2x2160 (fixed height) |
| `2160f` | 3840x2160 (fixed) |

**Letterbox standards (1920x1080 base with horizontal crop):**
`1348`, `1408`, `1420`, `1440`, `1480`, `1500`, `1620`, `1764`, `1772`, `1780`, `1788`, `1792`, `1800`
(`1440` = centered crop + output 1440x1080; FFmpeg only crops, no scaling.)

**HD letterbox (1280x720 base, 720p sources only):**
`h692`, `h640`, `h580`, `h544`, `h536`, `h464` (crop only; results in 1280x692 … 1280x464)

**HD pillarbox (1280x720 base, 720p sources only):**
`h960`, `h988`, `h1080`, `h1196` (crop + output; results in 960x720 … 1196x720)

**Aliases (all = no crop):** `c1`, `c2`, `c3`, `c4`, `c5`, `c6`

**Case-insensitive:** All tokens (`encoder`, `audio`, `quality`, `crop`, `filter`, `mode`, `decoder`, `chkenc`) are matched case-insensitively (`HEVC` = `hevc`, `1080P` = `1080p`).

### filter (position 5)

| Value | Effect |
|-------|--------|
| `none` | No filter |
| `edgelevel` | Edge sharpening (NVEncC: `--vpp-edgelevel` + `--vpp-detailsharpen`; FFmpeg: `unsharp=0.5`) |
| `smooth` | Blur (NVEncC: `--vpp-msmooth`; FFmpeg: `avgblur=3x3`) |
| `nlmeans` | Noise reduction (`--vpp-nlmeans` + unsharp, or `nlmeans`) |
| `gauss` | Gaussian blur (NVEncC: 3px; FFmpeg: `gblur=sigma=1`) |
| `sharp` | Sharpening (NVEncC: `--vpp-msharpen`; FFmpeg: `unsharp=1.0`) |
| `denoise` | Denoise (NVEncC: NVIDIA webcam denoise, light; FFmpeg: `atadenoise`) |
| `denoiseHQ` | Strong denoise (NVEncC: webcam denoise; FFmpeg: `dctdnoiz` + `atadenoise`) |
| `artifact` | Artifact reduction (NVEncC: ngx-vsr denoise q8; FFmpeg: `deblock=weak`) |
| `artifactHQ` | Strong artifact reduction (NVEncC: q11; FFmpeg: `deblock=strong`) |
| `log` | NVEncC: packet log (`--log-packets`); FFmpeg: placeholder (no filter) |
| `f1`–`f6` | Aliases = no filter |
| `bm3d` | BM3D denoise (NVEncC `--vpp-bm3d`; FFmpeg `bm3d`) |
| `vsr`, `vsrArtifact`, `vsrArtifactHQ`, `vsrDenoise`, `vsrDenoiseHQ`, `vsrDeBlur`, `vsrDeBlurHQ`, `vsrDetailRestore`, `vsrDetailRestoreHQ`, `vsrStream`, `vsrStreamHQ` | NVIDIA VSR/NGX variants — **NVEncC only** |
| `deHalo`, `deHalo2` | Fine dehalo (`--vpp-finedehalo`) — **NVEncC only** |
| `vhsRestore` | VHS restore (`--vpp-vhs-restore model=vhs_restore_pal`, bob) — **NVEncC only** |
| `text` | Overlay text (`drawtext`) — **FFmpeg only** |
| `reverb` | Audio noise reduction (NVEncC `--audio-filter afftdn`; FFmpeg `afftdn`) |
| `deblock` | Deblocking/denoising (NVEncC `--vpp-deblock`; FFmpeg `hqdn3d`) |
| `smooth31`, `smooth63` | Strong/extreme blur (`avgblur`) — **FFmpeg only** |
| `gauss5` | Strong Gaussian blur (NVEncC `--vpp-gauss 5`; FFmpeg `gblur=sigma=5`) |
| `median`, `largemedian` | Median filter — **FFmpeg only** |
| `superres`, `superreshq` | Upscale ×2 (Lanczos/Spline) — **FFmpeg only** |
| `ushrp`, `ushrpdenoise`, `ushrpdenoisehq`, `ushrpartifact`, `ushrpartifacthq` | Upscale + sharpen/denoise/artifact removal — **FFmpeg only** |

> `vhsRestore` uses the `vhs_restore_pal` model from the configured ONNX model directory; `mode=bob` doubles the frame rate. Cannot be combined with `--vpp-onnx-deint`; for SECAM use `model=vhs_restore_secam`.

### mode (position 6)

| Value | Effect |
|-------|--------|
| `none` | No special mode |
| `deint` | Deinterlacing (NVEncC: adaptive; FFmpeg: BWDIF) |
| `double` | Frame doubling (NVEncC: FRUC; FFmpeg: `minterpolate`) |
| `23fps`, `25fps`, `30fps`, `60fps`, `29fps`, `59fps` | Force FPS |
| `tweak` | Brightness/contrast/gamma/saturation (NVEncC: VPP; FFmpeg: `eq`) |
| `lighter`, `darker`, `vintage`, `linear` | Curves adjustment |
| `hdrToSDR`, `hdrToSDRR`, `hdrToSDRM`, `hdrToSDRH` | HDR→SDR (BT.2390/Reinhard/Mobius/Hable); token is case-insensitive |
| `dv` / `dolby-vision` | Dolby Vision: NVEncC passthrough (RPU/master display/MaxCLL); FFmpeg tonemapping via `libplacebo` |
| `ivtc` | Inverse telecine + decimate (NVEncC `--vpp-ivtc --vpp-decimate`; FFmpeg `fieldmatch,decimate`) |
| `rtgmc`, `rtgmcp` | RTGMC deinterlacer — **NVEncC only** |
| `framegen`, `framegen4`, `framegen8`, `framegenHQ` | NVVFX frame generation (Ada) — **NVEncC only** |
| `yadif`, `yadifbob` | YADIF deinterlacing (NVEncC `--vpp-yadif`; FFmpeg `yadif`, bob = double frame rate) |
| `brighter` | Brighten (NVEncC `--vpp-curves preset=lighter`; FFmpeg `eq=brightness=0.03`) |

### decoder (position 7)

| Value | Behavior |
|-------|----------|
| `def` | NVEncC: hardware (`--avhw`); FFmpeg: automatic (`-hwaccel auto`) |
| `hw` | Hardware (NVEncC `--avhw`; FFmpeg `-hwaccel auto`) |
| `sw` | Software (`--avsw` or no hardware accelerator) |
| `auto` | Automatic decoder selection |
| `cuda` | `-hwaccel cuda -hwaccel_output_format cuda` — **FFmpeg only** |
| `cuvid` | `-hwaccel cuvid` — **FFmpeg only** |
| `vp8`, `vp9`, `vpx` | CUVID decoder for VP8/VP9/VPX — **FFmpeg only** |
| `mpeg2` | CUVID + `mpeg2_cuvid` + adaptive deinterlacing — **FFmpeg only** |

> `*.avs` sources use no hardware decoder; the selection is ignored.

### chkenc (position 8)

| Value | Behavior |
|-------|----------|
| `def` / `true` (default) | Checks whether the source is already in the target codec → skips re-encoding; non-conforming audio tracks are re-encoded individually by both wrappers (video copy) |
| `false` | Always re-encode |

### seek (position 9, optional)

| Value | Behavior |
|-------|----------|
| `seek=<hh:mm:ss.ms>` | Starts at this position, e.g. `seek=00:00:30.989`; format `[hh:]mm:ss[.ms]`, validated before encoding |

- cmd.exe splits at `=`; the wrapper joins `seek` and the value again — possible without quotes or with `"seek=…"`.
- NVEncC `--seek` is keyframe-based (output starts at the next keyframe); FFmpeg places `-ss` before the input.
- Applies to all files in the run; invalid values abort before encoding.

## Auto-crop in detail

1. **Probe:** `cropdetect=limit=20:round=2:reset=0` at 3 relative positions (15/45/75 %; clips <1.5 s: 0.2/0.6/1.0 s)
2. **Median:** from plausible results (windows <50 % of the source area are discarded)
3. **Mapping:** strictly to standard resolutions (Full HD/HD tables); over-crop max. 4 px, under-crop max. 8 px
4. **Validation:** reject on asymmetry, windowbox, anamorphic sources (except SAR 0.995–1.005), or tolerance overflow → `_Check` with reason

The HD tables (`1280x720` base) apply to HD sources; Full HD sources use the 1080p tables. Source < `960x464` → reject.

## Audio re-encode for already encoded video

If the video stream is already in the target codec, the audio tracks are checked:

- **`copy`/`copy1`/`copy2`/`copy12`/`copy23`:** moved unchanged to `_Converted`; track filters are ignored.
- **`ac3`/`aac`/`eac3`** (or empty): if all tracks conform (or no audio is present), the file is moved. Otherwise the source is left untouched; FFmpeg creates the output with `-c:v copy`:
  - conforming tracks: `-c:a:<idx> copy`
  - non-conforming tracks: AC3 (2ch 192k, >2ch 384k/5.1 downmix), AAC (128k/256k), E-AC3 (320k/640k)
  - **`aacs`:** AAC, all tracks 2ch 128k (FFmpeg: during audio re-encode only non-conforming tracks; conforming AAC ≤2ch stay `copy`)
- Subtitles, chapters, and attachments (fonts) are preserved; afterwards metadata cleanup, remuxing if needed, and a 5-s countdown. On error, the partial output is deleted and the source remains unchanged.

## Metadata cleanup (tag edit)

After encoding, MKV metadata is normalized via `mkvpropedit`:

- **Video track:** language `und`, default/forced flags 0, name removed
- **Audio:** first German track (`ger`/`deu`) becomes default
- **Subtitles:** forced tracks flagged correctly (first forced = default+forced)
- **Track names:** pure language names (`Deutsch`, `English`), `Full`, `SDH`/`Forced` normalized or removed

## Debug mode

In the respective wrapper file, in the INIT section:

```cmd
set "DEBUG=1"
```

Enables detailed output for crop detection, encoder parameters, and intermediate results.

## Workflow

1. All video files in the current folder are processed one after another.
2. Per file: codec check (skipped for `*.avs`) → auto-crop if requested → encoding to `_Converted/<name>.mkv`.
3. After encoding: 5 s pause, then the next file.
4. At the end: space savings (source sizes vs. output sizes); no message for an empty folder.

## Error handling

- **Unknown codec** → `_Check/` (not for `*.avs`)
- **Crop probe failed** → `_Check/` (for `*.avs`: warning, continue without crop)
- **Asymmetric bars / windowbox / anamorphic source** → `_Check/`
- **Source too small** (< `960x464`) → `_Check/`
- **Tag edit failed** → `_Check/`
- **Audio re-encode failed** → partial output is deleted, source remains unchanged

**Console colors:** all `WARNING:` lines are yellow, all `ERROR:` lines are red (in both wrappers, including PowerShell-emitted messages).

**CTRL+C during encoding:** At `Terminate batch job (Y/N)?`, `N` makes the wrapper delete the current `_Converted\…part.mkv` and `…audionorm.mkv`, then automatically restart the current file from the beginning. `Y` terminates the batch immediately; leftovers are removed at the next wrapper start (`_Converted\*.part.mkv`, `_Converted\*.audionorm.mkv`). Other encoding errors delete the audionorm file immediately as well.

## Audio delay precheck (both wrappers)

Before encoding, the first audio track is inspected for both wrappers (embedded PowerShell block `#PS_AUDIO_PRECHECK_BEGIN#`…`#PS_AUDIO_PRECHECK_END#` in each wrapper):

- If the first audio track is not `ger`/`deu`, nothing happens (no detection, no normalization).
- If the first audio track is `ger`/`deu` and its first packet starts more than **1000 ms after the first video packet**, it is considered delayed:
  - exactly one GER/DEU audio track → automatic silence normalization for this file: a `WARNING` is printed first, then the delayed track is re-encoded in a temporary normalized source with leading silence, so it starts at timestamp 0 and stays in sync. All other streams are copied untouched, the original source is not modified. Encoding then runs normally (normalized source is used only for the encode).
  - multiple GER/DEU audio tracks → `WARNING`, the file is moved to `_Check/` for manual review (other German tracks could be delayed too).
  - audio mode `copy*` → warning only, no normalization.
- A delay up to 1000 ms is left untouched; other (non-German) audio tracks are never part of this check.
- After encoding, the output audio tracks are verified against the source: track count, language order and (without `seek`) container duration. On mismatch the output is removed with a warning and the source remains in place.

## Helper scripts in `bin`

| Script | Purpose |
|--------|---------|
| `encode-all.cmd` | Batch run: `nvencc64_wrapper hevc ac3 auto auto` in the current folder, then `HQ`/`LQ`/`HEVC` and `_Various` (NVEncC wrapper) |
| `move-all.cmd` | Moves finished `_Converted` files to your movie and series folders. |
| `clean-all.cmd` | Cleans up loose sidecar files in movie folders and moves leftovers. |

> Do not run `clean-all.cmd` while a download/copy is in progress: for `<Title> (1).mkv`, the original is deleted and the copy is renamed.

## Examples

```cmd
nvencc64_wrapper hevc ac3
ffmpeg_wrapper hevc ac3
```
Default: HEVC, AC3, quality def, no crop, no filter.

```cmd
nvencc64_wrapper hevc ac3 auto auto
ffmpeg_wrapper hevc ac3 auto auto
```
Automatic quality + automatic crop.

```cmd
nvencc64_wrapper hevc copy auto 1080 vsr
ffmpeg_wrapper hevc copy auto 1080 ushrp
```
HEVC, audio copy, auto quality, 1080p; NVEncC with VSR, FFmpeg with upscaling + sharpening.

```cmd
nvencc64_wrapper he10 copy hq 1080 gauss sw false
ffmpeg_wrapper he10 copy hq 1080 gauss sw false
```
10-bit HEVC, audio copy, hq, Gaussian blur, software decoder, always re-encode.

```cmd
nvencc64_wrapper hevc eac3 auto none vsrDenoise auto false
ffmpeg_wrapper hevc eac3 auto auto ushrpdenoise auto false
```
HEVC, E-AC3, auto quality; NVEncC with ngx-vsr denoise, FFmpeg with upscaling + denoise.

```cmd
nvencc64_wrapper av1 aac lq 720p sharp
ffmpeg_wrapper av1 aac lq 720p sharp
```
AV1, AAC, lq, 720p height, sharpening.

```cmd
nvencc64_wrapper hevc ac3 auto none none hdrToSDR
ffmpeg_wrapper hevc ac3 auto none none HDRtoSDR
```
HDR→SDR (BT.2390).

```cmd
nvencc64_wrapper hevc copy hq none vhsRestore
```
VHS restore (NVEncC only): field repair + deinterlacing, double frame rate.

```cmd
nvencc64_wrapper hevc ac3 auto none rtgmc none hw true seek=00:00:30.989
ffmpeg_wrapper hevc ac3 auto none yadif none sw true seek=00:00:30.989
```
Trim the beginning + deinterlacing (NVEncC RTGMC, FFmpeg YADIF).

## FFmpeg converters (FFmpeg only)

### Audio converter (`ffmpeg_audio_converter.cmd`)

Converts/tags audio tracks; video is copied. Output `_Converted\<name>.mkv` (or `.mp3`); existing outputs are skipped. On conversion error or cancellation, the partial `.part` output is deleted and the source remains in place (no `_Check/` move); `.part` leftovers are cleaned up at the start of the next run.

```
ffmpeg_audio_converter <profile> [select]
```

| Profile | Behavior |
|---------|----------|
| `ac3` | AC-3, 192k (≤2ch)/384k (>2ch); matching AC-3 tracks are copied |
| `ac351` | AC-3, target 5.1, 384k |
| `ac351u` | like `ac351`, 1–2ch sources upmixed to 5.1 |
| `ac320` | AC-3, target 2.0, 192k |
| `ac320d` | like `ac320`, >2ch downmixed to 2.0 |
| `aac` / `aac20` | AAC, target 2.0, 128k/256k |
| `aac20d` | like `aac20`, >2ch downmixed |
| `aac51` | AAC, target 5.1 |
| `aac51u` | like `aac51`, 1–2ch upmixed |
| `eng` / `ger` | tag only (language `eng`/`ger`, no re-encode) |
| `copy` | copy all tracks (with `select` only deu/ger/eng) |
| `mp3` | first audio track → MP3 320k stereo without video (`_Converted\<name>.mp3`); an already-MP3 first audio track is stream-copied instead of re-encoded, pure `.mp3` files are moved |
| `silence` | appends a silent AAC track (stereo, 192k); existing streams are copied |

**Matching:** copies only when codec **and** channel class match (2.0 = 1–2ch, 5.1 = 3–6ch); 7.1 (8ch) is downcoded via `-ac 6` for a 5.1 target. Up/downmix only applies to tracks that must be re-encoded.

**`select`** (optional): only `ger`/`deu` and `eng` tracks (DE first, source order).

```cmd
ffmpeg_audio_converter ac351 select
ffmpeg_audio_converter aac51u
ffmpeg_audio_converter copy select
ffmpeg_audio_converter mp3
ffmpeg_audio_converter silence
```

### Video converter (`ffmpeg_video_converter.cmd`)

```
ffmpeg_video_converter <profile> [param]
```

| Profile | Purpose | Output |
|---------|---------|--------|
| `srt_extract` | all subtitle tracks as SRT (`<name>.DE\|EN\|UN[.Forced][.N].srt`) | `_Converted\*.srt` |
| `srt_burn` | burn in `<name>.srt` | `_Converted\<name>.mkv` |
| `srt_merge` | mux matching `<name>.*.srt` (DE, EN, UN; forced first) | `_Converted\<name>.mkv` |
| `strip` | remove global tags, chapters, stream/statistics tags (only `*.mkv`); attachments remain | `_Converted\<name>.mkv` |
| `gif` | 2-pass GIF (`palettegen`/`paletteuse`) | `_Converted\<name>.gif` |
| `animgif` | frame-by-frame GIF export (one single-frame `.gif` per frame, 20 fps, original size) | current folder: `<name>_anim_001.gif`, … |
| `lut <file>` | apply LUT (`.cube`→`lut3d`, image→`haldclut`) | `_Converted\<name>.mkv` |
| `mask` | frame at 05:00 → `<name>_mask.png` + 30-s clip `<name>_clip.mkv` | current folder |
| `cut` | every `*.mkv`/`*.mp4` → `<name>_part_00.mkv`, … (300 s, stream copy) | current folder |
| `join` | all `<name>_part_*.mkv` → `<name>.mkv` (concat, stream copy) | current folder |

**Skip behavior:** `cut` checks for existing parts, `join` for an existing `<name>.mkv`, `animgif` for an existing `<name>_anim_001.gif` → `SKIP: …`. Source files/parts are never deleted. `animgif` writes to `<name>_anim_###.part.gif` and renames only after success.

**`strip` fast path:** a source that is already clean (no global/track tags, no chapters, empty writing/muxing application, all track languages `und`, no track names/title tags) is only moved to `_Converted` with `MOVE: <name> already clean.`; otherwise the usual FFmpeg remux + `mkvpropedit` cleanup runs.

**Encoding (only `srt_burn`/`lut`):** `hevc_nvenc` (main, `preset p7`, `tune hq`, `cq 26`, `multipass fullres`, spatial/temporal AQ, `lookahead 24`, `refs 4`, `bf 3`, `b_ref_mode middle`) to `yuv420p`; audio → AC3 (existing AC3 is copied), subtitles are copied.

```cmd
ffmpeg_video_converter srt_extract
ffmpeg_video_converter srt_burn
ffmpeg_video_converter srt_merge
ffmpeg_video_converter strip
ffmpeg_video_converter gif
ffmpeg_video_converter animgif
ffmpeg_video_converter lut haldclut_regrade.png
ffmpeg_video_converter mask
ffmpeg_video_converter cut
ffmpeg_video_converter join
```

### Container converter (`ffmpeg_container_converter.cmd`)

```
ffmpeg_container_converter <profile>
```

| Profile | Purpose | Output |
|---------|---------|--------|
| `mkv` | remux `*.avi`, `*.mov`, `*.mp4`, `*.webm` to MKV with `mkvmerge`, all streams copied | `_Converted\<name>.mkv` |
| `mp4` | remux `*.mkv` to MP4 with FFmpeg stream copy; only the first video and first audio track are kept (like the old `mp4.cmd`); a warning reports omitted streams | `_Converted\<name>.mp4` |
| `webm` | encode `*.mkv`/`*.mp4` to VP9/Opus with the old `webm.cmd` settings (`libvpx-vp9` CRF 32 realtime, `libopus` 160k VBR) | `_Converted\<name>.webm` |

Sources are always kept. Existing outputs are skipped; conversion runs through `.part` files that are renamed only after success (deleted on error/cancellation, source unchanged).

```cmd
ffmpeg_container_converter mkv
ffmpeg_container_converter mp4
ffmpeg_container_converter webm
```

## Launcher wrappers in `bin` (FFmpeg only)

`funac.cmd` and `funvc.cmd` call the converters with `%*`; without parameters they print usage:

```cmd
funac ac3 select
funvc strip
funvc lut haldclut_regrade.png
```

`mkv.cmd`, `mp4.cmd` and `webm.cmd` call `ffmpeg_container_converter` with the matching profile.

## License

Private use / experimental. No warranty.

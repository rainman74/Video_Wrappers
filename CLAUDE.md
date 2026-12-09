# Projekt: Video_Wrappers (Monorepo)

Monorepo für die Encoding-Wrapper und gemeinsamen Hilfsskripte. Es entstand am 2026-12-09 aus den Repos `NVEncC64_Wrapper` und `FFmpeg_Wrapper`; das FFmpeg-Repo wurde per `git subtree` unter `ffmpeg\` eingemergt.

## Struktur

```
\
├─ README.md, CLAUDE.md          (diese Monorepo-Doku)
├─ .___PUSH___.cmd              (lokaler Deploy + Commit/Push, nicht versioniert)
├─ test.mkv                     (gemeinsame Testdatei)
├─ nvencc\                      (NVEncC-Wrapper + nvencc\README.md, nvencc\CLAUDE.md)
├─ ffmpeg\                      (FFmpeg-Wrapper/Converter + ffmpeg\README.md, ffmpeg\CLAUDE.md)
└─ shared\                      (clean-all, encode-all, move-all)
```

## Doku

- **NVEncC:** `nvencc\CLAUDE.md` — Wrapper-Details, Tokens, Auto-Crop, Audio-Reencode, Tests, Dead-Code-Liste.
- **FFmpeg:** `ffmpeg\CLAUDE.md` — Wrapper/Converter, Tokens, Auto-Crop, Tests.
- Beide Modul-Dokumente sind maßgeblich für ihren Bereich; dieses Root-Dokument regelt nur Monorepo/Deployment.

## Deployment (Pflichtschritt)

`.___PUSH___.cmd` im Repo-Root ausführen. Es kopiert:

```
shared\*.cmd   -> %CMDPATH%\bin\
nvencc\*.cmd   -> %CMDPATH%\bin\
ffmpeg\*.cmd   -> %CMDPATH%\bin\
```

danach `git add .`, Commit „Updates“, `git push`. **Jede Änderung an einer `.cmd` sofort syncen** — der Alltag ruft ausschließlich die `bin`-Kopien auf.

## Konventionen

- Neue Wrapper-/Converter-Skripte in den jeweiligen Modulordner legen, nicht ins Root.
- Gemeinsame Skripte (clean-all/encode-all/move-all) nach `shared\`.
- `test.mkv` bleibt die einzige gemeinsame Testdatei (keine Kopien in den Modulordnern).
- `.backup\`-Ordner sind lokal und werden nicht versioniert.
- `. ___PUSH___.cmd` und `. ___CLAUDE___.cmd` sind lokal (in `.gitignore`).
- Doku bei Codeänderungen mitpflegen; Modul-Doku bleibt in `nvencc\` bzw. `ffmpeg\`.

## GitHub

Repo: `rainman74/Video_Wrappers` (vormals `NVEncC64_Wrapper`). Das alte `rainman74/FFmpeg_Wrapper` ist archiviert.

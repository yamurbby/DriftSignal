# Asset registry

Every external asset in this repo: what it is, who made it, its license, and where it came from.

| Asset | Author | License | Source | Files in repo | Notes |
|---|---|---|---|---|---|
| Cyberpunk Street Environment (Version 2 layers) | ansimuz (Luis Zuno) | CC0 1.0 Universal (itch.io "Asset license" field, checked 2026-12-06) | https://ansimuz.itch.io/cyberpunk-street-environment | `assets/third_party/ansimuz_cyberpunk_street/back.png` (112×272), `middle.png` (256×272), `foreground_empty.png` (688×272, renamed from `foreground-empty.png`), `public-license.pdf` | From `cyberpunk-street-files.zip`. Unchanged pixels. Not used yet from the same zip: Version 1 layers (192 px tall), City Skyline layers, the `foreground.png` with painted cars, the music track, PSD/ASE sources. Attribution not required by CC0; credit "Art by Ansimuz" in the credits anyway. `SynthCitiesGodot.zip` was only read as a parallax setup example; nothing copied from it. |
| Silkscreen (pixel font) | Jason Kottke, The Silkscreen Project Authors | SIL Open Font License 1.1 (`OFL.txt` next to the font) | https://github.com/google/fonts/tree/main/ofl/silkscreen (downloaded 2026-12-06) | `fonts/silkscreen/Silkscreen-Regular.ttf`, `fonts/silkscreen/OFL.txt` | Debug HUD at 8 px. Imported with antialiasing, hinting and subpixel positioning off, so it draws on whole pixels. |

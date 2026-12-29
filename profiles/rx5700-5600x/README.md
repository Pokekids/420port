# RX 5700 + Ryzen 5 5600X profiles

## Benchmark profiles

- native.env.example: N10b-style native-FPS baseline, frame generation off, reduced crowd/traffic at 10%/15%.
- mvfg3x.env.example: N15a-style MVFG 3x test profile, same 10%/15% population values. Compare generated/presented FPS separately from native FPS.

These low population values are intentional for performance comparisons. They are not recommended as the normal gameplay population.

## Gameplay profiles

- gameplay-full-population-mvfg3x.env.example: full crowd and traffic density (100%/100%) with MVFG 3x.
- gameplay-vram-guard-mvfg3x.env.example: same gameplay settings, but caps the unused mip cache at 128 MiB. This is an experimental long-session VRAM mitigation. It may reduce retained VRAM, but can cause textures to be streamed again when revisiting areas. It is not a proven performance improvement until measured.

Population scaling hooks are present for the exact title image hash b99f876b74d4a77f03af5f878223b27bd647b5c35a79d5decd9f716504239e93. At runtime, confirm the hooks are placed. The environment values alone do not prove that the hooks activated.

## Settings

- settings.ini.example contains the N10b graphics settings baseline.
- Keep the installed runtime's data/<TITLE_ID>/settings.ini separate from the examples. Do not overwrite a working user settings file before a comparison.
- Use the benchmark profile only when intentionally reproducing the documented low-population performance runs.

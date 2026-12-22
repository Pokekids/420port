# RX 5700 + Ryzen 5 5600X Benchmarks (`420port`)

Measured on real 3D gameplay (not menus) over a scripted 6-phase 120-second route (look around, sprint, aim/ADS pan, action/jump/fire/reload, fast route, cooldown).

## Test System

- **CPU:** AMD Ryzen 5 5600X (6C / 12T, Zen 3)
- **GPU:** AMD Radeon RX 5700 8 GB (RDNA 1, Navi 10)
- **RAM:** 32 GB DDR4
- **OS:** Windows 11 Build 26300 (`GPUUploadHeap` + `LARP_FED_MAPPED=1` active without BIOS ReBAR)
- **Display / Preset:** `1920×1080`, `--console series-s`, Intel XeSS Balanced (58%), full audio on

## Progression Table

> Note on filtering: Early runs used `draws>=2000`. Once CPU draw-trimming reduced real gameplay draw counts from ~3,750 down to ~2,700 (with lighter segments at 1,000–1,999 draws), `draws>=2000` introduced survivorship bias by keeping only the heaviest frames. Both metrics are shown where available; **`draws>=1000`** is the primary fair gameplay metric.

| Run | Base / Change | Filter | `n` | Real FPS avg | med | 1% low | max | `gap_ms` | `draws` | Notes |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---|
| `base2m` | Archived `victory-rx580` (`1280×720`) | `draws>=2000` | 25 | **7.88** | — | 4.70 (min) | 9.60 | 132.3 | 4,041 | Old baseline (`archive/victory-rx580-r18`) |
| `play.log` | Stock Larp-Navi v16.9.1 + MVFG 6× | stock | 1,095 | 15.93 | — | — | 50.90 | — | 4,063 | MVFG 6× overhead |
| **N0** | Larp-Navi v16.9.1, FG off | `draws>=2000` | 3,119 | **24.02** | 24.71 | 16.52 | 31.40 | 41.63 | 4,606 | Rebase win (+16.1 FPS vs old baseline) |
| **N1** | `+ LARP_OPT_SKIP_UNTOUCHED_LISTS=1` | `draws>=2000` | 3,054 | **25.66** | 25.91 | 21.52 | 32.41 | 38.97 | 3,706 | Launcher `user.env` had set this to `0` |
| **N5** | `+ LARP_DYN_LOD=16,22,0.35,0.60` | `draws>=2000` | 3,132 | 25.88 | 26.20 | 19.05 | 31.91 | 38.65 | 4,036 | Slight gain |
| **N7** | Own `znver3` build + PDB sampling | `draws>=2000` | 2,769 | 23.57 | 24.28 | 16.30 | 34.40 | 42.43 | 4,329 | Profiling overhead |
| **N8 (FG off)** | `znver3` + 6-phase route | `draws>=2000` | 3,300 | **25.32** | 25.65 | 19.12 | 36.60 | 39.49 | 4,438 | `present_ms = 0.34`, `card_wait_ms = 0.00` |
| **N8 (MVFG 6×)** | Same + MVFG 6× | `draws>=2000` | 2,403 | 18.58 | 19.00 | 12.19 | 27.90 | 53.83 | 4,837 | **-6.74 real FPS (-26.6%)**, VRAM 5702/5792 MB |
| **N9a** | `stage_lists` scratch `Vec`s (audio ON) | `draws>=1000` | 3,766 | 24.50 | 25.29 | 18.46 | 45.11 | 40.82 | 3,757 | `draws>=2000`: 25.10 avg (`n=3,128`) |
| **N9b** | `+ LARP_OPUS_SILENT=1` | `draws>=2000` | 2,822 | 24.71 | 25.37 | 14.57 | 37.47 | 40.48 | 3,669 | **NO-GO** — reverted (`cpu_ms` rose 245→271) |
| **N10a** | 17 `settings.ini` CPU trim knobs | `draws>=1000` | 3,225 | 25.00 | — | — | — | — | 3,621 | `dyn_lod` drifted `0.5→0.6`; VRAM 5698/5547 |
| **N10b** | **Winning profile:** pinned `0.5` LOD + `CROWD=0.10` + `TRAFFIC=0.15` | `draws>=1000` | 3,248 | **26.41** | **28.66** | 15.98 | **40.70** | **37.86** | **2,707** | **-28% draws**, VRAM **5225/5533 MB**, **KEPT** |
| **N11** | `object_detail_distance=0.25`, `damage_models=off`, `LARP_FRAME_RATE=240` | `draws>=1000` | 3,341 | 25.54 | 26.32 | 18.09 | 33.59 | 39.16 | 3,476 | `draws>=2000`: 25.47 (`n=3,230`), VRAM 5600/5526 — **discarded in favor of N10b** |

## Current Bottleneck

Across all `Larp-Navi` runs, `card_wait_ms = 0.00 ms` and `present_ms ≈ 0.35–0.45 ms` (FG off). Performance is **100% CPU-bound** on the 6-core Ryzen 5 5600X inside command-list draw recording (`sub_busiest_ms ≈ 28–30 ms` across 5 recording threads).

## Code Changes in `420port` (`v0.2.0-rx5700-navi`)

- **`crates/larp-gpu/src/draw.rs` (`State::stage_lists`):** replaced per-call heap allocations for `viewed` and `kinds` with `thread_local!` scratch `Vec` buffers (restored cleanly on early returns).
- **Build:** `RUSTFLAGS="-C target-cpu=znver3"`, release profile (`lto = "fat"`).

## Verified NO-GOs

- `LARP_OPUS_SILENT=1` (silencing `opus-pure` decoder): **NO-GO** — 0 FPS gain, `cpu_ms` increased `245 → 271 ms` and 1% low regressed `19.25 → 14.57`. Reverted cleanly so full audio stays enabled.
- `LARP_SKIP_SHADOW_MESH=keep=2` / `LARP_SKIP_SHADOW_VS=keep=2`: discarded (25.00 vs 25.66 FPS; keep `keep=3`).
- `LARP_FRAME_GENERATOR=mvfg` + `6x` for real-FPS targets: **-26.6% real FPS** (`25.32 → 18.58`). Keep off by default.
- `object_detail_distance=0.25` + `damage_models_enabled=off` without `LARP_DYN_LOD`: scored lower avg/med/max and higher VRAM than N10b (`25.54` vs `26.41` avg).

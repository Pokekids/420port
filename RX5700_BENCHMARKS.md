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
| **N12** | `+ WORKERS=6`, `COPY_MEMO=1`, `TEXTURE_AT_CACHE=1`, `DESCRIPTOR_STRIPES=1`, `SKIP_NORT_PROBES=1`, `XMA_PRIORITY=0`, `MESH_PREP_GROUP=1` | `draws>=1000` | 3,780 | **29.21** | **29.46** | **23.37** | **41.37** | **34.24** | 2,685 | **+2.80 FPS avg, +7.39 FPS 1% low**, `sub_busiest=23.55 ms`, `VRAM 5337/5737`, **KEPT** |
| **N13** | `+ draw.rs` (dedup `staged_record`, O(1) scans) & `mesh_emu.rs` (`sort_unstable_by_key`, root delta) | `draws>=1000` | 3,540 | 27.26 | 27.31 | 18.66 | 41.27 | 36.68 | 3,391 | Heavy driving/cornfield route (+26% draws!), **`sub_busiest=23.66 ms`**, `prep=3.08 ms`, `present=0.23 ms`, `VRAM 5181/5459` |
| **N14a** | `LARP_SUBRENDER_WORKERS=7` | startup | — | — | — | — | — | — | — | Exited before click during pipeline load — keep `WORKERS=6` |
| **N14b (5m free-roam)** | `+ borrow_com` (`ManuallyDrop`, 0 `AddRef`), lazy `stage_lists`, `vehicle_hd_count=default` | `draws>=1000` | **7,870** | **27.23** | **27.28** | **22.22** | **51.68** | 36.73 | 3,564 | 5-min real play, **`VRAM 5110/5680 MB`**, `0 errors`, **all-time best µs/draw (`7.99`)!** |
| **N15a (MVFG 3×)** | **Winning FG profile:** `v0.3.1` + `MVFG 3×` + `XeSS Balanced (58%)` | `draws>=1000` | 2,737 | **20.94** | **21.37** | **17.50** | **54.17** | 47.74 | 3,153 | **`60.0–67.6` presented FPS**, `p99=19.4–21.3 ms`, **`0` late**, **`VRAM 5289/5555 MB`**, **KEPT** |
| **N15b (MVFG 3× HQ)** | `+ 10 medium GPU gfx opts` + `XeSS Quality (67%)` | `draws>=1000` | 2,474 | 19.44 | 20.14 | 12.23 | 28.69 | 51.43 | 3,576 | `40.0` presented FPS, `VRAM 5701/5670 MB` (**OVER**) — **reverted** |
| **N16 (MVFG 3× Q)** | Clean `settings.ini` + `XeSS Quality (67%)` + `DSTORAGE=4/SPIN=20` | `draws>=1000` | 2,355 | 18.08 | 17.83 | 13.00 | 83.68 | 55.30 | 3,597 | `42.9–44.1` presented FPS, `VRAM 5610/5596 MB` (**OVER**) — proves `XeSS Quality` breaks 8 GB budget |
| **N17 (MVFG 3× tune)** | `XeSS Balanced` + `DSTORAGE=4` + `SPIN=20` + `SHARPENING=0.4` | `draws>=1000` | 2,412 | 21.27 | 22.23 | 13.16 | 55.96 | 47.00 | 2,488 | `46.3` presented FPS (`4.5 s` hitch, `VRAM 5814/5609 MB`) — **discarded** |
| **N18a (MVFG 3× FSR Q+HQ)** | `FSR 3.1 Quality (67%)` + `CAS 0.4` + 11 HQ/VRAM opts | `draws>=1000` | 2,737 | 23.62 | 22.43 | 11.64 | 64.77 | 42.34 | 1,380 | `47.1–53.5` presented FPS, `VRAM 6163/5582 MB` (**OVER**) — **discarded** |
| **N18b (MVFG 3× XeSS Q+HQ)** | `XeSS Quality (67%)` + 11 HQ/VRAM opts | `draws>=1000` | 1,731 | 14.53 | 14.39 | 9.88 | 26.71 | 68.80 | 2,151 | `40.8–44.4` presented FPS, `VRAM 5952/5252 MB` (**OVER**) — **discarded** |
| **N18c (15m free-roam)** | `FSR 3.1 Balanced (58%)` + `CAS 0.4` + `pom=high`, `vignette=off`, `film_grain=off` | `draws>=1000` | **15,050** | 18.83 | 18.67 | 13.24 | **73.86** | 53.10 | 3,417 | 15m stable (`0` errors!), `49.2–53.3` presented FPS, `VRAM 5836/5539 MB` (**OVER**), `12.51 µs/draw` — reverted to `XeSS Balanced`, kept `vignette=off`/`film_grain=off` |
| **N19 (15m profile, FG off)** | `v0.3.1` + `LARP_SAMPLE=120,20` + `LARP_RECORD_TIMES=1` | `draws>=1000` | 16,598 | 18.64 | 18.56 | 12.88 | 64.60 | 53.64 | 3,437 | Found **`State::heap_buffers` = 18.38 ms/f** (`Picks::by_watch` O(80k) scan!); draw-matched `19.52` FPS |
| **N20 (15m BTreeMap, FG off)** | **`+ Picks::by_watch` O(log N + K) `BTreeMap`** + `large_watches` (`LARP_RECORD_TIMES=1`) | `draws>=1000` | **18,681** | **22.89 (+22.8%)** | **24.81 (+33.7%)** | **13.89** | **66.84** | **43.68 (-10 ms)** | 3,202 | Draw-matched **`24.03` FPS (-9.63 ms!)**, `VRAM 5725/5731 MB`, **`0` errors!** |
| **N21 (25m soak, FG off)** | `v0.4.0` clean (no `LARP_RECORD_TIMES`, `LARP_SAMPLE` off) | `draws>=1000` | **27,817** | 20.17 | 20.12 | 12.39 | **93.11** | 49.57 | 3,728 | 1,513 s stable (`0` errors!), `card_wait=0.00 ms`, `VRAM 6139/5761 MB` (long-session VRAM growth > budget) |

### Draw-Matched Comparison (`2,400 ≤ draws ≤ 3,000`)

| Run | `n` | `sub_busiest_ms` | `µs / draw` | `preparing_ms` | `draws` | Real FPS |
|---|---:|---:|---:|---:|---:|---:|
| **N10b** | 69 | 26.38 ms | 9.79 µs | 3.99 ms | 2,694 | 27.87 |
| **N12** | 1,095 | 23.55 ms | 9.03 µs | 3.17 ms | 2,607 | **29.02** |
| **N13** | 941 | **22.20 ms** | 8.14 µs (-16.9%) | 2.84 ms | 2,727 | 28.99 |
| **N14b** | 737 | 22.78 ms | **7.99 µs (-18.4%)** | **2.81 ms** | 2,850 | 28.39 |

## Current Bottleneck

Across all `Larp-Navi` runs, `card_wait_ms = 0.00 ms` and `present_ms ≈ 0.23–0.45 ms` (FG off). Performance is **100% CPU-bound** on the 6-core Ryzen 5 5600X inside command-list draw recording (`sub_busiest_ms` reduced from `~28–30 ms` down to **`22.2–22.8 ms`** at 2,700–2,850 draws; **`7.99 µs/draw`**).

## Code Changes in `420port` (`v0.3.1-rx5700-navi`)

- **`crates/larp-gpu/src/draw.rs`:**
  - `State::stage_lists`: replaced per-call heap allocations for `viewed` and `kinds` with `thread_local!` scratch `Vec` buffers, and deferred `live.begin()`/`seen.begin()`/`Counts` until the first view-heap table.
  - `State::stand` / `bytes_word` / `list_entry`: eliminated duplicate `staged_record(handle)` lookup per table entry.
  - `Retaken` & `half_twins`: replaced O(N×M) linear scans with O(1) `next_bytes` cursor and `built.at` index lookup.
  - All 4 `PendingMeshDraw` construction sites use `crate::mesh_emu::borrow_com` (guarded by `list.keep`).
- **`crates/larp-gpu/src/mesh_emu.rs` (`flush_batch`):**
  - Switched `sort_by_key` → `sort_unstable_by_key` (in-place, zero heap allocation).
  - Added `(base, map)` root-call delta caching for compute and graphics passes (invalidated on root signature change).
  - Wrapped `PendingMeshDraw`'s 4 COM handles in `ManuallyDrop` via `borrow_com` (zero `AddRef`/`Release` per draw).
- **Build:** `RUSTFLAGS="-C target-cpu=znver3"`, release profile (`lto = "fat"`).

## Verified NO-GOs

- `LARP_OPUS_SILENT=1` (silencing `opus-pure` decoder): **NO-GO** — 0 FPS gain, `cpu_ms` increased `245 → 271 ms` and 1% low regressed `19.25 → 14.57`. Reverted cleanly so full audio stays enabled.
- `LARP_SKIP_SHADOW_MESH=keep=2` / `LARP_SKIP_SHADOW_VS=keep=2`: discarded (25.00 vs 25.66 FPS; keep `keep=3`).
- `LARP_FRAME_GENERATOR=mvfg` + `6x` for real-FPS targets: **-26.6% real FPS** (`25.32 → 18.58`). Keep off by default.
- `object_detail_distance=0.25` + `damage_models_enabled=off` without `LARP_DYN_LOD`: scored lower avg/med/max and higher VRAM than N10b (`25.54` vs `26.41` avg).

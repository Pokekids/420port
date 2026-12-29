# 420port — Xbox Series Direct3D 12 Compatibility & Runtime Layer (AMD RDNA 1 / RX 5700 & Zen 3)

[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-blue.svg)](LICENSE)
[![Target GPU: AMD RDNA 1 (RX 5000)](https://img.shields.io/badge/GPU-AMD%20RDNA%201%20(RX%205700%208GB)-red.svg)](#target-hardware--goals)
[![Target CPU: AMD Zen 3 (6C/12T)](https://img.shields.io/badge/CPU-Ryzen%205%205600X%20(znver3)-orange.svg)](#target-hardware--goals)
[![Current Milestone: v0.7.0-rx5700-rc4](https://img.shields.io/badge/release-v0.7.0--rx5700--rc4-brightgreen.svg)](https://github.com/Pokekids/420port/releases)

**420port** (maintained by Dennjo / Pokekids) is an independent, performance-engineered **Xbox Series → Windows Direct3D 12 compatibility and runtime layer** specifically tuned for **AMD Radeon RX 5000 (RDNA 1, 8 GB GDDR6, no hardware mesh shaders, no hardware ray tracing)** and **6-core Zen 3 CPUs (Ryzen 5 5600X)**.

Built on the GPL-3.0 open-source foundations of **LarpCity**, **Larp-Navi**, **LumeGX-RDNA1**, and **Coroq**, 420port extends the runtime with custom data-structure overhauls, 8 GB VRAM management, lock-free recording paths, native AVX2 audio decoding, DirectStorage inflate caching, async DSP, and live in-game tuning (`F9` / `F10`).

> **Legal Notice / Rechtlicher Hinweis:**  
> This repository contains **source code, shaders, scripts, and hardware profiles only**.  
> **No proprietary game files, savegames, console keys, or third-party proprietary DLLs are included.** Users must supply their own legally obtained title files and runtime dependencies.

---

## Target Hardware & Goals / Zielhardware & Fokus

| Component | Reference Hardware | Focus |
|---|---|---|
| **GPU** | AMD Radeon RX 5700 (Navi 10, RDNA 1, 8 GB GDDR6, non-ReBAR 256 MB BAR) | True `1920×1080` Native `1.0×` rendering, 8 GB VRAM budget stability, zero GPU hangs (`0x887A0006` / `0x80004005`) |
| **CPU** | AMD Ryzen 5 5600X (6C / 12T, Zen 3, AVX2, AES-NI) | `-C target-cpu=znver3`, `CGU=1` Fat LTO, lock-free draw recording, 6-core DirectStorage FIFO, AVX2 audio |
| **OS / API** | Windows 11 64-bit, Direct3D 12 (Agility SDK) | Native 1080p (Profile B) and optional Frame Generation (Profile D, strictly separated) |

---

## Highlights in `v0.7.0-rx5700-rc4` (Milestone 7 — Stability Fix + `6ad266c`)

### 1. Critical RX 5700 Crash Fix (`0x887A0006` Binary Bisect)
- **Root Cause Isolated:** Binary bisect proved the `v0.6.0-rx5700-rc3` `0x887A0006` freed-memory page fault (`compute 95988cc1e16f1d89`) originated from the bulk `larp-shader v17.4` port (`1030443`).
- **Fix Applied:** Restored the proven **RC1 (`1521152`) `crates/larp-shader`** (keeping `mesh_group_uniform`, in-quad DPP fold, and RDNA 1 PBR hoists) while retaining the **entire RC2 + RC3 GPU/HLE stack**.
- **Result:** **`0x887A0006=0`, `0x80004005=0`, `device_removed=0`, `panic=0`** across `smoke-bisect-rc1shader` (60s), `smoke-rc4-ready` (60s), and the 15.7-minute character-switch gameplay test.

### 2. New in `v0.7.0-rx5700-rc4` (`Larp-Navi 6ad266c`, GPL-3.0)
- **Single-Codegen-Unit Release + `mimalloc` (`CGU=1`):** Tighter cross-module optimization and lower allocation overhead (`larp.exe` shrunk to `21.12 MB`).
- **DirectStorage Plain-Zlib `inflate_cache` (`LARP_INFLATE_CACHE_MB=512`):** Caches recently decompressed plain-zlib blocks to eliminate redundant decompression during camera turns and driving.
- **Async DSP Convolution Queue:** Moves heavy convolution work off the synchronous title thread with safe drain on deactivate (`15/15` unit tests passing).
- **Retained Fix:** `mesh_pool_allowed` kept available in non-test builds (`mesh_emu.rs:2128`, `13/13` unit tests passing).

### 3. Retained RC2 + RC3 Visual, GPU, VRAM & Audio Stack
- **Visual Quality:** LumeGX-RDNA1 deferred PBR replacement shaders (`tl_pbr_light.hlsli`, `tl_pbr_light_spot.hlsli`, terrain glints), `LARP_WATER_REFLECTIONS=1`, `LARP_SKIN_LIST_BOUND=1`, auto-exposure histogram barrier, and watch self-read fault deadlock guard.
- **Data Structures & 8 GB VRAM:** 1-Pass Depth+Stencil Twins (`SV_Depth` + `SV_StencilRef`, `card_clock` gated on `LARP_CARD_TIMES`), 4 KiB Hardware AES-NI Page-Hash Sparse Copy (`Staging::give_back`), automatic local VRAM reservation (`LARP_VRAM_RESERVE=auto`), 32 MiB committed-resource recycle cache, async mip compaction, `LARP_TABLE_ONE_PASS=1`, `BTreeMap` `Picks::by_watch`, 2-slot per-list `indirect_cache`, and safe RT packer/heap pooling (`LARP_POOL_HANDOVER=2`).
- **6-Core CPU, Storage, Audio & UI:** `LARP_DSTORAGE_FIFO=1` (urgent FIFO on `<= 12` logical threads), native `xiph/opus` v1.5.2 AVX2 `opus.dll` (`LARP_OPUS_BACKEND=native`, BSD-3-Clause, automatic `opus-pure` fallback), AVX2 `f64` XMA IMDCT (`LARP_XMA_SIMD=1`), `F9` performance overlay (`LARP_PERF_OVERLAY=mini`), and `F10` live tuning menu (`10%–150%` population sliders).

---

## Verified Milestone Progression (Native 1080p Gameplay on RX 5700 + Ryzen 5 5600X)

| Milestone | Render Mode & Population | Avg FPS | Median FPS | Draw-Matched | 1% Low | `>50 ms` | VRAM Peak (`over_budget`) | Shared Peak | Crashes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **Baseline (`cd93202`)** | 1080p XeSS 58%, `0.10/0.15` | 23.58 | 24.23 | — | 11.13 | 13.4% | 6,222 MiB (`0`) | 810 MiB | 0 |
| **M1 (`06d5536`)** | **1080p Native 1.0×**, `0.10/0.15` | 26.37 | 25.74 | 25.73 | 12.51 | — | 6,092 MiB (`0`) | 930 MiB | 0 |
| **M2 Safe (`c5fcfc7`)** | **1080p Native 1.0×**, `0.10/0.15` | 28.24 | 28.60 | **30.38** | **14.00** | **1.0%** | **6,034 MiB** (`0`) | **535 MiB** | 0 |
| **M4 Safe (`b79c02c`)** | **1080p Native 1.0×**, **Full `1.0/1.0`** | 21.25 *(5k draws)* | 20.76 | 24.26 | 7.86 | 42.4% | 6,669 MiB (`14`) | 761 MiB | 0 |
| **`v0.5.0-rc1` (`1521152`)** | **1080p Native 1.0×**, **Full `1.0/1.0`** | **28.71** | **25.95** | **27.36** | **12.91** | **4.3%** | **6,252 MiB (`0`)** | **728 MiB** | **0** |
| **`v0.6.0-rc3` (`5abd9f1`)** | **1080p Native 1.0×**, **Full `1.0/1.0`** | *Superseded* | — | — | — | — | — | — | `0x887A0006` |
| **`v0.7.0-rc4` Smoke (60s)** | **1080p Native 1.0×**, **Full `1.0/1.0`** | **24.07** | **24.57** | **25.01** | 10.11 | **2.5%** | **5,740 MiB (`0`)** | **458 MiB** | **0** |
| **`v0.7.0-rc4` 15.7m Auto*** | **1080p Native 1.0×**, **Full `1.0/1.0`** | **20.10** *(4.8k draws)* | **21.23** | **22.14** | 4.69 | 38.4% | **6,262 MiB** (`94`) | **717 MiB** | **0** |

*\*`auto30m` character-switch run was intentionally stopped at `943 s` (15.7 min, `17,744` frames, `937 s` measured) on user request — clean stop, `0x887A0006=0`, `0x80004005=0`, `device_removed=0`, `panic=0`.*

---

## Quick Start / Verwendung

### Option A: AmericasLauncher (`Custom Runner`)
This repository is **AmericasLauncher-ready** (`Cargo.toml` at repository root on `main` and `perf/rx5700`):
1. Open AmericasLauncher → **Custom Runner** → set Repository URL to `https://github.com/Pokekids/420port`.
2. Click **Update Source** and **Setup / Build**.

### Option B: Standalone Build & Launch (PowerShell / Windows 11)
Requires Rust toolchain `1.98.1` (pinned in `rust-toolchain.toml`) and MSVC Build Tools:
```powershell
$env:RUSTFLAGS = "-C target-cpu=znver3"
$env:LARP_BUILD = "420port-rx5700-rc4"
cargo build --locked --release -p larp
```
Use [PLAY_420PORT.cmd](PLAY_420PORT.cmd) or [scripts/start_420port.ps1](scripts/start_420port.ps1) with [profiles/rx5700-5600x/native-1080p-profile-b-rc4.env](profiles/rx5700-5600x/native-1080p-profile-b-rc4.env):
```powershell
.\scripts\start_420port.ps1 -LauncherDir ".\runtime\420port-rx5700-rc4" -GameExe "<PATH_TO_TITLE_EXE>" -FrameGen off
```

---

## Verified NO-GOs on 8 GB RX 5700 (Keep Disabled)
- `larp-shader v17.4` bulk port (`1030443`) — caused `0x887A0006` freed-memory page fault on RX 5700 in `v0.6.0-rx5700-rc3` (resolved in `v0.7.0-rx5700-rc4` by restoring `1521152`).
- `LARP_POOL_HANDOVER=1` — triggers `0x887A0006` HTILE/DCC device hang after ~32 s (always use **`LARP_POOL_HANDOVER=2`**).
- `LARP_CASCADE_TURNS=1` — causes a dark rectangular cascade shadow box around the player (keep **`LARP_CASCADE_TURNS=0`**).
- `LARP_ARENA_DECOMMIT=1` / `LARP_PAGES_ON_MAP=1` — causes `+628 MiB` VRAM oversubscription & `2×` `preparing_ms` on 8 GB cards (reverted in code).
- `LARP_TWIN_AWAY=1` — unstable on RX 5700 series.

---

## License & Credits

- **420port** is licensed under **GNU General Public License v3.0 or later (`GPL-3.0-or-later`)** — see [LICENSE](LICENSE).
- Built upon and incorporating GPL-3.0 contributions from **LarpCity**, **Larp-Navi** (`kazin1898`), **LumeGX-RDNA1** (`gabztoo` / `SonicRaT` / `Ticklect`), and **Coroq**.
- Optional native `opus.dll` decoder is built from **xiph/opus v1.5.2** under the **BSD-3-Clause** license (`OPUS_LICENSE.txt`).

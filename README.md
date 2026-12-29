# 420port — Xbox Series Direct3D 12 Compatibility & Runtime Layer (AMD RDNA 1 / RX 5700 & Zen 3)

[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-blue.svg)](LICENSE)
[![Target GPU: AMD RDNA 1 (RX 5000)](https://img.shields.io/badge/GPU-AMD%20RDNA%201%20(RX%205700%208GB)-red.svg)](#target-hardware--goals)
[![Target CPU: AMD Zen 3 (6C/12T)](https://img.shields.io/badge/CPU-Ryzen%205%205600X%20(znver3)-orange.svg)](#target-hardware--goals)
[![Current Milestone: v0.6.0-rx5700-rc3](https://img.shields.io/badge/release-v0.6.0--rx5700--rc3-brightgreen.svg)](https://github.com/Pokekids/420port/releases)

**420port** (maintained by Dennjo / Pokekids) is an independent, performance-engineered **Xbox Series → Windows Direct3D 12 compatibility and runtime layer** specifically tuned for **AMD Radeon RX 5000 (RDNA 1, 8 GB GDDR6, no hardware mesh shaders, no hardware ray tracing)** and **6-core Zen 3 CPUs (Ryzen 5 5600X)**.

Built on the GPL-3.0 open-source foundations of **LarpCity**, **Larp-Navi**, **LumeGX-RDNA1**, and **Coroq**, 420port extends the runtime with custom data-structure overhauls, RDNA 1 shader-compiler breakthroughs, 8 GB VRAM management, lock-free recording paths, native AVX2 audio decoding, and live in-game tuning (`F9` / `F10`).

> **Legal Notice / Rechtlicher Hinweis:**  
> This repository contains **source code, shaders, scripts, and hardware profiles only**.  
> **No proprietary game files, savegames, consoles keys, or third-party proprietary DLLs are included.** Users must supply their own legally obtained title files and runtime dependencies.

---

## Target Hardware & Goals / Zielhardware & Fokus

| Component | Reference Hardware | Focus |
|---|---|---|
| **GPU** | AMD Radeon RX 5700 (Navi 10, RDNA 1, 8 GB GDDR6, non-ReBAR 256 MB BAR) | True `1920×1080` Native `1.0×` rendering, 8 GB VRAM budget stability, zero GPU hangs (`0x887A0006` / `0x80004005`) |
| **CPU** | AMD Ryzen 5 5600X (6C / 12T, Zen 3, AVX2, AES-NI) | `-C target-cpu=znver3`, lock-free draw recording, 6-core DirectStorage FIFO, AVX2 audio |
| **OS / API** | Windows 11 64-bit, Direct3D 12 (Agility SDK) | Native 1080p (Profile B) and optional Frame Generation (Profile D, strictly separated) |

---

## Highlights in `v0.6.0-rx5700-rc3` (Milestone 6)

### 1. Visual Quality & Rendering Correctness
- **9 LumeGX-RDNA1 Deferred PBR Replacement Shaders (`60aa3af5` Terrain Glints):** Full terrain glint lighting + `tcl.GetDimensions` clustered light cell clamp + RDNA 1 ALU hoists (`tl_pbr_light.hlsli`, `tl_pbr_light_spot.hlsli`, `tl_pbr_lighting.hlsli`).
- **Outdoor Water Sky Reflections without Ray Tracing (`LARP_WATER_REFLECTIONS=1`):** Preserves `CS_RayMiss` sky cubemap reflections on open water (`RootConstant(2, 0) == 2`) while keeping indoor reflections properly bounded.
- **RX 5000 Skin SSS & Distant Window Glow Indirect Clamp (`LARP_SKIN_LIST_BOUND=1`):** Protects subsurface skin lighting, distant window glow, and depth-of-field tile dispatches from corrupted indirect argument counts on RDNA 1.
- **Auto-Exposure Histogram Barrier & Self-Fault Deadlock Guard:** Explicit compute UAV barrier (`Wait::HistogramCleared`) between histogram clear and scene histogram accumulation, plus thread self-read fault deadlock prevention in `watch.rs`.

### 2. RDNA 1 Shader Compiler Breakthroughs (`crates/larp-shader`)
- **NaN-Checked `legacy_mul` Fast Path + `SV_Position` & `FMad` Fusion:** Cuts `mat4 * vec4` shader instruction overhead by up to ~55% on RDNA 1.
- **Precise `fdiv`, Hardware `Ubfe`/`Ibfe`, Native `IMin`/`IMax`/`UMin`/`UMax` & 3-op FMA `norm_quotient`:** Lower VGPR pressure and higher wave occupancy across the RX 5700's 36 CUs.
- **Group-Uniform `mesh_fast` Pipeline Unlock (`mesh_group_uniform`):** Unlocks safe `nopipe` mesh shaders onto the fast compacted vertex-shader emulation path (`LARP_MESH_FAST=1`, `LARP_MESH_FAST_AMD=1`).
- **SRV Wave-Uniform Folding, SGPR-Capped Loop SRV Hoisting & RDNA 1 `WaveSize(32)` Compute Hints.**

### 3. Data Structures, Lock-Free Hot Paths & 8 GB VRAM Management
- **1-Pass Depth+Stencil Twins (`SV_Depth` + `SV_StencilRef`):** Writes both depth and stencil planes in a single pixel-shader draw pass on hardware supporting `PSSpecifiedStencilRefSupported` (native on RX 5700), eliminating 2 buffer copies and 3 barriers per full twin writeback; `card_clock` gated on `LARP_CARD_TIMES`.
- **4 KiB Hardware AES-NI Page-Hash Sparse Copy (`shadow.rs` + `Staging::give_back`):** Hashes 4 KiB `bufobj` pages via `_mm_aesenc_si128` (~15 ns/page) and stages only dirty pages, preventing Ryzen 5 5600X L3 cache thrashing and wasted PCIe upload bandwidth.
- **Automatic Local VRAM Reservation (`LARP_VRAM_RESERVE=auto`):** Uses `IDXGIAdapter3::SetVideoMemoryReservation` on `< 10 GiB` GPUs to keep local GDDR6 reserved for the process under WDDM.
- **32 MiB Committed-Resource Recycle Cache (`pager.rs`) & Async Mip Compaction Worker (`mips/maintenance.rs`).**
- **16 KiB `u64` Dynamic Bitset, Layout Cache & `view_entry`/`root_uav` Batching (`descriptor*`, `tablefill.rs`) + `LARP_TABLE_ONE_PASS=1`.**
- **O(log N + K) `BTreeMap` `Picks::by_watch` Range Queries (`draw.rs`)** + **2-Slot Per-List `indirect_cache`** + **Lock-Free Per-List Draw/Dispatch Counters (`State::counts`)**.
- **Safe RT Packer & Heap Pooling:** `LARP_SMALL_POOL=1`, `LARP_SMALL_HEAPS=1`, `LARP_SPARE_HEAP=0`, `LARP_POOL_INSIST=1`, `LARP_ALIAS_OWN=1`, `LARP_POOL_HANDOVER=2` (mandatory 2-call HTILE/DCC-safe handover).

### 4. 6-Core Zen 3 CPU, DirectStorage, Audio & Live Controls
- **6-Core Urgent DirectStorage FIFO (`LARP_DSTORAGE_FIFO=1`):** Serves urgent real-time storage queues in strict submission order on CPUs with `<= 12` logical threads (Ryzen 5 5600X), cutting P95 streaming batch latency by ~24%.
- **Dual AVX2 Audio Acceleration:** Native `xiph/opus` v1.5.2 AVX2 `opus.dll` (`LARP_OPUS_BACKEND=native`, BSD-3-Clause, automatic `opus-pure` fallback) + 4-wide AVX2 `f64` XMA IMDCT butterflies (`LARP_XMA_SIMD=1`) + zero-alloc `read_frame_into` voice scratch buffer.
- **Live HUD & Tuning:** `F9` compact performance overlay (`LARP_PERF_OVERLAY=mini`, showing FPS, frametime, VRAM & Shared MiB) + `F10` live tuning menu (population sliders `10%–150%`, graphics toggles, language).

---

## Verified Milestone Progression (20–30 Min Native Gameplay on RX 5700 + Ryzen 5 5600X)

| Milestone | Render Mode & Population | Avg FPS | Median FPS | Draw-Matched | 1% Low | `>50 ms` | VRAM Peak (`over_budget`) | Shared Peak | Crashes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **Baseline (`cd93202`)** | 1080p XeSS 58%, `0.10/0.15` | 23.58 | 24.23 | — | 11.13 | 13.4% | 6,222 MiB (`0`) | 810 MiB | 0 |
| **M1 (`06d5536`)** | **1080p Native 1.0×**, `0.10/0.15` | 26.37 | 25.74 | 25.73 | 12.51 | — | 6,092 MiB (`0`) | 930 MiB | 0 |
| **M2 Safe (`c5fcfc7`)** | **1080p Native 1.0×**, `0.10/0.15` | 28.24 | 28.60 | **30.38** | **14.00** | **1.0%** | **6,034 MiB** (`0`) | **535 MiB** | 0 |
| **M4 Safe (`b79c02c`)** | **1080p Native 1.0×**, **Full `1.0/1.0`** | 21.25 *(5k draws)* | 20.76 | 24.26 | 7.86 | 42.4% | 6,669 MiB (`14`) | 761 MiB | 0 |
| **`v0.5.0-rc1` (`1521152`)** | **1080p Native 1.0×**, **Full `1.0/1.0`** | **28.71** | **25.95** | **27.36** | **12.91** | **4.3%** | **6,252 MiB (`0`)** | **728 MiB** | **0** |
| **`v0.6.0-rc3` (Current)** | **1080p Native 1.0×**, **Full `1.0/1.0`** | *Unit-tested & staged* | — | — | — | — | — | — | *Ready for test* |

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
$env:LARP_BUILD = "420port-rx5700-rc3"
cargo build --locked --release -p larp
```
Use [PLAY_420PORT.cmd](PLAY_420PORT.cmd) or [scripts/start_420port.ps1](scripts/start_420port.ps1) with [profiles/rx5700-5600x/native-1080p-profile-b-rc3.env](profiles/rx5700-5600x/native-1080p-profile-b-rc3.env):
```powershell
.\scripts\start_420port.ps1 -LauncherDir ".\runtime\420port-rx5700-rc3" -GameExe "<PATH_TO_TITLE_EXE>" -FrameGen off
```

---

## Verified NO-GOs on 8 GB RX 5700 (Keep Disabled)
- `LARP_POOL_HANDOVER=1` — triggers `0x887A0006` HTILE/DCC device hang after ~32 s (always use **`LARP_POOL_HANDOVER=2`**).
- `LARP_CASCADE_TURNS=1` — causes a dark rectangular cascade shadow box around the player (keep **`LARP_CASCADE_TURNS=0`**).
- `LARP_ARENA_DECOMMIT=1` / `LARP_PAGES_ON_MAP=1` — causes `+628 MiB` VRAM oversubscription & `2×` `preparing_ms` on 8 GB cards (reverted in code).
- `LARP_TWIN_AWAY=1` — unstable on RX 5700 series.

---

## License & Credits

- **420port** is licensed under **GNU General Public License v3.0 or later (`GPL-3.0-or-later`)** — see [LICENSE](LICENSE).
- Built upon and incorporating GPL-3.0 contributions from **LarpCity**, **Larp-Navi** (`kazin1898`), **LumeGX-RDNA1** (`gabztoo` / `SonicRaT` / `Ticklect`), and **Coroq**.
- Optional native `opus.dll` decoder is built from **xiph/opus v1.5.2** under the **BSD-3-Clause** license.

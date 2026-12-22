# 420port

**Performance-Fork einer Xbox-Series-Kompatibilitätsschicht (Direct3D 12 Runtime) auf Basis von [`bymsec/victory-rx580`](https://github.com/bymsec/victory-rx580) — gezielt weiterentwickelt für AMD Radeon RX 5700 (RDNA1) & Ryzen 5 5600X.**

> **Hinweis zur Basis:** `420port` baut auf dem Open-Source-Projekt **`victory-rx580`** (Ausgangscommit `533901a4`, Branch `perf/rx5700`) auf, geht aber darüber hinaus: Es kombiniert echte Bugfixes in der D3D12-Synchronisation, RDNA1-spezifische Shader-Anpassungen, gemessene CPU-/GPU-/VRAM-Defaults und reproduzierbare Laufzeit-Benchmarks auf dem Weg zu stabilen **30 FPS**.
>
> *Es sind **keine** Spieldateien, Savegames oder proprietären DLLs enthalten.*

---

## Was in `420port` über die Basis hinausgeht

| Bereich | Upstream (`victory-rx580`) | `420port` (Stand Runde 17) |
|---|---|---|
| **Cross-Queue Sync (Visual Parity)** | Relay-Copy ohne vollständige DAG-Fence-Sync zwischen Direct- & Copy-Queue | **Fix in `crates/victory-gpu/src/host.rs` (Runde 13):** `QUEUE_ORDER.lock()` + bidirektionale Fence-Waits → behebt Synchronisations- und Geometrie-Ausfälle vollständig |
| **Shader Replace (`shaders/replace/`)** | Standard-WaveSize | **21/21 `.compute.hlsl` mit `[WaveSize(64)]`** für RDNA1 neu kompiliert (`usable=21 refused=0`) |
| **RDNA1-Defaults (opt-out per Env)** | Konservative Defaults | Automatische RDNA1-Erkennung (`is_amd_rdna1()`): Triple-Buffering (`3`), `RELAY_COPY=1`, `CARD_REHASH_RUNS=1`, `EXACT_FENCE_WAIT=1`, `POOL_BLOCK_MB=16`, `POOL_FULLEST=1`, `LAND_COALESCE=1`, `UAV_FOLD=1`, `BUF_BARRIER_TARGETED=2`, `INDCLAMP_TARGETED=1`, `EMU_INDEXED=1`, `EMU_PACK=1`, `EMU_VS_CULL=1` |
| **UI-Ebene & Auflösung** | Standard-4K / manuell | Full-HD-Default (`1920x1080`) + sauber dokumentierter **`1280x720 + VICTORY_UI_PLANE=1`**-Pfad (`3× → 3840x2160`-UI-Ebene, korrekte Skalierung) |
| **Benchmarking & Telemetrie** | Ad-hoc | Strukturierte Runden-Dokumentation, reproduzierbare Runtime-Messungen & `VICTORY_THREAD_CPU=1`-Auswertung |

---

## Getestete Zielhardware

- **CPU:** AMD Ryzen 5 5600X (6C / 12T Zen 3, AVX2, 32 MB L3)
- **GPU:** AMD Radeon RX 5700 (RDNA1, `0x1002:0x731f`, 8 GB VRAM, Adrenalin 26.12.1)
  - `ResourceBindingTier = 3` · `WaveLaneCountMin = 32 / Max = 64` · `VRS tier = 0` · `emulate_mesh = true` · kein DXR / kein Sampler Feedback
- **RAM / OS:** 32 GB DDR4 · Windows 11 Pro

---

## Messwerte (echte 3D-Laufzeit — kein Menü)

| Runde | Konfiguration | Last (Draws/Frame) | Avg FPS | Frame Time | GPU | `preparing` | `HEAP_SYNC` |
|---|---|---|---|---|---|---|---|
| Baseline | Ausgangsstand `533901a` | — | 5–7 FPS | 143–200 ms | — | — | — |
| R13 | `1920x1080` + DAG-Sync-Fix | 5.9k–7.4k | 5.0–5.8 FPS | 171–204 ms | 95–125 ms | 66–76 ms | — |
| R15 | `1664x936` + 6 Tuning-Patches* | 3.7k–4.0k | **9.3–9.6 FPS** | **104.5–107.9 ms** | **28.7–30.1 ms** | 62.7–63.2 ms | 37.54 ms |
| R16 | `1664x936` + 7 CPU-Flags* | 5.6k–5.7k | 7.8–8.2 FPS | 121.9–128.7 ms | 53.7–57.9 ms | 62.7–65.8 ms | **29.12 ms** |
| R17 | **`1280x720` + `UI_PLANE=1`** | 6.157 | **8.6 FPS** | **115.9 ms** | 44.9 ms | **60.1 ms** | **25.01–25.69 ms** |

*\*Hinweis: `1664x936` wird von `ui_plane.rs` nicht unterstützt (UI ~2,3× zu groß). Mit `1280x720 + VICTORY_UI_PLANE=1` bleiben UI-Proportionen exakt erhalten.*

**Größter aktuell gemessener Hebel (`VICTORY_THREAD_CPU=1`, 5600X / 12T):**
- Gesamt-CPU: `733–844 ms/Frame` (53–62 % von 12 Threads — noch ~40 % Luft)
- `title` (Laufzeit-Host): `517–609 ms/Frame` (39–45 %)
- `helpers`: `132–156 ms/Frame` — davon **`wide`: `86.8–128.5 ms/Frame`**
- `submit`: `36.5–55.6 ms/Frame` · `heapSync`: `8.7–26.0 ms/Frame`

---

## Status & Roadmap (Ziel: 30 FPS)

- [x] RDNA1-Erkennung & Triple-Buffering
- [x] 21/21 `WaveSize(64)` Shader-Replace
- [x] Cross-Queue-Fence-DAG-Sync-Fix (Visual Parity PASS)
- [x] `HEAP_SYNC` von `37.54 ms` auf `25.01–25.69 ms`, `PORT_GUARD` Lock-Wait von `4.14 ms` auf `0.60 ms`
- [x] `1280x720 + VICTORY_UI_PLANE=1` (korrekte UI-Skalierung bei deutlich weniger Pixeln)
- [ ] **Runde 18:** `VICTORY_LAND_THREADS=6` (hebt Drosselung auf 3 Threads durch `VICTORY_CPU_PROFILE=1` in `crates/victory-gpu/src/land.rs` auf)
- [ ] **`wide`-Helper-Threads** (`86.8–128.5 ms/Frame`) analysieren und optimieren
- [ ] Bewährte Runde-16/17-Flags als saubere RDNA1-Defaults einbacken & Release bauen
- [ ] Weitere Iterationen gegen `preparing` / `copying back` / `title` bis **≥ 30.0 FPS**

---

## Bauen & Starten

```powershell
# Release-Build
cargo build --release -p victory
```

Beispiel-Start über PowerShell (Pfad zur eigenen Xbox-Series-Executable anpassen):

```powershell
$env:VICTORY_OUTPUT='1280x720'
$env:VICTORY_UI_PLANE='1'
$env:VICTORY_UPSCALER='6'
$env:VICTORY_EARLY_DEPTH='1'
$env:VICTORY_JOIN_COPIES='1'
$env:VICTORY_FILL_AHEAD='1'
$env:VICTORY_WINDOW_REUSE='1'
$env:VICTORY_DXCACHE_CAP_MB='0'
$env:VICTORY_TITLE_HIGHEST='-1'
$env:VICTORY_CPU_PROFILE='1'
$env:VICTORY_MAP_THREADS='1'
$env:VICTORY_TITLE_AFFINITY='0'
$env:VICTORY_PORT_JOURNAL='1'
$env:VICTORY_DENORMALS='1'
$env:VICTORY_MESH_MULTI_EI='1'
$env:VICTORY_LAND_THREADS='6'

.\target\release\victory.exe run "<PFAD_ZUR_EXECUTABLE>" --execute
```

> **Voraussetzung:** Eine kompatible DirectX-12-Agility-SDK-Runtime (`D3D12\D3D12Core.dll`) liegt lokal im Build-/Release-Verzeichnis und wird nicht über dieses Repository verteilt.

---

## Bekannte NO-GOs (nicht aktivieren)

- `VICTORY_SKIP_WC_LAND=1` (Stale-Overwrite-Risiko)
- `VICTORY_TEX_BARRIER_TARGETED=1` (Artefakte auf AMD)
- `VICTORY_PORT_DESCRIPTORS=1` / `VICTORY_INDIRECT_BATCH=2` / `VICTORY_MESH_PACKED=1`
- `VICTORY_UPSCALER=7` (FSR-Crash bei `0.5`)
- `1664x936` (kein `ui_plane.rs`-Support → zu große UI-Elemente)

---

## Credits & Lizenz

- **Basisprojekt:** [`bymsec/victory-rx580`](https://github.com/bymsec/victory-rx580)
- **Lizenz:** Entsprechend dem Upstream-Projekt (GPL-3.0-kompatibel). Alle Änderungen sind experimentell und werden fortlaufend gegen reale D3D12-Benchmarks validiert.

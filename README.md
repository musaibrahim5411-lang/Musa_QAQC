# Musa QA/QC

Offline culvert & 2D bridge QA/QC tool for Autodesk InfoWorks ICM.
Free, no activation, no cloud, no API keys — your project data never leaves your PC.

**Latest release:** [v1.8 — Download](https://github.com/musaibrahim5411-lang/Musa_QAQC/releases/tag/v1.8)
(Windows 10/11 x64. Python 3.13, numpy and rasterio are bundled in the package:
nothing else to install, no ArcGIS, no internet, no admin rights.)

---

## What it does

In minutes, Musa QA/QC reviews every culvert and 2D bridge in your ICM model
against your DEM and mesh level zones, and points you straight at what needs
attention — with a specific recommendation for each finding.

**Culverts**
- Perched / buried / blocked inverts
- Insufficient cover over soffit
- Road below soffit → overtopping
- Velocity, surcharge, reverse flow
- Mass balance between inflow and outflow
- Oscillating hydrographs (sign flips, step size)

**2D bridges**
- Freeboard under the lowest soffit
- Pond-back and opening blockage
- Upstream vs downstream opening match
- Pressure flow and overtopping
- Missing face detection

**Output** — one interactive HTML report:
- Summary table in the ICM grid style (invert levels, length, shape, barrels,
  width/height in mm with Ø for circular, ground, road level, cover, max depth,
  peak Q, max velocity). The cell that caused an **Issue** is shaded yellow —
  hover it for the reason.
- Overview map, every structure colored by its issue, with the 2D zone outline;
  switch between the culvert and bridge layers
- ICM-style long section + cross section per culvert
- Bridge face sections with max water level overlay
- Hydrograph per culvert
- Review per structure: decision, comment, **Resolve** button and an **Action** note;
  export the review as CSV and write it back into ICM
- Filters by level (Issue / Check / OK / Oscillation)

See [culvert-bridge-qaqc.md](culvert-bridge-qaqc.md) for the full list of
checks, how each one is calculated, and the thresholds you can adjust.

---

## Install

1. Download `Musa_QAQC_v1.8.zip` from the [latest release](https://github.com/musaibrahim5411-lang/Musa_QAQC/releases/tag/v1.8) and unzip it.
2. Double-click **`Install.bat`**. It asks two folders — press Enter to keep the default:
   - **Install folder** — default `C:\Musa_QAQC` (type `.` to keep the tool where you unzipped it)
   - **ICM export folder** — default `C:\Musa_QAQC_Export`

   It copies the tool, adds a **Musa QA-QC** shortcut to the desktop, checks itself
   (all lines should say OK) and prints the path of the ICM script to add.
3. In ICM, add `<install folder>\ICM\export_culvert_qa_inputs.rb` as a **User Action**
   (and `import_culvert_qa_status.rb` if you want the review back in ICM).

Install anywhere: the ICM script finds the tool and the export folder on its own,
and uses `ICMExchange.exe` from the ICM you are running (any version). No paths to edit.

---

## How to use

1. **Export from ICM** — open the simulation **Results** and run the User Action.
   It writes everything the tool needs to `<export folder>\<run-name>\` and opens
   Musa QA/QC with that folder loaded.
2. **Add your DEM** — GeoTIFF or ASC, one or several (the first one with data wins).
   An `.asc` is converted once to a fast local GeoTIFF and reused.
3. **Set your thresholds** (Settings tab) and press **Run QA/QC**.
4. **Review in the browser** — the report opens automatically. Click any
   structure on the map to jump to its card. Set a reviewer name, mark each
   finding, resolve what is fixed, and export the review back into ICM.

---

## What you set

Everything the tool flags against is your choice — not hard-coded defaults.
Thresholds are saved per project.

| Setting | Default |
|---|---|
| Extend profile each side (m) | 30.0 |
| Perched end: invert above ground more than (m) | 0.10 |
| Buried end: invert below ground more than (m) | 1.00 |
| Minimum cover over soffit (m) | 0.30 |
| Road in DEM: hump over culvert at least (m) | 0.30 |
| Zone terrain range warning (m) | 5.0 |
| Maximum culvert velocity (m/s) | 5.0 |
| Bridge: freeboard under lowest soffit (m) | 0.5 |
| Bridge: wall under opening higher than (m) | 0.5 |
| Bridge: water at opening deeper than (m) with flow under (m³/s) | 0.5 / 0.05 |
| Bridge: US / DS opening difference over (m) | 0.3 |

---

## Why offline

- **Confidentiality.** Project data stays on the PC. Nothing uploaded,
  nothing logged elsewhere.
- **Deterministic.** Same inputs, same output, every run — the way
  engineering sign-off needs it.
- **No tokens, no limits.** Run on as many models, as often as you need.

---

## Repository contents

- `export_culvert_qa_inputs.rb` — ICM export script (User Action or Ruby Script window).
- `import_culvert_qa_status.rb` — writes the review status back onto the culverts in ICM.
- `culvert-bridge-qaqc.md` — every check, how it's calculated, and the threshold that controls it.
- `README.md` — this file.
- Releases — the full Windows package: engine, interface, bundled Python and libraries,
  installer and guides.

---

## Changes in 1.8

- Bundled Python 3.13 with numpy and rasterio — runs from the download alone.
- Install anywhere; the ICM script finds the tool, the export folder and ICMExchange itself.
- Hydrograph time step read from `list_gauge_timesteps` (matches `gauge_results`
  when the results multiplier is not 1).
- ICM-style summary grid with Issue cells highlighted; bridges summary in the same style.
- Resolve button and Action note per structure; 2D zone outline and culvert/bridge
  layers on the map.

Thanks to Robert Dickinson for reviewing the export script and the packaging.

---

## Feedback

Try it on your next model. If something flags that shouldn't, or misses
something that should flag, open an issue or message me on
[LinkedIn](https://www.linkedin.com/in/musa-ibrahim-7a5a76206/). That's how
the tool gets better.

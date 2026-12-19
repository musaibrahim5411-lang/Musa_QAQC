# Musa QA/QC

Offline culvert & 2D bridge QA/QC tool for Autodesk InfoWorks ICM.
Free, no activation, no cloud, no API keys — your project data never leaves your PC.

**Latest release:** [v1.0 — Download](https://github.com/musaibrahim5411-lang/Musa_QAQC/releases/tag/v1.0)
(Windows 10/11 x64. No Python required.)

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
- Overview map, every structure colored by its issue
- ICM-style long section + cross section per culvert
- Bridge face sections with max water level overlay
- Hydrograph per culvert
- A review column that goes back into ICM for the team
- Filters by level (Issue / Check / OK / Oscillation)
- Export review as CSV

See [culvert-bridge-qaqc.md](culvert-bridge-qaqc.md) for the full list of
checks, how each one is calculated, and the thresholds you can adjust.

---

## How to use

1. **Export from ICM** — open the Ruby Script window in ICM and paste
   [`export_culvert_qa_inputs.rb`](export_culvert_qa_inputs.rb). Press F5.
   It writes everything the tool needs to
   `C:\Musa_QAQC_Export\<network-name>\`.

2. **Run Musa QA/QC** — download the latest release, extract, run
   `Musa_QAQC_Free.exe`.

3. **Point and go** — click Browse, pick the exported folder, add your DEM
   (GeoTIFF or ASC — single or multiple, the tool stitches them), set your
   thresholds, hit **Run QA/QC**.

4. **Review in the browser** — the report opens automatically. Click any
   culvert on the map to jump to its card. Set a reviewer name, mark each
   finding, and export the review back into ICM.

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

- `export_culvert_qa_inputs.rb` — Ruby export script, paste into ICM's Ruby
  Script window and press F5.
- `culvert-bridge-qaqc.md` — full documentation of every check, how it's
  calculated, and the threshold that controls it.
- `README.md` — this file.
- Releases — the compiled Windows app.

---

## Feedback

Try it on your next model. If something flags that shouldn't, or misses
something that should flag, open an issue or message me on
[LinkedIn](https://www.linkedin.com/in/musa-ibrahim-7a5a76206/). That's how
the tool gets better.

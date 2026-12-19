# Musa QA/QC — Checks reference

This document describes every check Musa QA/QC performs, how it is
calculated, and which setting controls it.

All thresholds can be changed in the **Settings** tab of the tool and are
saved per project in `culvert_qa_settings.json`.

---

## Culvert checks

### Perched end (Issue)

**Finding:** the invert at one end of the culvert sits **above** the ground
sampled from the DEM by more than the perched threshold.

**Calculation:** `invert − DEM ground at (x,y) of the end node > perched`

**Threshold:** `Perched end: invert above ground more than (m)` — default `0.10`.

**Why it matters:** the outlet is hanging above ground, water drops from the
culvert into open space. Scour, erosion, or simply bad geometry.

**Recommendation:** lower the invert to the natural bed, or add a drop structure.

---

### Buried end (Issue)

**Finding:** the invert at one end sits **below** the DEM ground by more
than the buried threshold.

**Calculation:** `DEM ground − invert > buried`

**Threshold:** `Buried end: invert below ground more than (m)` — default `1.00`.

**Why it matters:** the culvert end is buried in the terrain; flow can't
enter / leave freely. Often a modelling error.

**Recommendation:** move the node to natural ground or confirm the fill is
intended (then add a mesh level zone to represent it).

---

### Cover over soffit (Issue)

**Finding:** the ground above the soffit along the culvert alignment is less
than the minimum required cover.

**Calculation:** cover is sampled from the DEM along the culvert's point
array at multiple stations. The minimum cover along the length is compared
against the threshold.

**Threshold:** `Minimum cover over soffit (m)` — default `0.30`.

**Why it matters:** not enough cover over the top of the culvert can mean
exposed structure under loading.

**Recommendation:** raise the road / fill, or lower the culvert invert.

---

### Road / overtopping (Issue)

**Finding:** the road (from the mesh level zone, or sampled hump in the DEM
above the culvert) is below the soffit, or the max water level exceeds the
road level.

**Calculation:**
- Road level = mesh level zone level where the culvert passes under it, or
  the maximum DEM level in a window around the centre of the culvert that
  satisfies `hump ≥ hump threshold`.
- Overtopping if `max water level at upstream node > road level`.

**Thresholds:**
- `Road in DEM: hump over culvert at least (m)` — default `0.30`.
- Overtopping uses the computed road level directly (no extra threshold).

**Why it matters:** the road fails at this event — a serious finding.

**Recommendation:** increase the culvert capacity (size / barrels), raise
the road, or report overtopping for this event.

---

### Velocity (Issue)

**Finding:** the maximum culvert velocity exceeds the threshold.

**Calculation:** `max(max_us_vel, max_ds_vel) > velocity threshold`.

**Threshold:** `Maximum culvert velocity (m/s)` — default `5.0`.

**Why it matters:** scour at the outlet, erosion downstream.

**Recommendation:** add scour protection, upsize the culvert, or flatten the
slope if geometry allows.

---

### Surcharge (Check)

**Finding:** the maximum water depth inside the culvert exceeds the barrel
height.

**Calculation:** `max(max_us_depth, max_ds_depth) > height`.

**Why it matters:** the culvert runs full under pressure — may be fine if
the road is not overtopped, or may indicate undersizing.

**Recommendation:** check capacity (larger size or extra barrel), or accept
the surcharge if overtopping is not an issue.

---

### Reverse flow (Check)

**Finding:** negative minimum flow at the upstream end of the culvert.

**Calculation:** `min_us_flow < 0`.

**Why it matters:** flow reverses at the upstream side — usually a
tailwater or boundary issue.

**Recommendation:** check tailwater / backwater conditions and the
placement of the 2D line connect.

---

### Oscillation (Check)

**Finding:** the hydrograph oscillates — frequent sign flips with large
step-to-step jumps.

**Calculation:**
- Count sign changes in the hydrograph.
- Measure the largest single-step jump.
- Flag if `swings > N and largest jump > jump threshold`.

**Why it matters:** numerical instability, not real hydraulics. Usually
caused by too-coarse timestep, short 2D line connects, or bad headloss
settings.

**Recommendation:** reduce the timestep, lengthen the 2D line connects, or
check headloss settings.

---

### Mesh level zone warning (Check)

**Finding:** the terrain (DEM) under a mesh level zone polygon varies by
more than the allowed range.

**Calculation:** `max DEM − min DEM under polygon > zone range warning`.

**Why it matters:** a single fixed level may not represent the true ground
well — the zone may be too large.

**Recommendation:** split the zone or use a "Specify" zone with vertex
levels.

---

### Outside DEM / no cover in DEM (Check)

**Finding:** the culvert end is outside the DEM coverage, or the DEM is
missing above the culvert.

**Why it matters:** we can't verify perched / buried / cover without ground
data.

**Recommendation:** extend the DEM or add a clipped tile covering the
culvert area.

---

## 2D bridge checks

### Only one face modelled (Check)

**Finding:** one bridge has only a US or only a DS face modelled.

**Why it matters:** flow through the opening cannot be computed correctly
with one face only.

**Recommendation:** add the matching face so US and DS are both present.

---

### US / DS opening mismatch (Check)

**Finding:** the US and DS openings at the same bridge have different bed
levels or heights by more than the tolerance.

**Threshold:** `Bridge: US / DS opening difference over (m)` — default `0.3`.

**Recommendation:** make the two faces describe the same opening (bed and
height).

---

### Wall under the opening (Check)

**Finding:** the base of the linear structure wall sits above the bed of
the opening by more than the threshold — effectively a raised floor
blocking flow.

**Threshold:** `Bridge: wall under the opening higher than (m)` — default `0.5`.

**Recommendation:** confirm the raised floor is intended (e.g. mesh level
zone raises the ground); if not, lower Z so water can pass under.

---

### Freeboard under the soffit (Check)

**Finding:** the max water level comes within the freeboard threshold of
the lowest soffit.

**Calculation:** `lowest soffit − max water level < freeboard`.

**Threshold:** `Bridge: freeboard under the lowest soffit at least (m)` —
default `0.5`.

**Recommendation:** increase the opening height, raise the deck, or verify
the levels.

---

### Pressure flow (Check)

**Finding:** the max water level exceeds the soffit — flow passes under
pressure.

**Recommendation:** check the opening height and the deck level, consider a
larger opening.

---

### Overtopping (Issue)

**Finding:** the max water level exceeds the deck level.

**Recommendation:** increase the opening, raise the deck, or report
overtopping for this event.

---

### Pond-back (Check)

**Finding:** the water stands at the bridge but almost no flow passes it.

**Calculation:** `max water depth at opening > pond threshold` AND
`max flow at opening < flow threshold`.

**Thresholds:**
- `Bridge: water at the opening deeper than (m)` — default `0.5`.
- `... with max flow under (m³/s)` — default `0.05`.

**Recommendation:** check that the opening sits on the wadi bed, the line
position over the channel, and the 2D bridge / linear structure settings.

---

### No 2D max results (Check)

**Finding:** no 2D max results were found along the bridge line.

**Recommendation:** export the 2D max results with the bridges export (the
Ruby script offers to do this via ICMExchange).

---

## Hydrograph oscillation (what counts as a swing)

The tool counts a swing whenever the hydrograph changes sign (crosses zero
or reverses direction between two consecutive steps). The largest single
step-to-step jump is reported too. A clean, well-converged hydrograph has
near-zero swings outside the rising and falling limbs.

---

## DEM sampling

- Supported formats: GeoTIFF (`.tif`, `.tiff`) and ASCII grid (`.asc`).
- Multiple DEMs: the tool stitches them, with the first DEM in the list
  winning where they overlap.
- `.asc` files are converted once to a local tiled GeoTIFF cache
  (`%LOCALAPPDATA%\Musa_QAQC\dem_cache`) so repeated windowed reads stay
  fast (the raw `.asc` is scanned top-to-bottom for every read).

---

## Mesh level zone handling

Four types are supported, matching ICM's `level_type` field:

| `level_type` | How the ground is computed |
|---|---|
| `Level` | the fixed `level` value |
| `Specify` | the per-vertex levels in `level_sections.elevation` |
| `Raise` / `Lower` | DEM ground + `raise_by` |
| anything else | max DEM level under the polygon + `raise_by` |

---

## Files the tool reads

From the exported folder (produced by `export_culvert_qa_inputs.rb`):

| File | Contents |
|---|---|
| `culverts.csv` | id, US/DS nodes, shape, width/height, barrels, inverts, length, point array |
| `bridges.csv` | id, linear structure id, length, max/min flow, point array (X, Y, Z, opening per vertex) |
| `zones.csv` | polygon id, level type, raise, level, point array, per-vertex elevation |
| `culvert_results.csv` | max depth / flow / velocity / surcharge / WL per culvert |
| `culvert_hydrographs.csv` | IN / OUT hydrograph per culvert with timestep in seconds |
| `_2d/.../2D Zones.shp` | optional: 2D max results exported via ICMExchange, used for bridge water levels |

---

## Report structure

The report is a single self-contained HTML file. No internet connection
required to view it — all CSS, JS, and data are embedded.

Sections:

1. **Header** — filters, reviewer, export review
2. **Overview map** — every structure colored by issue level, click to jump
3. **Culvert cards** — one per culvert, with long section, cross section,
   table, findings, hydrograph
4. **Bridge cards** — one per bridge, with US and DS face sections and
   findings

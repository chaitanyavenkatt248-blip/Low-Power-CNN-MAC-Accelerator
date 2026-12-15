# Reported experimental results

Transcribed from the project report, tables 3.1, 3.6–3.10. These are not newly reproduced runs.

## INT8 directed simulation (Table 3.6)

| Rising edge (simulator units) | A | W | Expected ACC | Reported ACC hex | Reported status |
|---:|---:|---:|---:|---|---|
| 5 | 0 | 0 | 0 | 00000000 | Pass (reset) |
| 15 | 3 | 2 | 6 | 00000006 | Pass |
| 25 | -4 | 3 | -6 | FFFFFFFA | Pass |
| 35 | -2 | -5 | 4 | 00000004 | Pass |
| 45 | 0 | 7 | 4 | 00000004 | Pass |

## SKY130 synthesis

| Metric | INT8 | INT4 |
|---|---:|---:|
| Mapped cells | 610 | 327 |
| Total area (µm²) | 6616.35 | 3625.98 |
| Sequential area (µm²) | 680.65 | 680.65 |
| Combinational area (µm²) | 5935.70 | 2945.33 |
| Flip-flops | 32 | 32 |
| XOR gates | 37 | 15 |
| XNOR gates | 100 | 49 |

INT4 area reduction: 45.2%. INT8 estimated total power: 3.382 mW; internal 1.805 mW, switching 1.576 mW, leakage 0.000024 mW (rounded report values). INT4 power was not recorded.

## Software comparison

| Metric | INT8 | INT4 |
|---|---:|---:|
| Input and parameter memory (bytes) | 3067 | 1554 |
| Maximum FC error vs FP64 | 3.27204 | 77.2227 |
| Logit cosine similarity | 0.999947 | 0.966297 |
| Predicted class | 3 | 5 |
| Matches FP64 | Yes | No |

The untrained CNN uses random input; these are not dataset accuracy results. The INT8/INT4 software arithmetic is fake-quantised.

The report contains GTKWave and KLayout screenshots (figures 3.8 and 3.9). Original waveform, GDS, timing closure and physical verification reports are not available in this repository.

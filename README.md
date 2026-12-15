# Low-Power DSP MAC Acceleration for CNN Applications

**Academic project (2026–2027)** — Faculty of Technology, University of Delhi, Department of Electronics and Communication Engineering.

**Project contributors:** Prashant Yadav and Tatineni Chaitanya Venkat.  
**Faculty guide:** Dr. Ajay Kumar Gupta.

> **Status:** This repository starter was reconstructed from the project's PDF appendix. The Verilog and testbench were cleaned up from the printed listings and have **not** been verified against the original project source files. The MATLAB listing was extracted from the PDF and likewise needs validation. This is a single-MAC study, **not** a completed precision-scalable CNN accelerator.

## Overview

This project explores how reducing operand precision affects a small CNN's numerical outputs and memory requirements, and how INT8 versus INT4 affects the synthesis cost of an individual signed multiply–accumulate (MAC) unit. The software experiment compares FP64, FP32, simulated INT8 and simulated INT4. The hardware experiment models signed MACs with a 32-bit accumulator and reports SKY130 synthesis/physical design outcomes.

## Project-reported results

| Metric | Reported result |
|---|---|
| CNN workload | 46,388 MAC operations per inference |
| INT8 memory reduction vs FP32 | 74.75% |
| INT4 memory reduction vs FP32 | 87.21% |
| INT8 MAC synthesis | 610 cells, 6,616.35 µm² |
| INT4 MAC synthesis | 327 cells, 3,625.98 µm² |
| INT4 area reduction vs INT8 | 45.2% |
| INT8 MAC estimated power | 3.382 mW |

These are **reported project results**, not measurements reproduced by the repository starter. The CNN is untrained and uses random input; predicted classes do not demonstrate real-world classification accuracy. INT8 and INT4 are *fake-quantised* in MATLAB and do not provide hardware inference benchmarks.

## Contents

- [`matlab/cnn_precision_study_from_appendix.m`](matlab/cnn_precision_study_from_appendix.m) — extracted MATLAB listing; execution not verified.
- `rtl/mac8.v` — signed 8-bit multiplier and 32-bit accumulator reference RTL.
- `testbench/tb_mac8.v` — adapted self-checking functional testbench.

- [`rtl/mac4.v`](rtl/mac4.v) — newly written INT4 reference implementation, not the original RTL.
- [Architecture diagrams](docs/architecture.md)
- [Reported simulation and synthesis results](results/reported_results.md)

**Not included:** original INT4 RTL, original synthesis scripts, original netlists, GDS, waveforms, power reports and original verification artifacts. Do not infer that missing files are available.

## Tools mentioned in project report

MATLAB Online, Icarus Verilog, GTKWave, Yosys, OpenLane/OpenROAD, SKY130, KLayout.

## Reproduce the reference Verilog test (after checking against original code)

```bash
iverilog -g2012 -s tb_mac8 -o mac8_sim rtl/mac8.v testbench/tb_mac8.v
vvp mac8_sim
# To view the generated waveform:
gtkwave mac8.vcd
```

MATLAB requires R2016b or later for local functions in scripts. Run `matlab/cnn_precision_study_from_appendix.m` only after confirming its extracted listing matches the original source.

## Academic and publishing notes

Before publishing, confirm that both project contributors have agreed to share the source and report, and review any identifiers or sensitive information in the PDF. This starter intentionally excludes the original report PDF. The further DSP-based precision-scalable MAC architecture is discussed as **future work**, not claimed as implemented.

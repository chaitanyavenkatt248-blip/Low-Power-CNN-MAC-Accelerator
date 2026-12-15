# Provenance and verification status

- `matlab/cnn_precision_study_from_appendix.m`: extracted from the PDF appendix. Typographic apostrophes were normalized to ASCII. Not run or compared with original `.m` file.
- `rtl/mac8.v`: reconstructed from printed appendix; fixed PDF typographical quotes and made product sign extension explicit. Not checked against original RTL.
- `testbench/tb_mac8.v`: adapted from the appendix to make drive/check cycle timing explicit and add hold/clear checks. Not presented as the original testbench.
- Original PDF report omitted because its front matter has contributor student ID numbers.

- `rtl/mac4.v`: newly written reference based on report architecture, not original source; not simulation tested.
- `docs/architecture.md`: redrawn diagrams based on report text.
- `results/reported_results.md`: transcribed report results, not independently reproduced.

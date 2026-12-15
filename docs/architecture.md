# Architecture

Redrawn from sections 2.5.1, 2.5.5 and 2.5.7 of the project report.

```mermaid
flowchart TD
 I["28 × 28 × 1 input"] --> C1["Conv1: 26 × 26 × 3"]
 C1 --> R1[ReLU] --> P1["Max pool: 13 × 13 × 3"]
 P1 --> C2["Conv2: 11 × 11 × 8"] --> R2[ReLU]
 R2 --> P2["Max pool: 5 × 5 × 8"] --> F["Flatten: 200"]
 F --> FC["Fully connected: 10"] --> S[Softmax]
```

```mermaid
flowchart LR
 A[Signed activation] --> M[Signed multiplier]
 W[Signed weight] --> M
 M --> E[Sign extension] --> D[32-bit adder]
 D --> Q[32-bit accumulator]
 Q --> D
 Q --> O[ACC output]
 C[Clock / reset / clear / enable] --> Q
```

The INT8 and INT4 designs are separate fixed-width MACs. Runtime precision scaling remains future work.

```mermaid
flowchart TD
 RTL[Verilog RTL] --> SIM[Icarus Verilog / GTKWave]
 SIM --> SYN[Yosys / SKY130]
 SYN --> PD[OpenLane / OpenROAD]
 PD --> GDS[GDS layout / KLayout]
```

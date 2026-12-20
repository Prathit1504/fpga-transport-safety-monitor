# FPGA Transport Safety Monitor

**ML-derived driving-safety rules implemented as synthesizable Verilog RTL on an Intel MAX 10 FPGA.**

A decision tree trained on a small synthetic driving dataset picks out three simple safety rules (hard acceleration without braking, sudden steering change, and sustained danger). Those rules are then turned into a tiny, clocked hardware monitor that flags danger on the next clock cycle and raises an emergency if the danger keeps going.

Built for the **NIT Jamshedpur "VLSI FOR ALL" Hackathon (AI/ML-Powered FPGA Design)**, December 2025.

![Simulation waveform](docs/images/simulation_waveform.png)

---

## Contents

- [How it works](#how-it-works)
- [Results](#results)
- [Repository layout](#repository-layout)
- [Quick start](#quick-start)
- [Simulation scenarios](#simulation-scenarios)
- [Screenshots](#screenshots)
- [Known limitations and next steps](#known-limitations-and-next-steps)
- [Team](#team)

---

## How it works

### 1. ML stage (Python)

`ml/generate_dataset.py` builds a 30-sample synthetic dataset (22 safe, 8 unsafe) of acceleration, steering angle and brake status, and adds three engineered features:

| Feature | Meaning |
|---|---|
| **UA** – `steer_diff` | Absolute change in steering angle from one sample to the next |
| **DD** – `danger_duration` | Number of consecutive samples in a danger condition |
| **EMA** – `accel_ema` | Exponential moving average of acceleration (analysis only) |

A depth-3 `DecisionTreeClassifier` is trained on these features (100% accuracy on the training set), and the thresholds are written out as hardware parameters:

| Rule | Condition | Hardware result |
|---|---|---|
| 1 | `accel >= 200` **and** `brake == 0` | `danger_flag` |
| 2 | `abs(steer − steer_prev) >= 30` | `danger_flag` |
| 3 | danger present for 5+ consecutive cycles | `emergency_flag` |

### 2. Hardware stage (Verilog)

`rtl/safetymonitor.v` implements the rules with:

- an 8-bit register holding the previous steering sample and a combinational absolute-difference block (UA),
- two comparators feeding the `danger_condition` OR (rules 1 and 2),
- a saturating 4-bit counter that tracks consecutive danger cycles (DD) and drives `emergency_flag` (rule 3).

```
            ┌──────────────┐   steer_diff   ┌─────────────┐
 steer ────►│ |steer - prev|├──────────────►│             │
            └──────▲───────┘                │  danger     │  danger_condition   ┌──────────────┐
                   │ steer_prev (reg)       │  rules 1|2  ├────────────────────►│ danger_flag  │──►
 accel ────────────┼───────────────────────►│             │                     │ (registered) │
 brake ────────────┼───────────────────────►│             │                     └──────────────┘
                   │                        └─────────────┘          │
                   │                                                 ▼
                   │                                   ┌─────────────────────────┐
                   │                                   │ danger_count (sat. 0..5)│──► emergency_flag
                   │                                   └─────────────────────────┘
 clk, reset (synchronous, active high) ──► all registers
```

**Ports**

| Signal | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | System clock (100 MHz target) |
| `reset` | in | 1 | Synchronous reset, active high |
| `accel` | in | 8 | Acceleration, 0–255 |
| `steer` | in | 8 | Steering angle, 0–255 |
| `brake` | in | 1 | 1 = braking |
| `danger_flag` | out | 1 | Danger detected (registered, 1-cycle latency) |
| `emergency_flag` | out | 1 | Danger sustained; rises 5 clocks after `danger_flag` in simulation |

---

## Results

All figures below come straight from the Quartus reports in [`quartus/reports/`](quartus/reports).

| Metric | Value |
|---|---|
| Tool | Intel Quartus Prime Lite 20.1.1 |
| Device | Intel **MAX 10** `10M08DAF484C8G` |
| Logic elements | **50 / 8,064 (< 1%)** |
| Registers | 14 |
| Pins | 21 / 250 |
| Memory / multipliers / PLLs | 0 / 0 / 0 |
| **Fmax** (Slow 1200 mV, 85 °C) | **196.31 MHz** |
| Fmax (Slow 1200 mV, 0 °C) | 212.95 MHz |
| Headroom at 100 MHz target | ~1.96× |
| Simulator | ModelSim – Intel FPGA Starter Edition 2020.1 (also runs on Icarus Verilog) |

ML analysis charts (`ml/output/ML_Analysis_Charts.png`):

![ML analysis](ml/output/ML_Analysis_Charts.png)

---

## Repository layout

```
fpga-transport-safety-monitor/
├── rtl/
│   └── safetymonitor.v              # Synthesizable RTL (top-level)
├── tb/
│   └── tb_safetymonitor.v           # Three-scenario testbench (dumps waveform.vcd)
├── ml/
│   ├── generate_dataset.py          # Dataset + features + decision tree + charts
│   ├── requirements.txt
│   └── output/
│       ├── safety_dataset.csv       # 30 samples with UA / DD / EMA
│       ├── ML_ANALYSIS.txt          # Extracted rules and hardware parameters
│       └── ML_Analysis_Charts.png
├── quartus/
│   ├── transportsafety.qpf          # Quartus project
│   ├── transportsafety.qsf          # Settings (MAX 10, paths point to ../rtl)
│   ├── transportsafety.sdc          # 100 MHz clock constraint
│   ├── reports/                     # Synthesis, fitter, timing, assembler, pin reports
│   └── bitstream/
│       ├── transportsafety.sof      # SRAM programming file
│       └── transportsafety.pof      # Flash programming file
├── sim/
│   ├── modelsim/run_rtl.do          # Portable ModelSim script
│   └── reference/                   # Original ModelSim transcript and VCD
├── docs/
│   ├── images/simulation_waveform.png
│   └── screenshots/                 # Quartus + ModelSim screenshots
├── Makefile                         # make sim / wave / ml / clean
├── LICENSE
└── README.md
```

---

## Quick start

### Simulate with Icarus Verilog (free, any OS)

```bash
# Ubuntu/Debian: sudo apt install iverilog gtkwave
# Windows: install Icarus Verilog from bleyer.org/icarus (includes GTKWave)
make sim          # compile + run, log in build/sim.log, waveform in build/waveform.vcd
make wave         # open the waveform in GTKWave
```

Without `make`:

```bash
mkdir build
iverilog -g2005 -o build/sim.vvp rtl/safetymonitor.v tb/tb_safetymonitor.v
cd build && vvp sim.vvp
```

### Simulate with ModelSim

```tcl
cd sim/modelsim
vsim -do run_rtl.do
```

### Build in Quartus Prime

1. Open `quartus/transportsafety.qpf` in Quartus Prime Lite 20.1 or newer (MAX 10 device support required).
2. **Processing → Start Compilation**.
3. Check *Timing Analyzer → Fmax Summary* and the fitter resource summary.
4. Program with `quartus/bitstream/transportsafety.sof` (or `.pof` for on-chip flash).
   *Note: the project has no pin assignments yet, so add pins for your board before programming real hardware.*

### Re-run the ML pipeline

```bash
pip install -r ml/requirements.txt
make ml           # or: cd ml/output && python ../generate_dataset.py
```

This regenerates `safety_dataset.csv`, `ML_ANALYSIS.txt` and `ML_Analysis_Charts.png` (output is deterministic).

---

## Simulation scenarios

The testbench runs at 100 MHz (10 ns period) for 655 ns.

| # | Scenario | Stimulus | Observed |
|---|---|---|---|
| 1 | Safe driving | accel ≈ 100–120, steer ≈ 45–55, brake on | both flags stay low |
| 2 | Unsafe acceleration | accel ≈ 210–230, steer = 50, brake off | `danger_flag` rises at 255 ns, `emergency_flag` rises at 305 ns (5 cycles later) and both stay high |
| 3 | Steering change | accel = 100, steer ramps 4 units/cycle, brake on | flags clear; one `danger_flag` pulse when steer jumps 76 → 20 (Δ = 56) |

The original ModelSim console log is in [`sim/reference/modelsim_transcript.log`](sim/reference/modelsim_transcript.log). Icarus Verilog reproduces it line for line, apart from the first two cycles around reset (see limitations).

---

## Screenshots

| | |
|---|---|
| ![Quartus compilation](docs/screenshots/02_quartus_full_compilation.png) <br> Full compilation: 0 errors | ![RTL viewer](docs/screenshots/03_rtl_viewer_schematic.png) <br> Quartus RTL Viewer |
| ![ModelSim full run](docs/screenshots/12_modelsim_full_run.png) <br> ModelSim waveform, full run | ![ModelSim objects](docs/screenshots/08_modelsim_objects_and_wave.png) <br> ModelSim objects + wave |

More in [`docs/screenshots/`](docs/screenshots).

---

## Known limitations and next steps

- **Timing constraint.** The committed reports were generated without an SDC file, so the Timing Analyzer used its default 1 GHz clock and shows negative slack. Fmax (196 MHz) is the meaningful number. `quartus/transportsafety.sdc` now constrains `clk` to 100 MHz; recompiling should give clean positive slack.
- **First sample after reset.** `steer_prev` resets to 0, so the first steering sample can look like a big jump and raise a false `danger_flag` for one cycle (visible at 15 ns in the ModelSim log). A "first sample valid" bit would fix this.
- **Testbench.** The testbench prints expected values but does not check them automatically, and the scenario-3 ramp (4 units/cycle) never crosses the 30-unit threshold by itself. Driving `reset` and inputs with blocking assignments on the clock edge also creates a race, which is why the first two cycles differ between simulators. Next step: self-checking testbench with non-blocking stimulus and a dedicated steering-jump test.
- **ML scope.** The dataset is 30 synthetic samples and accuracy is measured on the training data. The three hardware rules agree with the labels on 28 of 30 samples.
- **Unused registers.** `state` / `next_state` are declared for a future FSM but not used (synthesis removes them).
- **Ideas:** CAN bus input, parameterised thresholds, AXI4-Lite wrapper for an SoC, a richer real-world dataset.

---

## Team

- Prathit Patel
- Vansh Vaghela
- Krish Bhavsar

Government Engineering College, Gandhinagar (Gujarat Technological University)

## License

[MIT](LICENSE)

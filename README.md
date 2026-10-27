# Digital SerDes (8b/10b) — RTL to GDSII (180nm CMOS)

Full RTL-to-GDSII physical implementation of an **8b/10b Serial-to-Parallel / Parallel-to-Serial Transceiver (`serdes_top` / `serdes_chip`)** with an I/O pad ring in **180nm CMOS**, synthesized using **Cadence Encounter RTL Compiler v12.10** and placed & routed using **Cadence Encounter 13.10**.

---

## Architecture Overview

- **`serdes.v`**: Core transceiver modules including:
  - `enc8b10b_core` — 8b/10b encoder with running disparity tracking
  - 8b/10b decoder & disparity/code checker (`decode_data` / `u_chk`)
  - `par_to_ser` — Parallel-to-serial transmitter serializer
  - `ser_to_par` — Serial-to-parallel receiver deserializer
  - `tx_fsm`, `rx_fsm`, and input latching (`data_in_latch`), with loopback and sticky error reporting
- **`serdes_chip.v`**: Top-level chip wrapper instantiating `PDIDGZ` / output I/O pads (`tpz973gwc`).
- **`tb_serdes.v`**: Verilog verification testbench.

---

## Key Implementation Metrics (Observed from Signoff Reports)

| Stage / Metric | Result | Source |
| :--- | :--- | :--- |
| **Target Clock** | 100 MHz (`10.0 ns` period) | `serdes_constraints.sdc` |
| **Technology** | 180nm CMOS (`tsmc18` / `slow.lib` + `tpz973gwc` I/O) | `run.tcl`, `sm/serdes_area.rpt` |
| **Synthesis Core Cell Area** | 487 cells, `10,684 um^2` (`serdes_top`) | `sm/serdes_area.rpt` |
| **Post-Route Gate Count** | 1,062 gates (485 logic cells, `10,597.9 um^2`; 3,900 total w/ fillers) | `output_encounter/reports/40_gate_count.rpt`, `40_summary.rpt` |
| **Post-Route Setup Timing** | **WNS = +0.090 ns**, TNS = `0.000 ns`, **0 violating paths** (174 paths) | `output_encounter/timingReports/serdes_final_setup.summary` |
| **Post-Route Hold Timing** | **WNS = +0.033 ns**, TNS = `0.000 ns`, **0 violating paths** (174 paths) | `output_encounter/timingReports/serdes_final_hold_hold.summary` |
| **Design Rule Violations (DRVs)** | `0` max_cap, `0` max_tran, `0` max_fanout, `0` max_length | `output_encounter/timingReports/serdes_final_setup.summary` |
| **Total Post-Route Power** | `9.72 mW` (incl. I/O pads at `1.62 V` worst-case) | `output_encounter/reports/60_power.rpt` |

---

## Physical Layout (Encounter & GDSII)

### Full-Chip Encounter Layout with I/O Pad Ring (`serdes_chip`)
![SerDes Full Chip Encounter Layout](images/serdes_chip_encounter_layout.png)

### Zoomed Core Standard-Cell & Power Grid Routing (`serdes_chip.gds`)
![SerDes Core GDSII Layout](images/serdes_core_gds_layout.png)

---

## Repository Structure

```text
├── serdes.v                        # Core 8b/10b SerDes RTL
├── serdes_chip.v                   # Pad-ring top-level wrapper
├── tb_serdes.v                     # Testbench
├── serdes_constraints.sdc          # 100 MHz SDC constraints
├── run.tcl / run_serdes.tcl        # RTL Compiler synthesis scripts
├── run_i.tcl                       # Encounter P&R automation script
├── chip.io                         # I/O pad placement file
├── default.view / default.globals  # MMMC & Encounter globals
├── streamOut.map                   # GDSII layer mapping
├── serdes_netlist.v                # Synthesized core netlist
├── serdes_chip_netlist.v           # Synthesized chip netlist
├── sm/                             # Synthesis reports (area, power, timing, gates)
├── fv/                             # Formal verification scripts/outputs
└── output_encounter/               # Final GDSII, DEF, LEF, SPEF, SDF, PnR DB & signoff reports
    ├── serdes_chip.gds
    ├── serdes_chip.def
    ├── serdes_chip.spef
    ├── serdes_chip_postroute.sdf
    ├── reports/
    └── timingReports/
```

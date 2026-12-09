# SRAM Controller with March C- MBIST

## 1. Project Overview
A parameterized **SRAM Controller** integrated with a **March C- Memory Built-In Self-Test (MBIST)** engine (`sram_mbist_top.v`) and a behavioral fault-injection wrapper (`SA0`, `SA1`, and `0→1` Transition Faults).

## 2. Problem Statement
Embedded SRAMs occupy large silicon area and are susceptible to manufacturing defects; external ATE testing is slow and pin-limited, requiring on-chip MBIST controllers to autonomously execute deterministic March algorithms.

## 3. Architecture
- **System Memory Interface (`sys_req`, `sys_we`):** Standard synchronous SRAM read/write access when `bist_start` is inactive.
- **March C- FSM:** Executes `M0: ⇑(w0)` → `M1: ⇑(r0,w1)` → `M2: ⇑(r1,w0)` → `M3: ⇓(r0,w1)` → `M4: ⇓(r1,w0)` → `M5: ⇑(r0)` and latches `bist_fail` + `fail_addr` on any mismatch.
- **Fault Injection Wrapper:** Simulates `SA0`, `SA1`, and `0→1` Transition Faults at programmable `fault_addr` and `fault_bit`.

## 4. Block Diagram

```mermaid
flowchart LR
    SYS["System Bus (sys_req / sys_we)"] --> MUX["Controller / BIST Mux"]
    MBIST["March C- FSM (M0-M5)"] --> MUX
    MUX --> FAULT["Fault Injection Wrapper (SA0/SA1/TF)"]
    FAULT --> SRAM["Parameterized SRAM Array"]
    SRAM --> CMP["Comparator (bist_fail, fail_addr)"]
```

## 5. RTL Module Descriptions
- `rtl/sram_mbist_top.v` — SRAM controller, March C- MBIST FSM, and fault-injection wrapper (`ADDR_WIDTH=4`, `DATA_WIDTH=8`).

## 6. Design Methodology
- Explicit 12-state March C- FSM, synchronous active-low reset, and Verilator `-Wall` clean RTL.

## 7. Verification Methodology
- Self-checking testbench (`tb/sram_mbist_tb.sv`) verifying normal SRAM R/W, fault-free March C- pass, and exact `fail_addr` detection under injected faults.

## 8. Test Scenarios
- Normal SRAM write/read (`addr=5`, `0xA5`).
- Fault-free March C- pass (`bist_fail=0`).
- Injected `SA0` (`addr=7, bit=3`), `SA1` (`addr=11, bit=5`), and `0→1` Transition Fault (`addr=4, bit=2`).

## 9. Simulation Instructions

```bash
verilator --lint-only -Wall rtl/sram_mbist_top.v
iverilog -g2012 -Wall -o sim_mbist.vvp rtl/sram_mbist_top.v tb/sram_mbist_tb.sv && vvp sim_mbist.vvp
```

## 10. Actual Results
- **Verilator Lint:** 0 warnings/errors.
- **Simulation:** `ALL SRAM + MARCH C- MBIST TESTS PASSED`.
  
## Simulation Waveforms

![SRAM Controller and March C- MBIST Fault Detection Waveform](docs/waveforms/sram_mbist_march_test.png)

*Captured from genuine Icarus Verilog simulation (`sram_mbist_tb.vcd`, `2165.0–2425.0 ns` window):*
- **Fault Injection Active:** `fault_en = 1`, `fault_type = 0x0` (Stuck-At-0) injected at `fault_addr = 0x7`.
- **March C- Detection (`2345–2355 ns`):** `bist_fail` asserts high and `fail_addr[3:0]` latches `0x7`, followed by `bist_done = 1` confirming accurate fault localization.
- **Next Test Sequence (`2380 ns`):** Testbench transitions to `fault_type = 0x1` (Stuck-At-1) at `fault_addr = 0xB` and pulses `bist_start = 1`.


## 11. Known Limitations
- **Fault Models Simulated:** `SA0`, `SA1`, and `0→1` Transition Faults only. Coupling faults (`CF`), neighborhood pattern-sensitive faults (`NPSF`), and physical silicon defect coverage are **not** simulated or claimed.

## 12. Future Improvements
- Add `1→0` Transition Fault injection, coupling fault models, and BIST repair redundancy signature registers.

## 13. Tools and Versions
- **Verilator:** `5.032`
- **Icarus Verilog:** `-g2012 -Wall` (Ubuntu CI)

## 14. License
MIT — see [LICENSE](LICENSE).

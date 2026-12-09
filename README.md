# SRAM Controller with March C- MBIST

**Project 06 of the Advanced VLSI Engineering Portfolio 2027**

Parameterized **SRAM Controller** with a **March C- Built-In Self-Test (MBIST)** engine (`sram_mbist_top.v`) and a behavioral fault-injection framework.

## Fault Models Simulated vs. Not Simulated
- **Simulated:** Stuck-At-0 (`SA0`), Stuck-At-1 (`SA1`), and `0->1` Transition Fault (`TF`).
- **Not Simulated:** Coupling faults (`CF`), neighborhood pattern-sensitive faults (`NPSF`), and physical silicon defect coverage (no silicon defect claim is made).

## Running Simulation & Lint

```bash
verilator --lint-only -Wall rtl/sram_mbist_top.v
iverilog -g2012 -Wall -o sim_mbist.vvp rtl/sram_mbist_top.v tb/sram_mbist_tb.sv && vvp sim_mbist.vvp
```

## License
MIT — see [LICENSE](LICENSE).

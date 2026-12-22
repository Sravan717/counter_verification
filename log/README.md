# 4-bit Counter Verification

SystemVerilog verification of a 4-bit synchronous counter: directed and constrained-random tests, self-checking reference model, functional coverage, and mutation testing (injected DUT bugs).

## Spec and assumptions
- Ports: `clk, rst_n, clear, load, enable, din[3:0], count[3:0]`
- `rst_n`: asynchronous, active-low
- `clear`, `load`, `enable`: synchronous, active-high
- Priority: `rst_n` > `clear` > `load` > `enable`
- Up-count only; wraps 15 -> 0
- Testbench drives inputs on the falling edge

## Verification plan
| Feature | Stimulus | Check |
|---|---|---|
| Reset | Initial, mid-cycle, random pulses | Reference model|
| Hold, enable, wrap | 20-cycle enable run | Reference model |
| Load, priority | All control combinations | Reference model |
| Clear is synchronous | Glitch between clock edges | Reference model |
| Random | 200 uniform + 500 biased cycles, seed 1 | Reference model |

Checker: cycle-accurate reference model compared 1 ns after each posedge and each `rst_n` fall.

## Results (clean DUT)
- PASS, checks = 793, errors = 0
- Functional coverage 100% (ctrl, count, din, wrap, cross: 24/24 bins)
- Coverage closure: cross was at 91.7%; the report showed 2 empty bins (count = 15 with `clear`+`enable`, and with `load` alone), closed with directed steps.

## Mutation testing
Each mutant is one deliberately injected bug (`mutants/`). Killed = testbench fails.

| # | Mutant | Killed | First mismatch | Phase |
|---|---|---|---|---|
| 1 | Synchronous reset | Yes | 673 ns | Directed |
| 2 | Asynchronous clear | Yes | 616 ns | Directed |
| 3 | `load` above `clear` | Yes | 556 ns | Directed |
| 4 | `enable` above `load` | Yes | 566 ns | Directed |
| 5 | Saturate at 15 | Yes | 296 ns | Directed |
| 6 | Load of `din==15` gives 0 | Yes | 566 ns | Directed |

Notes: mutant 2 was only caught after adding the clear-glitch test. Mutant 6 was first caught only by random stimulus; the priority step now loads 15, so the directed phase catches it.

## How to run
EDA Playground, Siemens Questa 2025.2, `rtl/counter.sv` as design and `tb/tb_counter.sv` as testbench. Run options: `-voptargs=+acc=npr`, with `run.do` (`onfinish stop`, `run -all`, `coverage report -detail -cvg`, `exit`). [[playground link](https://www.edaplayground.com/x/bFcm)]

## Limitations
- Reference model mirrors the DUT's priority structure, so a shared misreading of the spec would pass.
- Reset is asserted at time 0, so `checks` may vary by +/-1 across simulators; pass/fail is unaffected.
- Fixed 4-bit; not parameterized.

## Next
Synchronous FIFO.

# Source Refactoring Validation

## Objective and baseline

Split the definitions in `src/uart_pkg.sv` by responsibility while preserving the single public package `uart_pkg`, the independent `uart_if` interface, declaration order, API, and V1 behavior. All V1 requirements and 122 acceptance cases carry over.

Local commit **`560b594`** records V1 before the split, including formal closure of milestone 4 and 122/122 passes in EDA Playground with Xcelium 25.03-s001 and UVM 1.2.

## Hierarchy before and after

```text
Before                              After
src/                                src/
├── uart_if.sv                      ├── uart_if.sv
└── uart_pkg.sv                     ├── uart_pkg.sv
                                    ├── uart_types.svh
                                    ├── uart_agent_cfg.svh
                                    ├── uart_transaction.svh
                                    ├── uart_tx_helpers.svh
                                    ├── uart_sequencer.svh
                                    ├── uart_sequences.svh
                                    ├── uart_coverage.svh
                                    ├── uart_monitor.svh
                                    ├── uart_driver.svh
                                    └── uart_agent.svh
```

`fixtures/`, `tests/`, and `examples/` retain their original sources. `docs/` includes this record and the updated manuals.

## Components and dependency order

Compile `uart_if.sv` before `uart_pkg.sv`. The package imports `uvm_pkg`, includes the UVM macros, and processes the headers in the order below.

| Order | File | Definitions and relevant dependencies |
|---|---|---|
| 1 | `uart_types.svh` | Enums, data types, constants, and tick rounding. |
| 2 | `uart_agent_cfg.svh` | Validated configuration and per-instance copy. Uses types, timing, and interface. |
| 3 | `uart_transaction.svh` | `uart_tx_item` and `uart_observation`. Uses package types. |
| 4 | `uart_tx_helpers.svh` | Transmit format, duration, and stimulus validation. Uses types and rounding. |
| 5 | `uart_sequencer.svh` | Typed sequencer, configuration snapshot, and transmit format. |
| 6 | `uart_sequences.svh` | FIXED/LIST/RANDOM sequence. Uses transactions, sequencer, and helpers. |
| 7 | `uart_coverage.svh` | Subscriber and covergroup. Consumes `uart_observation`. |
| 8 | `uart_monitor.svh` | Sampling, decoding, and checking. Uses format, timing, and coverage. |
| 9 | `uart_driver.svh` | Transmission and injection. Uses the item and transmit helpers. |
| 10 | `uart_agent.svh` | Configures, creates, and connects the preceding components. |

## Regression before and after

| Run | Cases | Original V1 | After the split |
|---|---:|---|---|
| H4 loopback | 23 | **PASS** | **PASS** |
| H4 TX/RX example | 1 | **PASS** | **PASS** |
| H1 topology | 1 | **PASS** | **PASS** |
| H1 rejections | 21 | **PASS** | **PASS** |
| H2 positive | 26 | **PASS** | **PASS** |
| H2 negative | 19 | **PASS** | **PASS** |
| H3 formats | 18 | **PASS** | **PASS** |
| H3 edge cases | 13 | **PASS** | **PASS** |
| **Total** | **122** | **122/122 PASS** | **122/122 PASS** |

Expanding the ten UART includes produced the same text as `uart_pkg.sv` at `560b594` after line-ending normalization. The UVM macro include kept its position. Git confirmed that `uart_if.sv`, fixtures, tests, and examples were identical.

On 7 December 2026, the project owner repeated the eight runs in the [Integration Manual](integration_manual.md) on EDA Playground using Xcelium 25.03-s001 and UVM CDNS-1.2. The supplied summaries confirmed batch markers and counts, with zero uncaught errors, fatals, or warnings. The catcher captured the expected nine H4 loopback warnings, 21 H1 rejection fatals, 19 H2 rejection fatals, and 14 H3 edge-case warnings. The coverage runs produced coverage files.

The `COVCGN` note concerns covergroup instance names. URL policy enforcement on Windows blocked Firefox automation, so the evidence comes from the owner's runs. The project owner approved and formally closed the refactoring on the basis of these results.

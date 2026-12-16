# Architecture Manual — UART VIP V1

## Milestone 1

**IMPLEMENTED · VALIDATED**. The `valid` case and 21 negative cases passed in Xcelium 25.03-s001.

```text
uart_agent (uvm_agent)
├── uart_agent_cfg               validated configuration copy
├── uart_monitor (uvm_monitor)   ACTIVE and PASSIVE
│   └── analysis_port <uart_observation> → agent port → subscribers
├── uart_driver <uart_tx_item>   ACTIVE only
└── uart_sequencer <uart_tx_item> ACTIVE only → driver item port
```

`uart_tx_item` and `uart_observation` extend `uvm_sequence_item`. The classes use common TLM types across all UART widths. The driver and sequencer use `uart_tx_item`. The monitor and subscribers use `uart_observation`. Stimulus retains the 64-bit unsigned four-state value. An observation stores nine four-state data bits, the effective width, timestamps, and protocol status.

## Configuration and HDL line

The environment sets `uart_agent_cfg` at the agent path under the `cfg` key. The agent copies it in `build_phase`, validates all fields before creating children, and connects ports in `connect_phase`. The copy retains the same HDL binding and isolates values from later changes to the original object. The validated mode determines the topology and the value returned by `get_is_active()`.

Enum sentinels indicate unset values. For numeric fields, all X bits indicate an omission and other unknown patterns are rejected. A null virtual interface indicates a missing connection. The VIP validates its own mode even if the environment sets the inherited UVM `is_active`.

`uart_if` connects a four-state line. The monitor modport provides read-only access and the driver modport exposes the drive signals. The interface starts released in high impedance. The HDL setup assigns a single driver per line. After validating the first item, the driver holds idle high for one bit, sends the first frame, and keeps idle high between transmissions.

## Timing representation and sampling strategy

Configuration validation uses 1 ps ticks and integer arithmetic to compute each edge and center relative to the frame origin. It rounds to the nearest tick, with ties rounded toward the later instant. It accepts a baud rate only if every center falls strictly between both edges of its cell. The driver obtains each duration by subtracting two rounded edges relative to the same origin, avoiding cumulative rounding from cell to cell.

`cfg.sampling_strategy` requires explicit `CENTER_SAMPLE`. The agent rejects `UNSET` before creating children. The internal `sample_cell` method takes one four-state sample at each absolute cell center. The decoder uses it to rebuild the frame and classify its status.

The independent driver checker verifies the full STOP duration. The monitor checks the center of each STOP.

## Milestone 2

**IMPLEMENTED · VALIDATED**. All 26 positive and 19 negative cases passed in Xcelium 25.03-s001. All 22 milestone 1 regression cases passed with the driver implemented.

`uart_tx_sequence` validates the complete plan using the format from the agent's sequencer. The sequencer reads the agent snapshot during build. The sequence prepares and sends one item at a time and retains its turn for the burst so the gap starts at the return from `finish_item`. A custom sequence can send `uart_tx_item` through the same sequencer and control its own spacing.

The driver validates each item again before driving. It checks for X/Z and validates the original 64-bit value before extracting the significant bits. It computes parity during LSB-first serialization. `PARITY_ERROR` inverts the computed parity bit. `FRAMING_ERROR` forces the last STOP low and adds a high cell before completing the item. Time-window checks prevent the plan or transmission from overflowing the `time` type.

The milestone 2 fixture compares all pin transitions against an independent level and timing trace. It detects extra edges, early transitions, and short STOP cells even when the center reads correctly. Negative cases capture the exact expected diagnostic and check that the line remains released with no transitions. See the [milestone 2 matrix](hito_2_validation.md) for both batches.

## Milestone 3

**IMPLEMENTED · VALIDATED**. The 31 monitor cases and 67 regression cases from milestones 1 and 2 passed in Xcelium 25.03-s001.

The agent passes the validated format and controls to the monitor. The monitor detects a known high-to-low transition, confirms START at half a bit, and samples data LSB first, parity where applicable, and each STOP. It records the original edge in `start_time` and the final STOP sample in `last_sample_time`. It publishes one new `uart_observation` per confirmed START, including frames with errors. It preserves X/Z in received data and zero-fills bits outside the configured width.

After confirming START, the monitor accepts the next candidate from the nominal end of the frame onward. It tracks line changes after the final center so it can accept an edge at the end of STOP and rearm on a known high after an invalid STOP. Rejected START candidates produce no observation. Unknown parity or data samples make parity indeterminate when the format includes parity. A low, X, or Z STOP sample indicates a framing error.

`uart_coverage` subscribes to the monitor port and is created under it when `cfg.coverage` is enabled. It records width, parity, STOP count, parity status, outcome, and valid data extremes per instance. It crosses the format fields and parity with its status, excluding impossible parity combinations. ACTIVE and PASSIVE retain their respective component topologies.

The milestone 3 fixture feeds the monitor from an independent HDL generator. It compares received objects and checks exact warnings and exercised bins. See the [milestone 3 record](hito_3_validation.md).

## Milestone 4

**IMPLEMENTED · VALIDATED**. Loopback, the echo example, and all 98 regression cases passed in Xcelium 25.03-s001.

Loopback connects ACTIVE and PASSIVE agents to the same line through separate interfaces. Their analysis ports feed two test subscribers. Each monitor builds its own observations. The test compares both streams and checks that the observation objects are distinct. For LIST and FIXED, it also compares each item with the original plan. The batch runs several links at once with different configurations and requires overlapping traffic.

A test auditor uses a factory override to observe the collectors within the loopback batch. It checks each collector's format, one-to-one correspondence between samples and observations at the matching public port, and zero coverage hits on the idle link.

The example uses separate lines for stimulus (`ACTIVE → DUT.rx`) and responses (`DUT.tx → PASSIVE`). The DUT and example subscribers are in `examples/`. The DUT has its own clock and reset. The example verification classes use the public VIP API.

The independent fixtures from milestones 2 and 3 remain in the regression. See the [milestone 4 record](hito_4_validation.md) for execution status.

## Source organization

`src/uart_pkg.sv` is the compilation entry point for the public package. It includes ten `.svh` files in the same `uart_pkg` scope. Types, configuration, transactions, and helpers precede their consumers. The coverage subscriber precedes the monitor. The agent is declared last and creates components according to its configured mode. Compile `src/uart_if.sv` before the package.

The [refactoring matrix](refactoring_validation.md) records the exact order and the validated V1 reference. The UVM hierarchy is the same in both revisions.

## Topology verification

The fixture provides two distinct lines. The test checks ACTIVE and PASSIVE hierarchies, HDL and TLM connections, and the effect of modifying the original configuration object after build. A synthetic observation checks analysis port forwarding. Batch mode instantiates an environment per scenario with its own configuration path and catches only the first exact match for emitter, severity, ID, and message. Rejection cases verify zero agent children. The sequencer-access case verifies PASSIVE topology before making the call. See the [milestone 1 validation record](hito_1_validation.md).

# UART VIP — V1 Specification

**Date:** 6 December 2026
**Status:** The V1 contract is approved and functionally validated. Milestones 1–4 are closed. The source refactoring was authorized as a separate phase.

**Technology:** SystemVerilog and UVM 1.2. Reference validation uses Xcelium on EDA Playground.

## 1. Objective and limits

Build a UART verification library that can generate and observe serial traffic independently of a specific DUT. Reuse the same code across testbenches and concurrent instances with independent configurations.

The main deliverable is the VIP library. Integration examples may include a DUT and its adapter. DUT-specific predictors and functional scoreboards remain outside the generic core.

V1 starts from a new conceptual design. Its validation results apply to the V1 implementation.

## 2. Approved V1 scope

The table defines the full scope. Section 8 records implementation status.

| ID | Requirement |
|---|---|
| A01 | A single UART agent class selectable as ACTIVE or PASSIVE in V1. |
| A02 | A monitor in both modes and a driver and sequencer in ACTIVE only. Reusable sequences generate traffic. |
| A03 | Multiple DUT-independent instances, each with its own configuration and HDL connection. |
| C01 | Explicit selection of every applicable VIP and stimulus parameter, without operating defaults. |
| C02 | Validation of missing, invalid, conflicting, or unsupported configuration. |
| C03 | Data validation before potentially truncating assignments or conversions. |
| P01 | Configurable data width through `cfg.data_bits`. Supports 7, 8, and 9 bits. |
| P02 | Configurable baud rate with documented timing precision and limits. |
| P03 | NONE, EVEN, and ODD parity. |
| P04 | One or two stop bits. |
| P05 | Explicit `cfg.sampling_strategy`. V1 supports `CENTER_SAMPLE`, with one sample at the center of each cell. |
| S01 | Fixed, list-based, and random data within the configured width. |
| S02 | Configurable transaction count. |
| S03 | Configurable inter-frame delay. |
| S04 | Basic error injection with explicit selection of legal stimulus or a supported error. |
| V01 | Basic protocol checking for supported formats. |
| V02 | Basic functional coverage of the protocol. |
| V03 | Independent driver and monitor validation as well as ACTIVE/PASSIVE integration. |
| V04 | Configurable, scenario-driven tests executable on EDA Playground with UVM 1.2. |
| D01 | Architecture, User, and Integration manuals updated during development. |
| D02 | A self-contained Integration Manual usable by a person or AI unfamiliar with the code and original DUT. |

V1 uses idle high, one low START cell, LSB-first data, and high STOP. Advanced weighted distributions, oversampling, majority voting, deliberate jitter or timing deviations, break, flow control, MARK/SPACE, 1.5 stop bits, inverted polarity, and MSB-first operation require separate approval.

## 3. Conceptual architecture

```text
UART VIP library
├── Package / public types
├── HDL interface
├── Configuration Object
├── Transaction(s)
├── Reusable sequences
├── UART Agent
│   ├── Monitor              (ACTIVE and PASSIVE)
│   ├── Driver               (ACTIVE only)
│   └── Sequencer            (ACTIVE only)
├── Basic protocol checking
└── Basic functional coverage
```

The driver generates UART signals from items. The monitor independently reconstructs transactions from the HDL line, classifies each frame, and publishes observations through the agent's analysis port. Diagnostic and coverage controls are independent. The coverage subscriber consumes observations when enabled.

Example with a TX/RX DUT

```text
Sequence → agent ACTIVE / driver → DUT.rx
                    └ monitor observes the RX line

DUT.tx → agent PASSIVE / monitor → consumers (TLM)
```

Each instance serves one serial line. A TX/RX DUT can use two independently configured instances. Protocol configuration applies to the VIP and leaves DUT RTL untouched.

## 4. User configuration

Protocol and agent settings are distinct from stimulus settings.

| Protocol / agent | Stimulus applicable in active mode |
|---|---|
| ACTIVE/PASSIVE mode, data width, baud rate, parity, stop bits, and sampling strategy | FIXED/LIST/RANDOM data mode (illustrative names), value or list when applicable, frame count, inter-frame gap, and error injection options. |

Each agent requires a mode, virtual interface, format, baud rate, sampling strategy, and separate checking and coverage selections. Set every applicable field explicitly. `UNSET` marks an omitted strategy. The agent rejects unset or unsupported strategies during `build_phase` before creating children.

The API receives the original data as a 64-bit unsigned four-state integral value. It rejects X/Z and out-of-range values before narrowing the data. For example, 0x196 is rejected for 8 bits and accepted for 9 bits. This guarantee starts at the public 64-bit input.

## 5. Organization and responsibilities

- `src/` contains production code independent of fixtures, tests, and individual DUTs.
- `fixtures/` contains reusable reference generators, checkers, and testbench setups.
- `tests/` contains SystemVerilog/UVM scenarios defining configuration, stimulus, expectations, and acceptance criteria. Use configurable scenarios across data values.
- `examples/` shows integration with compatible transmitter and receiver DUTs. Examples can follow core validation.
- `docs/` contains this specification and the three manuals.

Conceptual fixtures

1. Monitor — HDL reference generator → PASSIVE VIP → transaction checker.
2. Driver — sequence → ACTIVE VIP → independent HDL signal checker. The checker provides the correctness reference.
3. Integration — ACTIVE VIP → serial line → PASSIVE VIP → scoreboard. Verify compatibility and coordination between instances.

The test selects a format, baud rate, and frame list, for example 8N1 at 115200 baud. The sequence or SystemVerilog reference generates stimulus for the setup. The test supplies data and frame count to the fixture. The reference uses an independent implementation of serialization and deserialization to avoid shared errors.

## 6. V1 acceptance criteria (proposed test outline)

Acceptance requires code review and reproducible evidence for the approved requirements. The table lists proposed minimum scenarios and expected evidence.

| Scenario | Expected evidence |
|---|---|
| Independent driver, 0x58, 8N1 | Bits, order, idle/START/STOP, and timing match the contract. |
| Independent monitor, known 0x58 or 0x96 frame, 8N1 | Correct observed item without access to the original stimulus. |
| Different width, for example 9N1 with 0x196 | The top bit is preserved. Test the driver and monitor separately. |
| NONE/EVEN/ODD parity and one or two STOP bits | Valid and erroneous frames exercise all supported combinations. |
| Different baud rates | Timing and decoding match an independent reference. |
| FIXED, LIST, and RANDOM | Values and count match the configuration. Random generation is reproducible. |
| Consecutive frames and frames with added gaps | Correct duration and spacing, with no loss, duplication, or reordering. |
| Missing or invalid configuration | Explicit diagnostic before traffic, with no silent fallback. |
| Out-of-range data | Rejection before truncation, including values larger than the internal representation but within the documented input domain. |
| Basic error injection | The independent checker confirms the requested line error. The observation records its status as specified. |
| False START and incorrect STOP | Explicit handling according to the contract, with no false valid-frame publication. |
| Independent instances | Simultaneous lines with different configurations operate without interference and with the correct ACTIVE/PASSIVE topology. |
| ACTIVE/PASSIVE loopback | Frame data, count, and status match expectations. |
| Negative control for the checker or scoreboard | Detect a mismatch or missing frame and reject an empty pass. |
| Basic functional coverage | Define and collect protocol metrics. Functional validation also requires test results. |
| Documented integration | Reproducible example using the public code and manuals. Consider a blind integration test. |

Tests must terminate or time out and count expected and observed transactions. Negative tests must distinguish expected diagnostics from unexpected failures. Record the test name, configuration, seed if applicable, counts, result, and evidence. Mark unexecuted tests NOT RUN.

## 7. Approved technical contract

- **Format and types.** The 18 formats combine 7/8/9 bits, NONE/EVEN/ODD parity, and one or two STOP bits. The classes share common types with an effective width chosen at runtime. Stimulus and observation use separate transactions. Observations preserve X/Z in sampled bits, zero-fill bits above the UART width, and report protocol states independently.
- **Configuration and API.** Each agent receives a typed object at its instance path and validates a copy during `build_phase`. The HDL binding keeps its identity. Protocol and agent configuration are fixed during execution. Consumers use the agent analysis port and typed sequencer access in ACTIVE mode. The monitor has a read-only interface view, and the HDL setup assigns a single driver per line.
- **Timing.** Baud rate is a positive integer. The time base is 1 ps and instants are relative to the frame origin. Round to the nearest tick, with ties rounded toward the later instant. Reject configurations whose required edges and centers cannot be represented. The monitor checks each STOP center. The independent driver checker checks the full cell duration.
- **Sampling.** Select `CENTER_SAMPLE` explicitly through `cfg.sampling_strategy`. `UNSET` indicates omission. An internal monitor method takes each cell sample. Detect START on a falling edge from a known high and confirm it at half a bit. Read the first data bit at 1.5 bits. Discard false START candidates. After an invalid STOP, wait for a known high and a new falling edge.
- **Stimulus.** FIXED and RANDOM require a positive `num_transactions`. LIST requires a nonempty list and derives the count from its length. `num_transactions` is inapplicable to LIST. Validate the entire list before transmission. Only one sequence drives a line at a time. For two or more frames, specify the gap in ticks, including zero, between the end of one transmission and the next START. The test or simulator manages and records the seed.
- **Errors.** Select LEGAL, PARITY_ERROR, or FRAMING_ERROR. PARITY_ERROR requires EVEN or ODD. FRAMING_ERROR forces the final STOP low, retains the first high STOP when there are two, and adds a high recovery bit before the gap. The recovery bit belongs to that injection scenario. Legal transmission permits a zero gap.
- **Observation limits.** The driver starts with one high idle bit. The test coordinates startup and DUT reset. Classification reflects the line samples. An incomplete transmission with samples identical to a valid frame cannot reveal transmitter intent. Tests detect missing observations using counts and timeouts.
- **Checking and coverage.** Observations preserve their status with diagnostics disabled. Checking covers rejected START, parity, STOP, and X/Z at sample centers. Initial coverage captures format, outcome, and valid data extremes, including crosses for the format and for parity configuration and status.

## 8. Milestones and status

| Milestone | Scope | Status |
|---|---|---|
| 1 | Interface, types, configuration validation, topology, HDL/TLM connections, and rejection of missing or unsupported sampling strategies. | **IMPLEMENTED · VALIDATED**. 22/22 cases passed in Xcelium 25.03-s001. |
| 2 | Driver, sequences, stimulus timing, error injection, and independent driver fixture. | **IMPLEMENTED · VALIDATED**. 45/45 cases passed, plus 22/22 milestone 1 regression cases in Xcelium 25.03-s001. |
| 3 | Monitor, internal sampling method, checking, coverage, and independent monitor fixture. | **IMPLEMENTED · VALIDATED**. 31/31 new cases and 67/67 regression cases passed in Xcelium 25.03-s001. |
| 4 | Format regression, loopback, isolation, TX/RX example, and full integration documentation. | **CLOSED · IMPLEMENTED · VALIDATED**. 24/24 new cases and 98/98 regression cases passed in Xcelium 25.03-s001. |

Milestone 2 implements original-data validation, stimulus plans, and serial transmission. Milestone 3 implements reception and operational checking and coverage controls.

See the [Architecture Manual](architecture_manual.md) for hierarchy, flows, and internal decisions, the [User Manual](user_manual.md) for usage and limitations, and the [Integration Manual](integration_manual.md) for reproducible execution. Each subsequent milestone requires explicit authorization.

The [milestone 1 validation record](hito_1_validation.md) lists cases, expected diagnostics, and case status.

The [milestone 2 validation record](hito_2_validation.md) lists driver batches and execution status.

The [milestone 3 validation record](hito_3_validation.md) lists monitor batches, expected diagnostics, and execution status.

The [milestone 4 validation record](hito_4_validation.md) lists the integration cases and regression batch status.

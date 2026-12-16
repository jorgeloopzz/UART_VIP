# User Manual — UART VIP V1

## Status

Milestones 1 and 2 are closed with 22 and 45 passes respectively in Xcelium 25.03-s001. Milestone 3 implements reception, checking, and coverage. Its 31 new cases and the 67 earlier regression cases passed with that version.

## Configure an instance

Import `uart_pkg::*`. The library definitions are in `.svh` files included by `uart_pkg.sv`. Compile `uart_if.sv` before `uart_pkg.sv` and add `src/` to the include path. See the [Integration Manual](integration_manual.md) for EDA Playground setup.

Create one `uart_agent_cfg` per instance and supply it at the agent's path under the `cfg` key. Set all fields below for both ACTIVE and PASSIVE.

| Field | Values |
|---|---|
| `mode` | `UART_ACTIVE` or `UART_PASSIVE`. |
| `vif` | Handle to the `uart_if` instance bound to the line. |
| `data_bits` | 7, 8, or 9. |
| `baud_rate` | Positive integer representable for the format at 1 ps precision. |
| `parity` | `UART_PARITY_NONE`, `UART_PARITY_EVEN`, or `UART_PARITY_ODD`. |
| `stop_bits` | 1 or 2. |
| `sampling_strategy` | Set `CENTER_SAMPLE` explicitly. |
| `checking` | `UART_DISABLED` or `UART_ENABLED`. |
| `coverage` | `UART_DISABLED` or `UART_ENABLED`. |

After a successful build, an ACTIVE agent exposes a sequencer of `uart_tx_item` through `agent.get_sequencer()`. PASSIVE rejects that call. `agent.analysis_port` publishes `uart_observation` in both modes.

An empty object contains unset markers. `UNSET` is the sentinel for `sampling_strategy`. The agent distinguishes omitted, invalid, and unsupported values and issues a fatal report naming the field. The agent copies the supplied object during build, isolating the instance from later edits to that object.

## Sampling strategy and data limits

`CENTER_SAMPLE` reads each cell at its center. A falling edge from a known high establishes timing, and the monitor confirms START at half a bit. The first data bit is read at 1.5 bit periods. The monitor checks each STOP center. Glitches between samples can escape detection. Oversampling and majority voting are outside V1.

Each observation includes four-state data, width, the START timestamp, and the final STOP sample timestamp. Parity can be valid, incorrect, indeterminate, or not applicable. `framing_error` and `unknown_sample` are independent. Rejected START candidates produce no observation.

With `checking = UART_ENABLED`, the monitor can issue the warnings below. Disabling checking suppresses the warnings while preserving published status.

| Warning | Condition |
|---|---|
| `UART_RX_START_REJECTED` | Candidate START is high or unknown at the center. |
| `UART_RX_PARITY` | Incorrect or indeterminate parity in a format with parity. |
| `UART_RX_STOP` | A sampled STOP differs from known high. |
| `UART_RX_UNKNOWN` | Unknown data, parity, or STOP sample after confirming START. |

`coverage = UART_ENABLED` collects per-instance metrics for format, outcome, parity, and valid data categories. Coverage can run with checking disabled. Coverage percentages describe exercised bins. Tests distribute formats across instances.

`uart_tx_item.data` is a **64-bit unsigned four-state** integral value with numeric range `0` to `2^64 − 1`. The transmit contract requires rejection of X/Z and values above `2^cfg.data_bits − 1` before narrowing. For example, `0x196` fits in 9 bits and exceeds 8 bits. The API can validate only the bits and states it receives. The caller must preserve them before assignment. Milestone 2 covers item validation and transmission.

## Driver stimulus

Configure `uart_tx_sequence` and start it on the ACTIVE agent using `start(agent.get_sequencer())`.

| `data_mode` | Applicable data fields |
|---|---|
| `UART_FIXED` | `fixed_data` and a positive `num_transactions`. |
| `UART_LIST` | A nonempty `data_list`. Its length determines the count. |
| `UART_RANDOM` | A positive `num_transactions`. The generator produces values within the UART width. |

`num_transactions` accepts positive 32-bit values. For two or more frames, set `inter_frame_delay` in 1 ps ticks, including zero. Leave it unset for a single frame. Leave other inapplicable fields unset and leave the list empty in modes that do not use it. Configure the plan before `start()` and keep it fixed during execution.

Select `UART_LEGAL`, `UART_PARITY_ERROR`, or `UART_FRAMING_ERROR` for `injection`. Parity errors require EVEN or ODD. A framing error forces the last STOP low and adds one high recovery bit before the gap, as part of the **V1 error injection** rule. The line remains released until the first valid item.

A custom sequence can send `uart_tx_item` with explicit `data` and `injection`. The driver validates those items and the custom sequence controls the gap. See the [milestone 2 validation record](hito_2_validation.md) for the scenarios.

The [Integration Manual](integration_manual.md) provides the complete example and individual and batch run instructions. Case results are in the [milestone 1 validation record](hito_1_validation.md).

## Loopback and DUT integration

For a link without a DUT, connect ACTIVE and PASSIVE to the same line and configure the same format in both. For a DUT with RX and TX pins, connect ACTIVE to RX and PASSIVE to TX, each with its own interface and configuration. Match the DUT format in each direction and use analysis ports to compare inputs and responses.

`examples/` contains an 8N1 echo DUT and its self-contained test. The test sends four known bytes and checks that each echo follows its input frame. The example, 23 loopback cases, and 98 regression cases passed in Xcelium 25.03-s001. See [milestone 4 validation](hito_4_validation.md).

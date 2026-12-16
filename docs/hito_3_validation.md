# Milestone 3 — Independent UART Monitor Validation

## Status

**31 of 31 cases passed (100%).** Both batches passed on December 7, 2026 in EDA Playground with Xcelium 25.03-s001 and UVM CDNS-1.2. The summaries confirmed the completion marker and exact case count for both runs, with zero errors, fatals and uncaught warnings. The `edges` batch caught all 14 expected warnings. Xcelium generated coverage files for both runs.

The regressions against the milestone 3 code also passed on December 7, 2026 with Xcelium 25.03-s001 and UVM CDNS-1.2.

| Regression | Result |
|---|---|
| Milestone 1 · Topology | 1/1 PASS |
| Milestone 1 · Rejections | 21/21 PASS |
| Milestone 2 · Driver and formats | 26/26 PASS |
| Milestone 2 · Rejections | 19/19 PASS |

In total, **67 of 67 regression cases passed**. The four runs ended with zero warnings, errors and uncaught fatals. The rejection batches caught the expected 21 and 19 fatals, respectively.

## Common criteria

`uart_h3_top` connects an independent HDL source to a PASSIVE agent for each case. `uart_h3_test` compares ordered TLM observations, checking their count, four-state data, width, timestamps, parity, framing and unknown-sample status. A two-bit observation window at the end catches spurious observations, and a 20 ms watchdog prevents a stalled case from passing. Each scenario requires at least one expected frame, and the test checks the exact warning count for each combination of ID, text and reporting monitor. It catches the expected warnings. Each run should end with zero uncaught warnings, errors and fatals.

In `formats`, all cases use `CENTER_SAMPLE` with checking and coverage enabled. Each source sends zero and the maximum value back-to-back, then sends an asymmetric pattern after a gap longer than one bit. This pattern is `0x196` for 9 bits and `0x58` for 7 or 8 bits. Expect three legal observations with no diagnostics, along with hits in the format and parity crosses, the legal outcome bin and all three valid-data categories.

## Format batch

| ID | Scenario | Configuration | Objective | Result and status |
|---|---|---|---|---|
| H3-F01 | `format_7N1` | 7N1 at 115,200 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F02 | `format_7N2` | 7N2 at 115,200 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F03 | `format_7E1` | 7E1 at 9,600 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F04 | `format_7E2` | 7E2 at 9,600 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F05 | `format_7O1` | 7O1 at 500,000,000,000 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F06 | `format_7O2` | 7O2 at 500,000,000,000 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F07 | `format_8N1` | 8N1 at 115,200 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F08 | `format_8N2` | 8N2 at 115,200 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F09 | `format_8E1` | 8E1 at 9,600 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F10 | `format_8E2` | 8E2 at 9,600 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F11 | `format_8O1` | 8O1 at 500,000,000,000 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F12 | `format_8O2` | 8O2 at 500,000,000,000 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F13 | `format_9N1` | 9N1 at 115,200 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F14 | `format_9N2` | 9N2 at 115,200 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F15 | `format_9E1` | 9E1 at 9,600 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F16 | `format_9E2` | 9E2 at 9,600 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F17 | `format_9O1` | 9O1 at 500,000,000,000 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |
| H3-F18 | `format_9O2` | 9O2 at 500,000,000,000 baud | Decode all three frames across back-to-back boundaries and gaps. Check the coverage bins. | **PASS** |

Expect 18 `UART_H3_PASS` markers and `UART_H3_BATCH_PASS` with `batch=formats passed=18 expected=18`.

## Edge-case batch

All cases use 115,200 baud and `CENTER_SAMPLE`. Checking is enabled except in `checking_off`. Coverage is enabled where indicated. When it is disabled, the test verifies that the subscriber is absent.

| ID | Scenario | Configuration | Objective and expected result | Result and status |
|---|---|---|---|---|
| H3-E01 | `center_only` | 8N2, short pulses outside the centers of D0 and the final STOP | Decode data and STOP correctly. Expect one observation and zero diagnostics. | **PASS** |
| H3-E02 | `false_start` | 8N1, START low for a quarter of a bit | Discard the candidate and emit `UART_RX_START_REJECTED` / `start`. Receive the subsequent legal frame. | **PASS** |
| H3-E03 | `start_x` | 8N1, X at the center of START | Discard the candidate and emit `UART_RX_START_REJECTED` / `start`. Receive the subsequent legal frame. | **PASS** |
| H3-E04 | `parity_even` | 8E1, data `0x58` and parity 0 | Report `UART_PARITY_MISMATCH`, emit `UART_RX_PARITY` / `parity` and verify the subsequent legal frame. | **PASS** |
| H3-E05 | `parity_odd` | 8O2, data `0x58` and parity 1 | Report `UART_PARITY_MISMATCH`, emit `UART_RX_PARITY` / `parity` and verify the subsequent legal frame. | **PASS** |
| H3-E06 | `stop_first` | 8N2, first STOP low and second STOP high, coverage enabled | Publish a framing error and emit `UART_RX_STOP` / `stop`. Receive the next frame back-to-back. | **PASS** |
| H3-E07 | `stop_last` | 8N2, second STOP low | Publish a framing error and emit `UART_RX_STOP` / `stop`. Rearm when the line returns high. | **PASS** |
| H3-E08 | `rearm` | 8N2, final STOP low, followed by low, Z, low and high | Publish only the framing-error frame and the frame that follows an edge from a known high. Expect one `UART_RX_STOP`. | **PASS** |
| H3-E09 | `data_xz` | 8E1, X and Z in data bits, coverage enabled | Preserve both states and mark parity indeterminate. Emit `UART_RX_PARITY` and `UART_RX_UNKNOWN`. | **PASS** |
| H3-E10 | `parity_x` | 8E1, X in the parity bit | Mark parity indeterminate and preserve the data. Emit `UART_RX_PARITY` and `UART_RX_UNKNOWN`. | **PASS** |
| H3-E11 | `stop_z` | 8N1, Z in STOP, coverage enabled | Flag a framing error and an unknown sample. Emit `UART_RX_STOP` and `UART_RX_UNKNOWN`. | **PASS** |
| H3-E12 | `checking_off` | 8E2, checking disabled and coverage enabled | Publish parity and framing errors and collect coverage without issuing diagnostics. Receive the subsequent legal frame. | **PASS** |
| H3-E13 | `coverage_mix` | 9E2, coverage enabled, a parity error on zero data and three legal data values | Exclude the invalid value from the valid-data bins. Cover zero, maximum and another value with the legal frames. Check both crosses. | **PASS** |

Expect 13 `UART_H3_PASS` markers and `UART_H3_BATCH_PASS` with `batch=edges passed=13 expected=13`. See the [Integration Manual](integration_manual.md) for setup and coverage options.

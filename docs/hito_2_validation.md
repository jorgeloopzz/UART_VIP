# Milestone 2 — Independent UART Driver Validation

## Status

**45 of 45 cases passed (100%).** The [milestone 1 regression](hito_1_validation.md) also passed with the milestone 2 code, with 22 of 22 cases passing.

All 26 positive and 19 negative cases passed again with the milestone 3 code in Xcelium 25.03-s001.

Both milestone 2 batches ran on December 7, 2026 in EDA Playground with Xcelium 25.03-s001 and UVM CDNS-1.2. The summaries confirmed each batch completion marker and the expected 26 positive and 19 negative results. The negative batch caught all 19 expected fatals. Both runs ended with zero warnings, errors and uncaught fatals.

## Execution and common criteria

The top module is `uart_h2_top` and the test class is `uart_h2_test`. `UART_H2_CASE` selects `positive` (26 cases) or `negative` (19 cases). See the [Integration Manual](integration_manual.md) for the compile order and Xcelium options.

All cases use ACTIVE agents, independent HDL connections, `CENTER_SAMPLE` and explicitly disabled checking and coverage. The lines start released. The positive fixture checks every transition, including the initial drive, and the time when the sequence ends. It records the pin for one additional bit plus 1 ps to catch extra activity. Format cases share the same three LIST values and alternate between 0 and 17 ps gaps according to the STOP count. The three baud rates exercise fractional rounding and the two-tick bit cell. A 20 ms watchdog prevents a stalled case from passing.

In the negative batch, a plan case requires exactly one fatal from the sequencer. A direct-item case requires exactly one fatal from the driver. The catcher checks severity, reporter, ID and message and lets repeated or different reports through. The line must remain at Z with no transitions throughout the check. The baseline plan uses 8N1 at 115,200 baud, FIXED with `0x58`, a count of 1, legal injection and an unset gap. Direct-item cases supply `0x58` and legal injection unless stated otherwise.

## Positive batch

| ID | Scenario | Configuration | Objective and expected result | Result and status |
|---|---|---|---|---|
| H2-P01 | `format_7N1` | 7N1, 115,200 baud. LIST with `0`, `2^7−1` and `0x58`, gap 0 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P02 | `format_7N2` | 7N2, 115,200 baud. LIST with `0`, `2^7−1` and `0x58`, gap 17 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P03 | `format_7E1` | 7E1, 9,600 baud. LIST with `0`, `2^7−1` and `0x58`, gap 0 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P04 | `format_7E2` | 7E2, 9,600 baud. LIST with `0`, `2^7−1` and `0x58`, gap 17 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P05 | `format_7O1` | 7O1, 500,000,000,000 baud. LIST with `0`, `2^7−1` and `0x58`, gap 0 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P06 | `format_7O2` | 7O2, 500,000,000,000 baud. LIST with `0`, `2^7−1` and `0x58`, gap 17 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P07 | `format_8N1` | 8N1, 115,200 baud. LIST with `0`, `2^8−1` and `0x58`, gap 0 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P08 | `format_8N2` | 8N2, 115,200 baud. LIST with `0`, `2^8−1` and `0x58`, gap 17 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P09 | `format_8E1` | 8E1, 9,600 baud. LIST with `0`, `2^8−1` and `0x58`, gap 0 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P10 | `format_8E2` | 8E2, 9,600 baud. LIST with `0`, `2^8−1` and `0x58`, gap 17 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P11 | `format_8O1` | 8O1, 500,000,000,000 baud. LIST with `0`, `2^8−1` and `0x58`, gap 0 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P12 | `format_8O2` | 8O2, 500,000,000,000 baud. LIST with `0`, `2^8−1` and `0x58`, gap 17 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P13 | `format_9N1` | 9N1, 115,200 baud. LIST with `0`, `2^9−1` and `0x58`, gap 0 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P14 | `format_9N2` | 9N2, 115,200 baud. LIST with `0`, `2^9−1` and `0x58`, gap 17 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P15 | `format_9E1` | 9E1, 9,600 baud. LIST with `0`, `2^9−1` and `0x58`, gap 0 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P16 | `format_9E2` | 9E2, 9,600 baud. LIST with `0`, `2^9−1` and `0x58`, gap 17 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P17 | `format_9O1` | 9O1, 500,000,000,000 baud. LIST with `0`, `2^9−1` and `0x58`, gap 0 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P18 | `format_9O2` | 9O2, 500,000,000,000 baud. LIST with `0`, `2^9−1` and `0x58`, gap 17 ps. | Reconstruct the three legal frames at the pin, including START, data LSB first, parity where applicable and the full STOP period. Check order, edges and gap. | **PASS** |
| H2-P19 | `fixed` | 8N1 at 115,200 baud. FIXED with `0x58`, count 2 and a 0 ps gap. | Verify two identical back-to-back frames. Confirm that the checker detects an empty trace and an incorrect line level. | **PASS** |
| H2-P20 | `list_single` | 8N1 at 115,200 baud. LIST with `[0x58]` and an unset gap. | Verify one frame. The count comes from the list length. | **PASS** |
| H2-P21 | `random` | 9N2 at 115,200 baud. RANDOM with count 8, a 17 ps gap and process seed 12345. | Verify the count, format and edges at the pin. Check that the generated values vary and that reusing the seed reproduces the entire sequence. | **PASS** |
| H2-P22 | `parity_even` | 7E1 at 9,600 baud. Three-value LIST, 0 ps gap and `UART_PARITY_ERROR`. | Invert the EVEN parity bit in each frame. The rest of the trace must match the format. | **PASS** |
| H2-P23 | `parity_odd` | 9O2 at 115,200 baud. Three-value LIST, 17 ps gap and `UART_PARITY_ERROR`. | Invert the ODD parity bit in each frame and keep both STOP bits high. | **PASS** |
| H2-P24 | `framing_one` | 8N1 at 115,200 baud. Three-value LIST, 0 ps gap and `UART_FRAMING_ERROR`. | Hold the only STOP bit low, then drive the recovery bit high before the next START. | **PASS** |
| H2-P25 | `framing_two` | 9E2 at 115,200 baud. Three-value LIST, 17 ps gap and `UART_FRAMING_ERROR`. | Keep the first STOP high, the last STOP low and one recovery bit high before the additional 17 ps gap. | **PASS** |
| H2-P26 | `custom` | 9N1 at 115,200 baud. Custom sequence with one `0x196` item and `UART_LEGAL`. | Transmit the ninth data bit and verify that the direct-item API works. | **PASS** |

Expect 26 `UART_H2_PASS` markers for distinct cases and `UART_H2_BATCH_PASS` with `batch=positive passed=26 expected=26`. The summary must show zero `UVM_ERROR` and zero `UVM_FATAL`.

## Negative batch

| ID | Scenario | Configuration | Objective | Expected exact diagnostic | Result and status |
|---|---|---|---|---|---|
| H2-N01 | `missing_mode` | Data mode omitted. | Require an explicit choice of FIXED, LIST or RANDOM. | `UART_TX_REQUIRED` · `data_mode` | **PASS** |
| H2-N02 | `missing_fixed` | FIXED without `fixed_data`. | Require the data value before sending. | `UART_TX_REQUIRED` · `fixed_data` | **PASS** |
| H2-N03 | `missing_count` | FIXED with no count. | Prevent an implicit count. | `UART_TX_REQUIRED` · `num_transactions` | **PASS** |
| H2-N04 | `zero_count` | FIXED with count 0. | Reject a plan that generates no frames. | `UART_TX_INVALID` · `num_transactions` | **PASS** |
| H2-N05 | `missing_gap` | FIXED with count 2 and no gap. | Distinguish a zero gap from an omitted gap. | `UART_TX_REQUIRED` · `inter_frame_delay` | **PASS** |
| H2-N06 | `extra_gap` | FIXED with count 1 and an explicit zero gap. | Apply the gap only between frames. | `UART_TX_NOT_APPLICABLE` · `inter_frame_delay` | **PASS** |
| H2-N07 | `overflow` | FIXED with count 2 and a gap of `2^64−1` ps. | Reject the schedule overflow before driving the line. | `UART_TX_TIME_OVERFLOW` · `schedule` | **PASS** |
| H2-N08 | `empty_list` | LIST with no elements. | Require a nonempty list. | `UART_TX_REQUIRED` · `data_list` | **PASS** |
| H2-N09 | `list_count` | Single-element LIST with `num_transactions=1`. | Use the list length as the sole source of the count. | `UART_TX_NOT_APPLICABLE` · `num_transactions` | **PASS** |
| H2-N10 | `late_bad_list` | LIST `[0x58, 0x196]` in 8N1 with a 0 ps gap. | Reject the entire plan on the second value before sending the first. | `UART_TX_DATA_RANGE` · `data_list[1]` | **PASS** |
| H2-N11 | `missing_injection` | FIXED without an injection selection. | Require an explicit selection even for legal stimulus. | `UART_TX_REQUIRED` · `injection` | **PASS** |
| H2-N12 | `parity_none` | FIXED with `UART_PARITY_ERROR` in 8N1. | Reject parity injection because NONE provides no parity bit to invert. | `UART_TX_PARITY_UNAVAILABLE` · `injection` | **PASS** |
| H2-N13 | `direct_range_8` | Item `0x196` in 8N1. | Detect the out-of-range value before reducing the width to 8 bits. | `UART_TX_DATA_RANGE` · `data` | **PASS** |
| H2-N14 | `direct_range_9` | Item `0x200` in 9N1. | Detect the out-of-range value before reducing the width to 9 bits. | `UART_TX_DATA_RANGE` · `data` | **PASS** |
| H2-N15 | `direct_high` | Item with `0x8000000000000000` in 8N1. | Check the high bits of the original 64-bit input. | `UART_TX_DATA_RANGE` · `data` | **PASS** |
| H2-N16 | `direct_x` | Item with data `64'h5x`. | Reject X before serialization. | `UART_TX_DATA_UNKNOWN` · `data` | **PASS** |
| H2-N17 | `direct_z` | Item with data `64'h5z`. | Reject Z before serialization. | `UART_TX_DATA_UNKNOWN` · `data` | **PASS** |
| H2-N18 | `direct_injection` | Item with injection enum value 99. | Reject an unsupported error selector. | `UART_TX_INVALID` · `injection` | **PASS** |
| H2-N19 | `direct_parity_none` | Item with `UART_PARITY_ERROR` in 8N1. | Enforce the same validation for custom sequences. | `UART_TX_PARITY_UNAVAILABLE` · `injection` | **PASS** |

Expect 19 `UART_H2_PASS` markers with `matches=1`, 19 expected fatals caught, zero errors and zero uncaught fatals. The completion marker is `UART_H2_BATCH_PASS` with `batch=negative passed=19 expected=19`.

When recording a run, note the date, Xcelium version, options and result. For a batch, the completion marker and exact case count confirm the outcome because the test emits the marker only after checking every scenario in that batch.

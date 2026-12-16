# Milestone 4 — UART VIP Integration and Regression

## Status

**24 of 24 milestone cases and 98 of 98 regression cases passed.** All eight batches ran on December 7, 2026 with the milestone 4 sources in EDA Playground using Xcelium 25.03-s001 and UVM CDNS-1.2. Commit `225ddad` preserves the previous milestone 1–3 baseline.

The loopback run reported 23 individual case results, `UART_H4_BATCH_PASS` and nine expected warnings. The example reported `UART_H4_DUT_PASS` after checking all four inputs and four echoes. The six regression batches reported all 98 expected results. All runs ended with zero warnings, errors and uncaught fatals. Runs with coverage enabled generated coverage files.

The project owner formally approved and closed milestone 4, confirming V1 functional validation with 122/122 cases passing.

## Criteria

The `uart_h4_test` batch runs 23 independent links in parallel. Each link has an ACTIVE agent and a PASSIVE agent sharing a line through two explicit interface handles. The configurations match within a link and vary across links. The test verifies that traffic overlaps between `format_7N1` and `format_9E2`. Each LIST sends zero, the maximum value for its width and a third value unique to the link. The test compares observations with the stimulus plan and the local monitor. For RANDOM, the observed sequences must agree at both ends, with varied values, valid ranges, the expected count and correct statuses. Milestones 2 and 3 retain independent waveform and decoding checks.

Each link checks the exact observation count, time order, distinct observation objects and absence of additional events within a trailing window. The test's coverage auditor checks the 45 enabled collectors, their formats, the handle correspondence between samples and observations for each port, and the absence of hits on the idle link. The framing case separately checks that diagnostics and coverage are suppressed on the PASSIVE agent. The batch expects six parity warnings and three STOP warnings, with zero uncaught warnings, errors and fatals.

The `uart_example_test` example verifies both DUT pins using the public configuration, sequence, sequencer and analysis ports. The integration tests are self-contained and use a watchdog. Milestone acceptance requires all 24 milestone cases and 98 regression cases to pass.

## Milestone cases

| ID | Scenario | Configuration | Objective and expected behavior | Result | Status |
|---|---|---|---|---|---|
| H4-01 | `format_7N1` | 7N1 at 115,200 baud. Legal three-value LIST. Gap 0 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-02 | `format_7N2` | 7N2 at 115,200 baud. Legal three-value LIST. Gap 17 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-03 | `format_7E1` | 7E1 at 9,600 baud. Legal three-value LIST. Gap 0 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-04 | `format_7E2` | 7E2 at 9,600 baud. Legal three-value LIST. Gap 17 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-05 | `format_7O1` | 7O1 at 500,000,000,000 baud. Legal three-value LIST. Gap 0 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-06 | `format_7O2` | 7O2 at 500,000,000,000 baud. Legal three-value LIST. Gap 17 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-07 | `format_8N1` | 8N1 at 115,200 baud. Legal three-value LIST. Gap 0 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-08 | `format_8N2` | 8N2 at 115,200 baud. Legal three-value LIST. Gap 17 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-09 | `format_8E1` | 8E1 at 9,600 baud. Legal three-value LIST. Gap 0 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-10 | `format_8E2` | 8E2 at 9,600 baud. Legal three-value LIST. Gap 17 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-11 | `format_8O1` | 8O1 at 500,000,000,000 baud. Legal three-value LIST. Gap 0 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-12 | `format_8O2` | 8O2 at 500,000,000,000 baud. Legal three-value LIST. Gap 17 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-13 | `format_9N1` | 9N1 at 115,200 baud. Legal three-value LIST. Gap 0 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-14 | `format_9N2` | 9N2 at 115,200 baud. Legal three-value LIST. Gap 17 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-15 | `format_9E1` | 9E1 at 9,600 baud. Legal three-value LIST. Gap 0 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-16 | `format_9E2` | 9E2 at 9,600 baud. Legal three-value LIST. Gap 17 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-17 | `format_9O1` | 9O1 at 500,000,000,000 baud. Legal three-value LIST. Gap 0 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-18 | `format_9O2` | 9O2 at 500,000,000,000 baud. Legal three-value LIST. Gap 17 ps. | Compare count, order, data and status on ACTIVE and PASSIVE. Verify ownership of both coverage instances. | Loopback batch confirmed | **PASS** |
| H4-19 | `fixed` | 8N1 at 115,200 baud. Legal FIXED with `0x58` and count 3. | Receive three identical values in order with no extra observations. | Loopback batch confirmed | **PASS** |
| H4-20 | `random` | 9N2 at 115,200 baud. Legal RANDOM, count 8, `-svseed 12345`. | Check for eight valid, varied values. Both monitors on the line must see the same values in the same order. | Loopback batch confirmed | **PASS** |
| H4-21 | `parity_error` | 7E1 at 9,600 baud. Three-value LIST with `UART_PARITY_ERROR`. Checking and coverage enabled at both ends. | Preserve payload and order. Flag three parity errors and catch exactly three matching warnings at each end. | Loopback batch confirmed | **PASS** |
| H4-22 | `framing_error` | 9O2 at 115,200 baud. Three-value LIST with `UART_FRAMING_ERROR`. Checking and coverage disabled on PASSIVE. | Flag framing errors at both ends and recover for the next frame. Catch three warnings from ACTIVE only. Verify that PASSIVE has no coverage collector. | Loopback batch confirmed | **PASS** |
| H4-23 | `idle_isolation` | 7N1 at 9,600 baud. No stimulus on this link, with checking and coverage enabled. | Expect zero observations and coverage hits at both ends while the other links transmit. | Loopback batch confirmed | **PASS** |
| H4-24 | `external_echo` | Independent example DUT, 8N1 at 6,250,000 baud, 100 MHz clock and LIST of hex values `96`, `00`, `FF`, `58`. | Compare four observations on the RX input and four echoes on the TX output with the original list. Each echo must start after the STOP sample of its input frame. | Four inputs and four echoes confirmed | **PASS** |

## Baseline regression

| Batch | Expected cases with milestone 4 sources | Status |
|---|---:|---|
| H1 `valid` | 1 | **PASS** |
| H1 `negative` | 21 | **PASS** |
| H2 `positive` | 26 | **PASS** |
| H2 `negative` | 19 | **PASS** |
| H3 `formats` | 18 | **PASS** |
| H3 `edges` | 13 | **PASS** |

See the [Integration Manual](integration_manual.md) for compile order, Xcelium options and acceptance markers. Record only observed results.

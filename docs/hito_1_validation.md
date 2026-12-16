# Milestone 1 — UART VIP Validation

## Summary

**22 of 22 tests passed (100%).** 22 PASS, zero FAIL and zero pending cases.

The regression was repeated with the milestone 2 and 3 code in Xcelium 25.03-s001. The topology test and all 21 rejection cases passed with both versions.

| ID | Scenario | Status |
|---|---|---|
| H1-01 | `valid` | **PASS** |
| H1-02 | `passive_sequencer` | **PASS** |
| H1-03 | `missing_cfg` | **PASS** |
| H1-04 | `null_cfg` | **PASS** |
| H1-05 | `missing_mode` | **PASS** |
| H1-06 | `invalid_mode` | **PASS** |
| H1-07 | `missing_vif` | **PASS** |
| H1-08 | `missing_data_bits` | **PASS** |
| H1-09 | `invalid_data_bits` | **PASS** |
| H1-10 | `missing_baud` | **PASS** |
| H1-11 | `invalid_baud` | **PASS** |
| H1-12 | `unsupported_baud` | **PASS** |
| H1-13 | `missing_parity` | **PASS** |
| H1-14 | `unsupported_parity` | **PASS** |
| H1-15 | `missing_stop_bits` | **PASS** |
| H1-16 | `invalid_stop_bits` | **PASS** |
| H1-17 | `missing_sampling` | **PASS** |
| H1-18 | `unsupported_sampling` | **PASS** |
| H1-19 | `missing_sampling_passive` | **PASS** |
| H1-20 | `unsupported_sampling_passive` | **PASS** |
| H1-21 | `missing_checking` | **PASS** |
| H1-22 | `missing_coverage` | **PASS** |

## Common configuration and criteria

The top module is `uart_h1_top` and the test class is `uart_h1_test`. Each scenario name is a value of `UART_H1_CASE`. The **baseline configuration** uses ACTIVE agent A, 8N1 at 115,200 baud, virtual interface A, `CENTER_SAMPLE` and `UART_DISABLED` for checking and coverage. Each case changes only the settings listed in its description. The fixture connects two static lines. Milestone 1 sends no frames.

A configuration rejection requires exactly one `UVM_FATAL` from agent A with the specified ID and message, and zero children after build. The expected reporter for `passive_sequencer` is B. The catcher lets UVM process any other or repeated fatal. A missing match, an unexpected error or a timeout fails the case.

## Negative-case regression

In EDA Playground with Xcelium and UVM 1.2, select `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=negative`. This mode runs all 21 negative scenarios in one simulation, including `passive_sequencer`. Each has its own UVM environment, configuration paths and catcher. The 20 configuration cases are checked during build, and the sequencer access check runs after topology connections are made. The `negative` selector runs a batch of existing cases.

Success requires **21 `UART_H1_PASS` lines with 21 distinct scenario names from the table, `matches=1` on each line, `UART_H1_BATCH_PASS` with `passed=21 expected=21`, zero `UVM_ERROR` and zero `UVM_FATAL`**. To reproduce a failure, rerun the individual scenario with the same top and test. The [Integration Manual](integration_manual.md) describes the EDA setup.

## Scenario details

### H1-01 · `valid`

- **Test** `uart_h1_test` with `UART_H1_CASE=valid`.
- **Objective.** Verify construction and connections for agents with valid configurations.
- **Configuration.** ACTIVE A uses 8N1 at 115,200 baud. PASSIVE B uses 9O2 at 9,600 baud with checking and coverage set to `UART_ENABLED`. Both use `CENTER_SAMPLE`. The test modifies A's original configuration after build and checks all 18 formats outside the topology.
- **Expected behavior and diagnostics.** ACTIVE has three functional children and PASSIVE has one. The HDL and driver-to-sequencer connections work. The observation port forwards a TLM probe, confirming its wiring. A's validated configuration copy retains its mode and binding. The validator accepts all 18 formats and a two-tick bit cell. Expect `UART_H1_PASS` with zero errors and fatals.
- **Status.** **PASS**.

### H1-02 · `passive_sequencer`

- **Test** `uart_h1_test` with `UART_H1_CASE=passive_sequencer`.
- **Objective.** Verify that sequencer access is restricted on a PASSIVE agent.
- **Configuration.** Use the same valid pair as `valid` and call `get_sequencer()` on B.
- **Expected behavior and diagnostics.** B retains only its monitor and the call returns `null`. Expect one `UART_SEQUENCER_UNAVAILABLE` from B with the message `A sequencer is available after a successful ACTIVE build`. This checks that the passive API provides no stimulus handle.
- **Status.** **PASS**.

### H1-03 · `missing_cfg`

- **Test** `uart_h1_test` with `UART_H1_CASE=missing_cfg`.
- **Objective.** Detect a missing agent configuration object.
- **Configuration.** Leave the `cfg` key unregistered for A.
- **Expected behavior and diagnostics.** `UART_CFG_REQUIRED` with message `cfg`. This prevents the topology from starting with implicit settings.
- **Status.** **PASS**.

### H1-04 · `null_cfg`

- **Test** `uart_h1_test` with `UART_H1_CASE=null_cfg`.
- **Objective.** Detect a registered entry with a null handle.
- **Configuration.** Register `cfg` with a `null` handle.
- **Expected behavior and diagnostics.** `UART_CFG_REQUIRED` with message `cfg`. The key must point to a configuration object.
- **Status.** **PASS**.

### H1-05 · `missing_mode`

- **Test** `uart_h1_test` with `UART_H1_CASE=missing_mode`.
- **Objective.** Require explicit selection of the VIP mode.
- **Configuration.** Omit `cfg.mode` and set the inherited UVM `is_active` to `UVM_ACTIVE`.
- **Expected behavior and diagnostics.** `UART_CFG_REQUIRED` with message `cfg.mode`. This prevents inherited UVM configuration from selecting the VIP mode.
- **Status.** **PASS**.

### H1-06 · `invalid_mode`

- **Test** `uart_h1_test` with `UART_H1_CASE=invalid_mode`.
- **Objective.** Reject an unsupported mode code distinct from the missing-value sentinel.
- **Configuration.** Set `cfg.mode = uart_mode_e'(99)`. Confirm that code 99 reaches the object before agent build.
- **Expected behavior and diagnostics.** `UART_CFG_UNSUPPORTED` with message `cfg.mode` and zero children. This distinguishes an unsupported code from an omitted field.
- **Status.** **PASS**.

### H1-07 · `missing_vif`

- **Test** `uart_h1_test` with `UART_H1_CASE=missing_vif`.
- **Objective.** Require an HDL connection.
- **Configuration.** Omit `cfg.vif`.
- **Expected behavior and diagnostics.** `UART_CFG_REQUIRED` with message `cfg.vif`. This prevents construction of components bound to a null handle.
- **Status.** **PASS**.

### H1-08 · `missing_data_bits`

- **Test** `uart_h1_test` with `UART_H1_CASE=missing_data_bits`.
- **Objective.** Require an explicit UART data width.
- **Configuration.** Omit `cfg.data_bits`.
- **Expected behavior and diagnostics.** `UART_CFG_REQUIRED` with message `cfg.data_bits`. This distinguishes a missing width from an out-of-range value.
- **Status.** **PASS**.

### H1-09 · `invalid_data_bits`

- **Test** `uart_h1_test` with `UART_H1_CASE=invalid_data_bits`.
- **Objective.** Enforce the supported set of widths.
- **Configuration.** Set `cfg.data_bits = 6`.
- **Expected behavior and diagnostics.** `UART_CFG_INVALID` with message `cfg.data_bits`. The VIP accepts only 7, 8 and 9 data bits.
- **Status.** **PASS**.

### H1-10 · `missing_baud`

- **Test** `uart_h1_test` with `UART_H1_CASE=missing_baud`.
- **Objective.** Require an explicit baud rate.
- **Configuration.** Omit `cfg.baud_rate`.
- **Expected behavior and diagnostics.** `UART_CFG_REQUIRED` with message `cfg.baud_rate`. This prevents use of an implicit baud rate.
- **Status.** **PASS**.

### H1-11 · `invalid_baud`

- **Test** `uart_h1_test` with `UART_H1_CASE=invalid_baud`.
- **Objective.** Reject a zero baud rate.
- **Configuration.** Set `cfg.baud_rate = 0`.
- **Expected behavior and diagnostics.** `UART_CFG_INVALID` with message `cfg.baud_rate`. This verifies the input domain before period calculation.
- **Status.** **PASS**.

### H1-12 · `unsupported_baud`

- **Test** `uart_h1_test` with `UART_H1_CASE=unsupported_baud`.
- **Objective.** Reject a positive baud rate that the VIP timing precision cannot represent.
- **Configuration.** Set `cfg.baud_rate` to 1,000,000,000,000. At 1 ps precision, the nominal period is one tick.
- **Expected behavior and diagnostics.** `UART_CFG_UNSUPPORTED` with message `cfg.baud_rate`. The configuration is invalid if the center sample cannot be distinguished from an edge.
- **Status.** **PASS**.

### H1-13 · `missing_parity`

- **Test** `uart_h1_test` with `UART_H1_CASE=missing_parity`.
- **Objective.** Require an explicit parity selection.
- **Configuration.** Omit `cfg.parity`.
- **Expected behavior and diagnostics.** `UART_CFG_REQUIRED` with message `cfg.parity`. NONE also requires an explicit selection.
- **Status.** **PASS**.

### H1-14 · `unsupported_parity`

- **Test** `uart_h1_test` with `UART_H1_CASE=unsupported_parity`.
- **Objective.** Reject a parity code outside the supported enum.
- **Configuration.** Set `cfg.parity = uart_parity_e'(99)`.
- **Expected behavior and diagnostics.** `UART_CFG_UNSUPPORTED` with message `cfg.parity`. This verifies rejection of an unsupported value supplied through a cast.
- **Status.** **PASS**.

### H1-15 · `missing_stop_bits`

- **Test** `uart_h1_test` with `UART_H1_CASE=missing_stop_bits`.
- **Objective.** Require an explicit STOP bit count.
- **Configuration.** Omit `cfg.stop_bits`.
- **Expected behavior and diagnostics.** `UART_CFG_REQUIRED` with message `cfg.stop_bits`. This prevents an implicit STOP length.
- **Status.** **PASS**.

### H1-16 · `invalid_stop_bits`

- **Test** `uart_h1_test` with `UART_H1_CASE=invalid_stop_bits`.
- **Objective.** Enforce the supported STOP bit counts.
- **Configuration.** Set `cfg.stop_bits = 3`.
- **Expected behavior and diagnostics.** `UART_CFG_INVALID` with message `cfg.stop_bits`. Only 1 and 2 are accepted.
- **Status.** **PASS**.

### H1-17 · `missing_sampling`

- **Test** `uart_h1_test` with `UART_H1_CASE=missing_sampling`.
- **Objective.** Require an explicit sampling strategy in ACTIVE mode.
- **Configuration.** Use ACTIVE mode and omit `cfg.sampling_strategy`, which retains `UNSET`.
- **Expected behavior and diagnostics.** `UART_CFG_REQUIRED` with message `cfg.sampling_strategy`. The sentinel enables no operational strategy.
- **Status.** **PASS**.

### H1-18 · `unsupported_sampling`

- **Test** `uart_h1_test` with `UART_H1_CASE=unsupported_sampling`.
- **Objective.** Reject a sampling strategy outside V1 in ACTIVE mode.
- **Configuration.** Use ACTIVE mode and set `cfg.sampling_strategy = uart_sampling_strategy_e'(99)`.
- **Expected behavior and diagnostics.** `UART_CFG_UNSUPPORTED` with message `cfg.sampling_strategy`. This check precedes creation of the driver, sequencer and monitor.
- **Status.** **PASS**.

### H1-19 · `missing_sampling_passive`

- **Test** `uart_h1_test` with `UART_H1_CASE=missing_sampling_passive`.
- **Objective.** Require an explicit sampling strategy in PASSIVE mode.
- **Configuration.** Use PASSIVE mode and omit `cfg.sampling_strategy`, which retains `UNSET`.
- **Expected behavior and diagnostics.** `UART_CFG_REQUIRED` with message `cfg.sampling_strategy`. The requirement applies to passive agents too.
- **Status.** **PASS**.

### H1-20 · `unsupported_sampling_passive`

- **Test** `uart_h1_test` with `UART_H1_CASE=unsupported_sampling_passive`.
- **Objective.** Reject a sampling strategy outside V1 in PASSIVE mode.
- **Configuration.** Use PASSIVE mode and set `cfg.sampling_strategy = uart_sampling_strategy_e'(99)`.
- **Expected behavior and diagnostics.** `UART_CFG_UNSUPPORTED` with message `cfg.sampling_strategy`. The configuration is rejected before the passive monitor is created.
- **Status.** **PASS**.

### H1-21 · `missing_checking`

- **Test** `uart_h1_test` with `UART_H1_CASE=missing_checking`.
- **Objective.** Require an explicit protocol checking setting.
- **Configuration.** Omit `cfg.checking`.
- **Expected behavior and diagnostics.** `UART_CFG_REQUIRED` with message `cfg.checking`. This distinguishes an omitted field from an explicit `UART_DISABLED`.
- **Status.** **PASS**.

### H1-22 · `missing_coverage`

- **Test** `uart_h1_test` with `UART_H1_CASE=missing_coverage`.
- **Objective.** Require an explicit coverage collection setting.
- **Configuration.** Omit `cfg.coverage`.
- **Expected behavior and diagnostics.** `UART_CFG_REQUIRED` with message `cfg.coverage`. Milestone 1 checks the configuration requirement. A later milestone verifies actual coverage collection.
- **Status.** **PASS**.

# Integration Manual — UART VIP V1

## Dependencies and scope

Milestones 1–3 require SystemVerilog, UVM 1.2, and Xcelium. Their self-contained fixtures require no DUT. Milestone 1 verifies configuration, topology, and connections. Milestone 2 checks transmission at the pin. Milestone 3 checks reception with an independent HDL source.

## Compile the reorganized library

Select SystemVerilog and UVM 1.2. Compile `src/uart_if.sv` before `src/uart_pkg.sv`. When compiling from the repository root, add `+incdir+src`. `uart_pkg.sv` imports `uvm_pkg`, includes the UVM macros, and resolves its headers by name within the package. Put the headers on the include path and compile only the `.sv` entry points.

Use the internal include order below. Tests and examples import `uart_pkg::*`.

1. `uart_types.svh`
2. `uart_agent_cfg.svh`
3. `uart_transaction.svh`
4. `uart_tx_helpers.svh`
5. `uart_sequencer.svh`
6. `uart_sequences.svh`
7. `uart_coverage.svh`
8. `uart_monitor.svh`
9. `uart_driver.svh`
10. `uart_agent.svh`

In EDA Playground, add the ten `.svh` files as **Testbench** tabs with those exact basenames. Also add `uart_if.sv`, `uart_pkg.sv`, and the sources for the selected run. The main tab includes the `.sv` sources in the order shown in each section. `uart_pkg.sv` includes the headers. Leave **Design** empty. [Adding files in EDA Playground](https://eda-playground.readthedocs.io/en/latest/settings.html#adding-files).

## Connect to a UVM environment

1. Instantiate one `uart_if` per connection and bind its `serial` port to the four-state HDL line. Assign one driver per line. For a TX/RX DUT, PASSIVE observes TX and ACTIVE connects to RX.
2. Pass the interface handle to the environment. Construct and populate a `uart_agent_cfg` before constructing the agent. Publish it under `cfg` at the exact instance path. The following fragment belongs in the parent's `build_phase` after obtaining `vif` from the top.

   ```systemverilog
   uart_agent_cfg cfg;
   cfg = uart_agent_cfg::type_id::create("cfg_rx");
   cfg.mode = UART_ACTIVE;
   cfg.vif = vif;
   cfg.data_bits = 8;
   cfg.baud_rate = 115200;
   cfg.parity = UART_PARITY_NONE;
   cfg.stop_bits = 1;
   cfg.sampling_strategy = CENTER_SAMPLE;
   cfg.checking = UART_DISABLED;
   cfg.coverage = UART_DISABLED;
   uvm_config_db #(uart_agent_cfg)::set(this, "uart_rx", "cfg", cfg);
   uart_rx = uart_agent::type_id::create("uart_rx", this);
   ```

3. In `connect_phase`, connect `uart_rx.analysis_port` to an environment subscriber when applicable. On an ACTIVE agent, `get_sequencer()` is available after build. The reference topology test exercises these connections without sending frames.

The interface and its modports are in `src/uart_if.sv`. `uart_pkg` declares `uart_agent_cfg`, `uart_agent`, `uart_tx_item`, `uart_observation`, their enums, and `uart_sequencer`. The top and test package provide a complete example of binding, paths, and subscription.

## Run milestone 1 on EDA Playground

1. Select **Verilog/SystemVerilog**, **UVM 1.2**, and **Cadence Xcelium**. Record the displayed version. EDA Playground selects the library. [EDA Playground settings](https://eda-playground.readthedocs.io/en/latest/settings.html).
2. Add the ten headers and the four files below as **Testbench** tabs using their basenames. Leave **Design** empty.

   | Repository file | EDA Playground tab |
   |---|---|
   | `src/uart_if.sv` | `uart_if.sv` |
   | `src/uart_pkg.sv` | `uart_pkg.sv` |
   | `tests/uart_h1_tests_pkg.sv` | `uart_h1_tests_pkg.sv` |
   | `fixtures/uart_h1_top.sv` | `uart_h1_top.sv` |

3. In the main **Testbench** tab, include each file once in this order.

   ```systemverilog
   `include "uart_if.sv"
   `include "uart_pkg.sv"
   `include "uart_h1_tests_pkg.sv"
   `include "uart_h1_top.sv"
   ```

4. Set **Compile Options** to `-top uart_h1_top` and **Run Options** to `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=valid`. The test is directed and needs no seed. Each run must name its scenario.
5. For all 21 negative cases in one simulation, use `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=negative`. Expect 21 `UART_H1_PASS` markers, each with `matches=1`, one `UART_H1_BATCH_PASS` with `passed=21 expected=21`, and zero `UVM_ERROR` and `UVM_FATAL`.
6. To reproduce a single case, set `UART_H1_CASE` to its name and check the exact name in `UART_H1_PASS`. See the [milestone 1 validation record](hito_1_validation.md) for the matrix, criteria, and status.

For `UART_CFG_REQUIRED`, check the key, path, and explicit value of the named field. Assign `CENTER_SAMPLE` to `cfg.sampling_strategy`. For an unsupported baud rate, check whether the format and rate allow distinct edges and centers at 1 ps precision. If `get_sequencer()` is rejected, confirm the agent is ACTIVE and its build succeeded.

## Transmit a plan from the test

In a test that builds `uart_rx` as ACTIVE, run `uart_tx_sequence` during `run_phase`. This example sends two 8-bit frames with a zero gap.

```systemverilog
uart_tx_sequence tx;
phase.raise_objection(this);
tx = uart_tx_sequence::type_id::create("tx");
tx.data_mode = UART_LIST;
tx.data_list = '{64'h58, 64'h96};
tx.inter_frame_delay = 0;
tx.injection = UART_LEGAL;
tx.start(uart_rx.get_sequencer());
phase.drop_objection(this);
```

`start()` returns when the last item and any recovery period finish. The sequence or driver can issue a fatal diagnostic for a contract violation. Use one driver per line. A custom sequence must set each `uart_tx_item`'s `data` and `injection` fields and manage the gap from the return of `finish_item()`.

## Run milestone 2 and repeat milestone 1

Select **Verilog/SystemVerilog**, **UVM 1.2**, and **Cadence Xcelium**. Leave **Design** empty. To run both milestones in one EDA Playground setup, add the ten headers and the source tabs below.

| Order | Repository file |
|---|---|
| 1 | `src/uart_if.sv` |
| 2 | `src/uart_pkg.sv` |
| 3 | `fixtures/uart_h2_probe.sv` |
| 4 | `tests/uart_h1_tests_pkg.sv` |
| 5 | `tests/uart_h2_tests_pkg.sv` |
| 6 | `fixtures/uart_h1_top.sv` |
| 7 | `fixtures/uart_h2_top.sv` |

In the main **Testbench** tab, include each file once by basename in table order. Keep the headers in separate tabs when validating the reorganized structure. Select one top per run.

| Batch | Compile Options | Run Options | Expected result |
|---|---|---|---|
| Driver and formats | `-top uart_h2_top -svseed 12345` | `+UVM_TESTNAME=uart_h2_test +UART_H2_CASE=positive` | 26 cases and `UART_H2_BATCH_PASS` with `batch=positive passed=26 expected=26`. |
| Rejected plans and items | `-top uart_h2_top -svseed 12345` | `+UVM_TESTNAME=uart_h2_test +UART_H2_CASE=negative` | 19 cases with `matches=1` each, and `UART_H2_BATCH_PASS` with `batch=negative passed=19 expected=19`. |
| Topology regression | `-top uart_h1_top` | `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=valid` | `UART_H1_PASS` for `valid`. |
| Configuration regression | `-top uart_h1_top` | `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=negative` | 21 individual results and `UART_H1_BATCH_PASS` with `passed=21 expected=21`. |

Expect zero UVM_ERROR and UVM_FATAL in the summaries of all four runs. The negative batch also reports the expected fatals caught by the test. The RANDOM case sets process seed 12345 before each of two sequences to compare traces within one simulation. See the [milestone 2 record](hito_2_validation.md) for case configurations and diagnostics.

All four runs were confirmed in Xcelium 25.03-s001 with UVM CDNS-1.2. All 45 milestone 2 cases and 22 milestone 1 regression cases passed.

## Connect the monitor

To observe an externally driven line, bind `uart_if` to the pin and set `cfg.mode = UART_PASSIVE`. Set the format, `CENTER_SAMPLE`, checking, and coverage explicitly. ACTIVE also publishes observations from its line. In `connect_phase`, connect `agent.analysis_port` to a UVM subscriber of `uart_observation`. Each publication represents a frame with confirmed START. Match the DUT and VIP formats.

## Run milestone 3 on EDA Playground

Select **Verilog/SystemVerilog**, **UVM 1.2**, and **Cadence Xcelium**. Leave **Design** empty. For the monitor alone, load the ten headers and the following **Testbench** sources in order.

1. `src/uart_if.sv`
2. `src/uart_pkg.sv`
3. `fixtures/uart_h3_source.sv`
4. `tests/uart_h3_tests_pkg.sv`
5. `fixtures/uart_h3_top.sv`

| Batch | Compile Options | Run Options | Expected result |
|---|---|---|---|
| Formats | `-top uart_h3_top -coverage u` | `+UVM_TESTNAME=uart_h3_test +UART_H3_CASE=formats` | `UART_H3_BATCH_PASS` with `batch=formats passed=18 expected=18`. |
| Edge cases and controls | `-top uart_h3_top -coverage u` | `+UVM_TESTNAME=uart_h3_test +UART_H3_CASE=edges` | `UART_H3_BATCH_PASS` with `batch=edges passed=13 expected=13`. |

`-coverage u` enables user covergroups in Xcelium. The directed batches require no seed. Expect zero uncaught warnings, errors, and fatals. See the [milestone 3 record](hito_3_validation.md) for scenario names and diagnostics.

With the milestone 3 version, both monitor batches and all four milestone 1 and 2 regression runs passed. Xcelium 25.03-s001 reported 31 new passes and 67 regression passes.

To repeat milestones 1 and 2 in a combined setup with three tops, preserve each milestone's relative source order and load `uart_if.sv` and `uart_pkg.sv` once. Run the four combinations in the milestone 2 table, selecting a single top per run.

## Integrate a UART TX/RX DUT

See the complete [UVM example](../examples/uart_h4_dut_example.sv) and [standalone echo DUT RTL](../examples/uart_echo_dut.sv). To adapt the setup, replace the DUT instance and preserve the serial pin contract and environment connections.

1. Connect one `uart_if` to DUT RX and another to TX. ACTIVE drives RX and the DUT drives TX. The example RX line uses a weak `tri1` pull-up so the DUT sees high idle before ACTIVE takes control.
2. Pass the virtual interfaces from the top module using `uvm_config_db #(virtual uart_if)`. Create a separate `uart_agent_cfg` for each endpoint. Set `mode`, `vif`, `data_bits`, `baud_rate`, `parity`, `stop_bits`, `sampling_strategy`, `checking`, and `coverage`. Use `UART_ACTIVE` on RX and `UART_PASSIVE` on TX.
3. Configure the DUT clock, reset, and format. The example uses 100 MHz and 16 cycles per bit for 8N1 at 6,250,000 baud. It releases reset at 100 ns and waits 200 ns in `run_phase` before sending. The synchronous echo supports one response in flight. Its 2 µs gap gives each response time to finish. Adapt the pacing, reset, and expectations to the target DUT.
4. Connect each `agent.analysis_port` to a subscriber in `connect_phase`. After reset, start `uart_tx_sequence` on `to_dut.get_sequencer()`. The `UART_LIST` example sends hex bytes `96`, `00`, `FF`, and `58`. Check the order, count, and status in both streams. The 4 µs wait after the last input allows the final echo to arrive and detects additional observations.

The example environment uses public configuration, sequencer, sequence, observation types, and analysis ports. Replacing the DUT affects the setup and DUT-specific verification logic.

## Run milestones 1–4 on EDA Playground

Select **Verilog/SystemVerilog**, **UVM 1.2**, and **Cadence Xcelium**. Leave **Design** empty and choose one top per run. For full refactoring validation, add the ten headers and the sources below as **Testbench** tabs. Include each source once by basename from the main tab in the order shown.

1. `src/uart_if.sv`, `src/uart_pkg.sv`.
2. `fixtures/uart_h2_probe.sv`, `fixtures/uart_h3_source.sv`.
3. `tests/uart_h1_tests_pkg.sv`, `tests/uart_h2_tests_pkg.sv`, `tests/uart_h3_tests_pkg.sv`, `tests/uart_h4_tests_pkg.sv`.
4. `fixtures/uart_h1_top.sv`, `fixtures/uart_h2_top.sv`, `fixtures/uart_h3_top.sv`, `fixtures/uart_h4_top.sv`.
5. `examples/uart_echo_dut.sv`, `examples/uart_h4_dut_example.sv`.

| Batch | Compile Options | Run Options | Expected marker |
|---|---|---|---|
| H1 topology | `-top uart_h1_top` | `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=valid` | `UART_H1_PASS`, 1 case |
| H1 rejections | `-top uart_h1_top` | `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=negative` | `UART_H1_BATCH_PASS`, 21/21 |
| H2 positive | `-top uart_h2_top -svseed 12345` | `+UVM_TESTNAME=uart_h2_test +UART_H2_CASE=positive` | `UART_H2_BATCH_PASS`, 26/26 |
| H2 negative | `-top uart_h2_top -svseed 12345` | `+UVM_TESTNAME=uart_h2_test +UART_H2_CASE=negative` | `UART_H2_BATCH_PASS`, 19/19 |
| H3 formats | `-top uart_h3_top -coverage u` | `+UVM_TESTNAME=uart_h3_test +UART_H3_CASE=formats` | `UART_H3_BATCH_PASS`, 18/18 |
| H3 edge cases | `-top uart_h3_top -coverage u` | `+UVM_TESTNAME=uart_h3_test +UART_H3_CASE=edges` | `UART_H3_BATCH_PASS`, 13/13 |
| H4 loopback and isolation | `-top uart_h4_top -coverage u -svseed 12345` | `+UVM_TESTNAME=uart_h4_test` | `UART_H4_BATCH_PASS`, 23/23 |
| H4 TX/RX example | `-top uart_h4_dut_top -coverage u` | `+UVM_TESTNAME=uart_example_test` | `UART_H4_DUT_PASS`, four inputs and four echoes |

Each batch must show its marker and finish with zero uncaught warnings, errors, and fatals. Independent validation and loopback complement one another. The [milestone 4 record](hito_4_validation.md) lists the 98 regression cases and 24 new cases.

All eight runs passed with the milestone 4 version in EDA Playground using Xcelium 25.03-s001 and UVM CDNS-1.2.

Keep the same tops, tests, options, and markers for the reorganized version. All eight runs passed 122/122 after splitting the headers. See [refactoring validation](refactoring_validation.md).

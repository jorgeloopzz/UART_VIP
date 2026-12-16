# UART Verification IP

Configurable and reusable UART Verification IP (VIP) based on SystemVerilog and UVM. The VIP drives and observes UART serial traffic in simulation. It connects to a design under test (DUT) through its serial pins, so the same library can be used with different DUTs and with multiple links in one testbench.

**Program once, configure many times.** Each agent instance has its own explicit configuration, state, and virtual interface binding.

## Key Features

- SystemVerilog with UVM 1.2 and a single public package, `uart_pkg`.
- One reusable agent class with ACTIVE and PASSIVE modes.
- 18 UART frame formats combining 7, 8, or 9 data bits, none/even/odd parity, and one or two stop bits.
- Configurable integer baud rate with 1 ps timing resolution.
- Fixed, list-based, and random stimulus, with configurable inter-frame delay.
- Independent serial monitoring with center sampling and optional protocol diagnostics.
- Parity and framing error injection, plus optional per-instance functional coverage.
- Multiple independently configured UART instances and a DUT-independent serial interface.

## UVM Testbench Architecture

![UART VIP Architecture](docs/images/uart_vip_architecture.png)

The **external testbench** owns the UVM test, any environment wrapper, the HDL top and DUT, and any subscribers or scoreboards that consume VIP observations. The **VIP** provides the UART interface, configuration and transaction types, the reusable sequence, and the agent with its sequencer, driver, monitor, and optional coverage collector.

| Flow | How it works |
|---|---|
| Configuration | The HDL top binds each serial line to an instance of `uart_if` and passes its virtual interface handle to UVM. The test or environment supplies a `uart_agent_cfg` per agent through `uvm_config_db`. The agent validates and copies it during build. |
| Stimulus | The test starts a `uart_tx_sequence` on an ACTIVE agent's sequencer. The driver receives `uart_tx_item` objects, validates their payloads, and drives the serial line through the virtual interface. |
| Observation | The monitor samples the serial line independently of the sequencer and driver. After accepting a START bit, it publishes a `uart_observation` through the agent's analysis port. External subscribers can compare observations with expected traffic. |
| Checking and coverage | The monitor classifies parity, framing, and unknown samples. Checking controls diagnostic reporting. When enabled, the coverage collector subscribes to the monitor and samples protocol coverpoints and crosses for that instance. |

An agent binds to one serial line. For a DUT with separate RX and TX pins, a typical testbench uses an ACTIVE agent to drive DUT RX and a PASSIVE agent to observe DUT TX. Assign a single driver to each line.

## UVM Component Hierarchy

Each agent instance uses one of these two component hierarchies. The testbench can place the agent directly under a test or under an environment.

```text
ACTIVE uart_agent
├── monitor                 uart_monitor
│   └── coverage_subscriber uart_coverage, when enabled
├── driver                  uart_driver
└── sequencer               uart_sequencer

PASSIVE uart_agent
└── monitor                 uart_monitor
    └── coverage_subscriber uart_coverage, when enabled
```

Configurations, sequences, and transactions are UVM objects. The analysis ports provide transaction-level connections. The DUT and `uart_if` instances belong to the HDL hierarchy.

## UART Configurability

The agent requires an explicit value for every field below. The configuration is fixed for the simulation after build.

| Agent configuration | Supported values | Description |
|---|---|---|
| `mode` | `UART_ACTIVE`, `UART_PASSIVE` | Selects the agent topology. |
| `vif` | Bound `virtual uart_if` | Connects the agent to its serial line. |
| `data_bits` | 7, 8, 9 | Width of the UART payload, transmitted LSB first. |
| `parity` | `UART_PARITY_NONE`, `UART_PARITY_EVEN`, `UART_PARITY_ODD` | Selects whether and how to add or check a parity bit. |
| `stop_bits` | 1, 2 | Number of stop bits. The monitor samples the center of each stop bit. |
| `baud_rate` | Positive integer baud | Accepted when every sample center remains strictly between its cell edges after rounding to the nearest 1 ps tick. |
| `sampling_strategy` | `CENTER_SAMPLE` | Takes one sample per cell. `UNSET` marks a missing selection. |
| `checking` | `UART_ENABLED`, `UART_DISABLED` | Controls diagnostic reports. Observation status fields are populated in either setting. |
| `coverage` | `UART_ENABLED`, `UART_DISABLED` | Controls creation of the per-instance functional coverage collector. |

| Stimulus option | Supported values | Description |
|---|---|---|
| `data_mode` | `UART_FIXED`, `UART_LIST`, `UART_RANDOM` | Selects repeated, ordered list, or random stimulus within the configured data width. |
| Payload | `fixed_data` for FIXED, nonempty `data_list` for LIST, generated values for RANDOM | Custom sequences supply `uart_tx_item.data` directly. The input type is unsigned, four-state, and 64 bits wide. The VIP validates known bits and range before narrowing the payload to the configured UART width. |
| `num_transactions` | Positive 32-bit count for FIXED or RANDOM | LIST derives its count from the list length. |
| `inter_frame_delay` | Nonnegative integer in 1 ps ticks, including zero | Required for sequences of two or more frames. Leave it unset for a single frame. |
| `injection` | `UART_LEGAL`, `UART_PARITY_ERROR`, `UART_FRAMING_ERROR` | Explicit for a reusable sequence or a custom item. Parity injection requires EVEN or ODD. Framing injection forces the final stop bit low and adds one high recovery bit before any configured gap. |

## Repository Structure

```text
UART/
├── AGENTS.md
├── README.md
├── src/
│   ├── uart_if.sv              # HDL serial interface
│   ├── uart_pkg.sv             # Public package and ordered includes
│   ├── uart_types.svh
│   ├── uart_agent_cfg.svh
│   ├── uart_transaction.svh
│   ├── uart_tx_helpers.svh
│   ├── uart_sequencer.svh
│   ├── uart_sequences.svh
│   ├── uart_coverage.svh
│   ├── uart_monitor.svh
│   ├── uart_driver.svh
│   └── uart_agent.svh
├── fixtures/
│   ├── uart_h1_top.sv
│   ├── uart_h2_top.sv
│   ├── uart_h2_probe.sv         # Independent serial-line checker
│   ├── uart_h3_top.sv
│   ├── uart_h3_source.sv        # Independent serial stimulus source
│   └── uart_h4_top.sv           # Multi-instance loopback testbench
├── tests/
│   ├── uart_h1_tests_pkg.sv
│   ├── uart_h2_tests_pkg.sv
│   ├── uart_h3_tests_pkg.sv
│   └── uart_h4_tests_pkg.sv
├── examples/
│   ├── uart_echo_dut.sv         # Standalone 8N1 echo DUT
│   └── uart_h4_dut_example.sv   # UVM integration through the public API
└── docs/
    ├── UART_VIP_CODEX.md
    ├── architecture_manual.md
    ├── user_manual.md
    ├── integration_manual.md
    ├── hito_1_validation.md
    ├── hito_2_validation.md
    ├── hito_3_validation.md
    ├── hito_4_validation.md
    ├── refactoring_validation.md
    └── images/
        └── uart_vip_architecture.png
```

## Getting Started

Enable UVM 1.2, add `src/` to the include path (`+incdir+src` when compiling from the repository root), and compile `src/uart_if.sv` before `src/uart_pkg.sv`. The package includes its own headers. Compile the external testbench after the package and import `uvm_pkg::*` and `uart_pkg::*` where needed.

The following excerpts use an ACTIVE endpoint connected to a DUT RX line configured for **8N1 at 115,200 baud**. Adapt the topology, baud rate, reset timing, and stimulus to your DUT.

**HDL top.** Connect the same net to the DUT's RX pin and publish the interface to the UVM test.

```systemverilog
import uvm_pkg::*;

tri1 dut_rx;
uart_if rx_endpoint(dut_rx);

initial begin
  uvm_config_db #(virtual uart_if)::set(null, "uvm_test_top",
                                       "dut_rx", rx_endpoint);
  run_test();
end
```

**UVM test.** Define a subscriber in the test package after importing both packages.

```systemverilog
class rx_observer extends uvm_subscriber #(uart_observation);
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void write(uart_observation t);
    $display("UART data=%h parity=%0d framing_error=%b unknown=%b",
             t.data, t.parity_result, t.framing_error, t.unknown_sample);
  endfunction
endclass
```

Declare `uart_agent to_dut;` and `rx_observer observed;` as test members. In `build_phase`, configure the agent before creating it.

```systemverilog
uart_agent_cfg cfg;
cfg = new("cfg");
if (!uvm_config_db #(virtual uart_if)::get(this, "", "dut_rx", cfg.vif))
  uvm_report_fatal("UART_SETUP", "Missing DUT RX interface");
cfg.mode = UART_ACTIVE;
cfg.data_bits = 8;
cfg.baud_rate = 115200;
cfg.parity = UART_PARITY_NONE;
cfg.stop_bits = 1;
cfg.sampling_strategy = CENTER_SAMPLE;
cfg.checking = UART_ENABLED;
cfg.coverage = UART_DISABLED;
uvm_config_db #(uart_agent_cfg)::set(this, "to_dut", "cfg", cfg);
to_dut = uart_agent::type_id::create("to_dut", this);
observed = new("observed", this);
```

In `connect_phase`, call `to_dut.analysis_port.connect(observed.analysis_export)`. Start the sequence in `run_phase` after the DUT is ready.

```systemverilog
uart_tx_sequence tx;
phase.raise_objection(this);
tx = uart_tx_sequence::type_id::create("tx");
tx.data_mode = UART_LIST;
tx.data_list = '{64'h58, 64'h96};
tx.inter_frame_delay = 0;
tx.injection = UART_LEGAL;
tx.start(to_dut.get_sequencer());
phase.drop_objection(this);
```

For DUT TX observation, bind a second interface to that line and configure a second agent as `UART_PASSIVE`. See the complete [TX/RX integration example](examples/uart_h4_dut_example.sv), the [User Manual](docs/user_manual.md), and the [Integration Manual](docs/integration_manual.md).

## Verification and Validation

The verification plan checks configuration and topology, then validates the driver and monitor independently. A serial probe checks the driver's waveform and timing. A separate HDL stimulus source exercises the monitor. Loopback and the external DUT example check integration, including observation order and count, expected errors, and isolation between links.

| Milestone | Purpose | Documented result |
|---|---|---:|
| [1. Configuration and topology](docs/hito_1_validation.md) | ACTIVE/PASSIVE construction, connections, and configuration rejection | 22/22 |
| [2. Driver](docs/hito_2_validation.md) | Transmission, sequences, timing, injection, and invalid stimulus rejection | 45/45 |
| [3. Monitor](docs/hito_3_validation.md) | Independent decoding, protocol checking, and coverage behavior | 31/31 |
| [4. Integration](docs/hito_4_validation.md) | Format regression, concurrent loopback, instance isolation, and DUT TX/RX | 24/24 |

The recorded V1 regression passed **122/122 test cases** across eight simulator runs. The same regression passed **122/122 after splitting the package into component headers**. These counts describe test outcomes. Functional coverage is collected separately in protocol bins and crosses. [Refactoring validation](docs/refactoring_validation.md).

## Documentation

| Document | Purpose |
|---|---|
| [V1 Technical Contract](docs/UART_VIP_CODEX.md) | Scope, public API, protocol rules, and acceptance criteria. |
| [Architecture Manual](docs/architecture_manual.md) | Component responsibilities, topology, timing, and internal flows. |
| [User Manual](docs/user_manual.md) | Configuration options, stimulus, checking, coverage, and limits. |
| [Integration Manual](docs/integration_manual.md) | Compile order, interface binding, DUT example, and reproducible EDA Playground runs. |
| [Milestone 1](docs/hito_1_validation.md), [Milestone 2](docs/hito_2_validation.md), [Milestone 3](docs/hito_3_validation.md), [Milestone 4](docs/hito_4_validation.md) | Scenario definitions, acceptance criteria, and recorded results. |
| [Refactoring Validation](docs/refactoring_validation.md) | Before-and-after source organization and regression results. |

## Requirements and Compatibility

The VIP requires a SystemVerilog simulator with UVM 1.2 support and functional coverage support when collecting coverage. The documented validation environment is **Cadence Xcelium 25.03-s001 on EDA Playground with UVM CDNS-1.2**. The project uses standard SystemVerilog and UVM constructs. Compatibility with other simulators remains unverified.

## License

A licensing decision is pending.

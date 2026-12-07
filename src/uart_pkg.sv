package uart_pkg;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  typedef enum int {UART_MODE_UNSET, UART_ACTIVE, UART_PASSIVE} uart_mode_e;
  typedef enum int {
    UART_PARITY_UNSET, UART_PARITY_NONE, UART_PARITY_EVEN, UART_PARITY_ODD
  } uart_parity_e;
  typedef enum int {UNSET, CENTER_SAMPLE} uart_sampling_strategy_e;
  typedef enum int {UART_SWITCH_UNSET, UART_DISABLED, UART_ENABLED} uart_switch_e;
  typedef enum int {
    UART_DATA_MODE_UNSET, UART_FIXED, UART_LIST, UART_RANDOM
  } uart_data_mode_e;
  typedef enum int {
    UART_INJECTION_UNSET, UART_LEGAL, UART_PARITY_ERROR, UART_FRAMING_ERROR
  } uart_injection_e;
  typedef enum int {
    UART_PARITY_NOT_APPLICABLE, UART_PARITY_OK,
    UART_PARITY_MISMATCH, UART_PARITY_INDETERMINATE
  } uart_parity_result_e;

  // Packed logic is unsigned unless declared signed.
  typedef logic [63:0] uart_input_data_t;
  typedef logic [8:0] uart_observed_data_t;

  class uart_agent_cfg extends uvm_object;
    `uvm_object_utils(uart_agent_cfg)

    uart_mode_e mode = UART_MODE_UNSET;
    virtual uart_if vif;
    logic [31:0] data_bits = 'x;
    logic [63:0] baud_rate = 'x;
    uart_parity_e parity = UART_PARITY_UNSET;
    logic [31:0] stop_bits = 'x;
    uart_sampling_strategy_e sampling_strategy = UNSET;
    uart_switch_e checking = UART_SWITCH_UNSET;
    uart_switch_e coverage = UART_SWITCH_UNSET;

    localparam longint unsigned TICKS_PER_SECOND = 64'd1000000000000;

    function new(string name = "uart_agent_cfg");
      super.new(name);
    endfunction

    // Return an empty ID on success and a field path on failure.
    function string validate(output string field);
      field = "mode";
      if (mode == UART_MODE_UNSET)
        return "UART_CFG_REQUIRED";
      if ((mode inside {UART_ACTIVE, UART_PASSIVE}) !== 1'b1)
        return "UART_CFG_UNSUPPORTED";

      field = "vif";
      if (vif == null)
        return "UART_CFG_REQUIRED";

      field = "data_bits";
      if (data_bits === 'x)
        return "UART_CFG_REQUIRED";
      if ($isunknown(data_bits) || !(data_bits inside {[7:9]}))
        return "UART_CFG_INVALID";

      field = "baud_rate";
      if (baud_rate === 'x)
        return "UART_CFG_REQUIRED";
      if ($isunknown(baud_rate) || baud_rate == 0)
        return "UART_CFG_INVALID";

      field = "parity";
      if (parity == UART_PARITY_UNSET)
        return "UART_CFG_REQUIRED";
      if ((parity inside {UART_PARITY_NONE, UART_PARITY_EVEN, UART_PARITY_ODD}) !== 1'b1)
        return "UART_CFG_UNSUPPORTED";

      field = "stop_bits";
      if (stop_bits === 'x)
        return "UART_CFG_REQUIRED";
      if ($isunknown(stop_bits) || !(stop_bits inside {1, 2}))
        return "UART_CFG_INVALID";

      field = "sampling_strategy";
      if (sampling_strategy == UNSET)
        return "UART_CFG_REQUIRED";
      if (sampling_strategy !== CENTER_SAMPLE)
        return "UART_CFG_UNSUPPORTED";

      field = "checking";
      if (checking == UART_SWITCH_UNSET)
        return "UART_CFG_REQUIRED";
      if ((checking inside {UART_DISABLED, UART_ENABLED}) !== 1'b1)
        return "UART_CFG_UNSUPPORTED";

      field = "coverage";
      if (coverage == UART_SWITCH_UNSET)
        return "UART_CFG_REQUIRED";
      if ((coverage inside {UART_DISABLED, UART_ENABLED}) !== 1'b1)
        return "UART_CFG_UNSUPPORTED";

      field = "baud_rate";
      if (!frame_timing_is_representable())
        return "UART_CFG_UNSUPPORTED";

      field = "";
      return "";
    endfunction

    local function bit frame_timing_is_representable();
      int unsigned frame_bits;
      longint unsigned left_edge;
      longint unsigned center;
      longint unsigned right_edge;

      // Below one tick per bit there cannot be distinct edges and centers.
      // This also bounds the denominator and all intermediate arithmetic.
      if (baud_rate > TICKS_PER_SECOND)
        return 0;

      frame_bits = 1 + data_bits + int'(parity != UART_PARITY_NONE) + stop_bits;
      left_edge = 0;
      for (int unsigned cell_index = 0; cell_index < frame_bits; cell_index++) begin
        center = rounded_tick(2 * cell_index + 1);
        right_edge = rounded_tick(2 * cell_index + 2);
        if (!(left_edge < center && center < right_edge))
          return 0;
        left_edge = right_edge;
      end
      return 1;
    endfunction

    local function longint unsigned rounded_tick(int unsigned half_bits);
      // Nearest tick from the frame origin, with ties rounded up.
      return (half_bits * TICKS_PER_SECOND + baud_rate) / (2 * baud_rate);
    endfunction

    virtual function void do_copy(uvm_object rhs);
      uart_agent_cfg source;

      if (!$cast(source, rhs)) begin
        `uvm_fatal("UART_CFG_COPY", "Expected a uart_agent_cfg source")
        return;
      end
      super.do_copy(rhs);
      mode = source.mode;
      vif = source.vif;
      data_bits = source.data_bits;
      baud_rate = source.baud_rate;
      parity = source.parity;
      stop_bits = source.stop_bits;
      sampling_strategy = source.sampling_strategy;
      checking = source.checking;
      coverage = source.coverage;
    endfunction
  endclass

  class uart_tx_item extends uvm_sequence_item;
    `uvm_object_utils(uart_tx_item)

    uart_input_data_t data;
    uart_injection_e injection = UART_INJECTION_UNSET;

    function new(string name = "uart_tx_item");
      super.new(name);
    endfunction
  endclass

  class uart_observation extends uvm_sequence_item;
    `uvm_object_utils(uart_observation)

    uart_observed_data_t data;
    int unsigned data_bits;
    time start_time;
    time last_sample_time;
    uart_parity_result_e parity_result;
    bit framing_error;
    bit unknown_sample;

    function new(string name = "uart_observation");
      super.new(name);
    endfunction
  endclass

  typedef uvm_sequencer #(uart_tx_item) uart_sequencer;

  class uart_monitor extends uvm_monitor;
    `uvm_component_utils(uart_monitor)

    virtual uart_if.monitor vif;
    uvm_analysis_port #(uart_observation) analysis_port;

    function new(string name, uvm_component parent);
      super.new(name, parent);
      analysis_port = new("analysis_port", this);
    endfunction
  endclass

  class uart_driver extends uvm_driver #(uart_tx_item);
    `uvm_component_utils(uart_driver)

    virtual uart_if.driver vif;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
  endclass

  class uart_agent extends uvm_agent;
    `uvm_component_utils(uart_agent)

    uvm_analysis_port #(uart_observation) analysis_port;
    local uart_agent_cfg cfg;
    local uart_monitor monitor;
    local uart_driver driver;
    local uart_sequencer sequencer;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
      uart_agent_cfg supplied_cfg;
      string field;
      string report_id;

      super.build_phase(phase);
      if (!uvm_config_db #(uart_agent_cfg)::get(this, "", "cfg", supplied_cfg) ||
          supplied_cfg == null) begin
        `uvm_fatal("UART_CFG_REQUIRED", "cfg")
        return;
      end

      cfg = new("cfg_snapshot");
      cfg.copy(supplied_cfg);
      report_id = cfg.validate(field);
      if (report_id != "") begin
        cfg = null;
        `uvm_fatal(report_id, {"cfg.", field})
        return;
      end

      analysis_port = new("analysis_port", this);
      monitor = uart_monitor::type_id::create("monitor", this);
      monitor.vif = cfg.vif;
      if (cfg.mode == UART_ACTIVE) begin
        driver = uart_driver::type_id::create("driver", this);
        driver.vif = cfg.vif;
        sequencer = uart_sequencer::type_id::create("sequencer", this);
      end
    endfunction

    virtual function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      // A test report catcher may allow a rejected build to return.
      if (cfg == null)
        return;

      monitor.analysis_port.connect(analysis_port);
      if (cfg.mode == UART_ACTIVE)
        driver.seq_item_port.connect(sequencer.seq_item_export);
    endfunction

    virtual function uvm_active_passive_enum get_is_active();
      if (cfg == null) begin
        `uvm_fatal("UART_AGENT_NOT_CONFIGURED", "Mode is available after successful build")
        return uvm_active_passive_enum'('x);
      end
      if (cfg.mode == UART_ACTIVE)
        return UVM_ACTIVE;
      return UVM_PASSIVE;
    endfunction

    function uart_sequencer get_sequencer();
      if (sequencer == null) begin
        `uvm_fatal("UART_SEQUENCER_UNAVAILABLE",
                   "A sequencer is available after a successful ACTIVE build")
        return null;
      end
      return sequencer;
    endfunction
  endclass
endpackage

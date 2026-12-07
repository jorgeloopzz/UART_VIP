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

  localparam longint unsigned UART_TICKS_PER_SECOND = 64'd1000000000000;
  localparam time UART_MAX_TICK = 64'hffffffffffffffff;

  function automatic time uart_rounded_tick(int unsigned half_bits, longint unsigned baud_rate);
    // Absolute offset from the frame origin, nearest tick with ties rounded up.
    return (half_bits * UART_TICKS_PER_SECOND + baud_rate) / (2 * baud_rate);
  endfunction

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
      if (baud_rate > UART_TICKS_PER_SECOND)
        return 0;

      frame_bits = 1 + data_bits + int'(parity != UART_PARITY_NONE) + stop_bits;
      left_edge = 0;
      for (int unsigned cell_index = 0; cell_index < frame_bits; cell_index++) begin
        center = uart_rounded_tick(2 * cell_index + 1, baud_rate);
        right_edge = uart_rounded_tick(2 * cell_index + 2, baud_rate);
        if (!(left_edge < center && center < right_edge))
          return 0;
        left_edge = right_edge;
      end
      return 1;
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

  typedef struct packed {
    int unsigned data_bits;
    longint unsigned baud_rate;
    uart_parity_e parity;
    int unsigned stop_bits;
  } uart_tx_format_t;

  function automatic time uart_emission_ticks(uart_tx_format_t fmt, uart_injection_e injection);
    int unsigned cells;
    cells = 1 + fmt.data_bits + int'(fmt.parity != UART_PARITY_NONE) + fmt.stop_bits;
    if (injection == UART_FRAMING_ERROR)
      cells++;
    return uart_rounded_tick(2 * cells, fmt.baud_rate);
  endfunction

  function automatic string uart_injection_issue(uart_injection_e injection, uart_parity_e parity);
    if (injection === UART_INJECTION_UNSET)
      return "UART_TX_REQUIRED";
    if ((injection inside {UART_LEGAL, UART_PARITY_ERROR, UART_FRAMING_ERROR}) !== 1'b1)
      return "UART_TX_INVALID";
    if (injection == UART_PARITY_ERROR && parity == UART_PARITY_NONE)
      return "UART_TX_PARITY_UNAVAILABLE";
    return "";
  endfunction

  function automatic string uart_data_issue(uart_input_data_t data, int unsigned data_bits);
    if ($isunknown(data))
      return "UART_TX_DATA_UNKNOWN";
    if ((data >> data_bits) != 0)
      return "UART_TX_DATA_RANGE";
    return "";
  endfunction

  class uart_sequencer extends uvm_sequencer #(uart_tx_item);
    `uvm_component_utils(uart_sequencer)

    local uart_agent_cfg cfg;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if (!uvm_config_db #(uart_agent_cfg)::get(this, "", "agent_snapshot", cfg) || cfg == null)
        `uvm_fatal("UART_TX_SEQUENCER", "The UART sequencer requires its agent snapshot")
    endfunction

    function uart_tx_format_t tx_format();
      return '{cfg.data_bits, cfg.baud_rate, cfg.parity, cfg.stop_bits};
    endfunction

    function time initial_idle_ticks();
      if (cfg.vif.drive_enabled)
        return 0;
      return uart_rounded_tick(2, cfg.baud_rate);
    endfunction
  endclass

  class uart_tx_sequence extends uvm_sequence #(uart_tx_item);
    `uvm_object_utils(uart_tx_sequence)

    uart_data_mode_e data_mode = UART_DATA_MODE_UNSET;
    uart_input_data_t fixed_data = 'x;
    uart_input_data_t data_list[$];
    logic [31:0] num_transactions = 'x;
    logic [63:0] inter_frame_delay = 'x;
    uart_injection_e injection = UART_INJECTION_UNSET;

    function new(string name = "uart_tx_sequence");
      super.new(name);
    endfunction

    local function string validate_plan(uart_tx_format_t fmt, output int unsigned count,
                                        output string field);
      string issue;

      field = "data_mode";
      if (data_mode === UART_DATA_MODE_UNSET)
        return "UART_TX_REQUIRED";
      if ((data_mode inside {UART_FIXED, UART_LIST, UART_RANDOM}) !== 1'b1)
        return "UART_TX_INVALID";

      field = "injection";
      issue = uart_injection_issue(injection, fmt.parity);
      if (issue != "")
        return issue;

      if (data_mode == UART_LIST) begin
        field = "num_transactions";
        if (num_transactions !== 'x)
          return "UART_TX_NOT_APPLICABLE";
        field = "data_list";
        if (data_list.size() == 0)
          return "UART_TX_REQUIRED";
        count = data_list.size();
      end else begin
        field = "num_transactions";
        if (num_transactions === 'x)
          return "UART_TX_REQUIRED";
        if ($isunknown(num_transactions) || num_transactions == 0)
          return "UART_TX_INVALID";
        field = "data_list";
        if (data_list.size() != 0)
          return "UART_TX_NOT_APPLICABLE";
        count = num_transactions;
      end

      field = "inter_frame_delay";
      if (count > 1) begin
        if (inter_frame_delay === 'x)
          return "UART_TX_REQUIRED";
        if ($isunknown(inter_frame_delay))
          return "UART_TX_INVALID";
      end else if (inter_frame_delay !== 'x) begin
        return "UART_TX_NOT_APPLICABLE";
      end

      field = "fixed_data";
      if (data_mode == UART_FIXED) begin
        if (fixed_data === 'x)
          return "UART_TX_REQUIRED";
        return uart_data_issue(fixed_data, fmt.data_bits);
      end
      if (fixed_data !== 'x)
        return "UART_TX_NOT_APPLICABLE";

      foreach (data_list[index]) begin
        issue = uart_data_issue(data_list[index], fmt.data_bits);
        if (issue != "") begin
          field = $sformatf("data_list[%0d]", index);
          return issue;
        end
      end
      return "";
    endfunction

    local function bit plan_fits(time idle_ticks, time frame_ticks, int unsigned count);
      time available;
      available = UART_MAX_TICK - $time;
      if (idle_ticks > available)
        return 0;
      available -= idle_ticks;
      if (count > available / frame_ticks)
        return 0;
      available -= count * frame_ticks;
      if (count == 1)
        return 1;
      return inter_frame_delay <= available / (count - 1);
    endfunction

    virtual task body();
      uart_sequencer uart_sqr;
      uart_tx_format_t fmt;
      int unsigned count;
      string field;
      string issue;
      uart_tx_item request;

      if (!$cast(uart_sqr, get_sequencer()) || uart_sqr == null) begin
        `uvm_fatal("UART_TX_SEQUENCER", "uart_tx_sequence requires a UART sequencer")
        return;
      end
      fmt = uart_sqr.tx_format();
      issue = validate_plan(fmt, count, field);
      if (issue != "") begin
        `uvm_fatal(issue, field)
        return;
      end

      lock(uart_sqr);
      if (!plan_fits(uart_sqr.initial_idle_ticks(), uart_emission_ticks(fmt, injection), count)) begin
        unlock(uart_sqr);
        `uvm_fatal("UART_TX_TIME_OVERFLOW", "schedule")
        return;
      end
      for (int unsigned index = 0; index < count; index++) begin
        if (index != 0 && inter_frame_delay != 0)
          #(inter_frame_delay);
        request = uart_tx_item::type_id::create("request");
        start_item(request);
        case (data_mode)
          UART_FIXED:  request.data = fixed_data;
          UART_LIST:   request.data = data_list[index];
          UART_RANDOM: request.data = uart_input_data_t'($urandom_range((1 << fmt.data_bits) - 1, 0));
        endcase
        request.injection = injection;
        finish_item(request);
      end
      unlock(uart_sqr);
    endtask
  endclass

  class uart_coverage extends uvm_subscriber #(uart_observation);
    `uvm_component_utils(uart_coverage)

    uart_parity_e parity;
    int unsigned stop_bits;

    covergroup receive_cg with function sample(int unsigned width,
                                               uart_parity_e configured_parity,
                                               int unsigned stops,
                                               uart_parity_result_e parity_status,
                                               bit [2:0] result_flags,
                                               int unsigned data_kind);
      option.per_instance = 1;
      width_cp: coverpoint width {
        bins widths[] = {7, 8, 9};
      }
      parity_cp: coverpoint configured_parity {
        bins none = {UART_PARITY_NONE};
        bins even_odd[] = {UART_PARITY_EVEN, UART_PARITY_ODD};
      }
      stop_cp: coverpoint stops {
        bins stop_lengths[] = {1, 2};
      }
      parity_status_cp: coverpoint parity_status {
        bins na = {UART_PARITY_NOT_APPLICABLE};
        bins checked[] = {UART_PARITY_OK, UART_PARITY_MISMATCH, UART_PARITY_INDETERMINATE};
      }
      result_cp: coverpoint result_flags {
        bins valid_frame = {0};
        bins unknown_only = {1};
        bins framing_only = {2};
        bins parity_only = {4};
        bins combined = {3, 5, 6, 7};
      }
      valid_data_cp: coverpoint data_kind iff (result_flags == 0) {
        bins zero_data = {0};
        bins all_ones = {1};
        bins other = {2};
      }
      format_cross: cross width_cp, parity_cp, stop_cp;
      parity_cross: cross parity_cp, parity_status_cp {
        ignore_bins absent_check =
          binsof(parity_cp) intersect {UART_PARITY_NONE} &&
          binsof(parity_status_cp) intersect {UART_PARITY_OK, UART_PARITY_MISMATCH,
                                            UART_PARITY_INDETERMINATE};
        ignore_bins unexpected_na =
          binsof(parity_cp) intersect {UART_PARITY_EVEN, UART_PARITY_ODD} &&
          binsof(parity_status_cp) intersect {UART_PARITY_NOT_APPLICABLE};
      }
    endgroup

    function new(string name, uvm_component parent);
      super.new(name, parent);
      receive_cg = new();
      receive_cg.set_inst_name(get_full_name());
    endfunction

    virtual function void write(uart_observation t);
      bit [2:0] result_flags;
      int unsigned data_kind;
      if (t == null || (t.data_bits inside {[7:9]}) !== 1'b1)
        return;
      result_flags = {(t.parity_result inside {UART_PARITY_MISMATCH, UART_PARITY_INDETERMINATE}),
                      t.framing_error, t.unknown_sample};
      if (t.data == 0)
        data_kind = 0;
      else if (int'(t.data) == (1 << t.data_bits) - 1)
        data_kind = 1;
      else
        data_kind = 2;
      receive_cg.sample(t.data_bits, parity, stop_bits, t.parity_result, result_flags, data_kind);
    endfunction
  endclass

  class uart_monitor extends uvm_monitor;
    `uvm_component_utils(uart_monitor)

    virtual uart_if.monitor vif;
    uvm_analysis_port #(uart_observation) analysis_port;
    uart_tx_format_t fmt;
    uart_sampling_strategy_e sampling_strategy;
    uart_switch_e checking;
    uart_switch_e coverage;
    local uart_coverage coverage_subscriber;

    function new(string name, uvm_component parent);
      super.new(name, parent);
      analysis_port = new("analysis_port", this);
    endfunction

    virtual function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if (coverage == UART_ENABLED) begin
        coverage_subscriber = uart_coverage::type_id::create("coverage_subscriber", this);
        coverage_subscriber.parity = fmt.parity;
        coverage_subscriber.stop_bits = fmt.stop_bits;
      end
    endfunction

    virtual function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      if (coverage_subscriber != null)
        analysis_port.connect(coverage_subscriber.analysis_export);
    endfunction

    local task sample_cell(time origin, int unsigned cell_index, output logic sample_value);
      time target_tick;
      case (sampling_strategy)
        CENTER_SAMPLE: begin
          target_tick = origin + uart_rounded_tick(2 * cell_index + 1, fmt.baud_rate);
          #(target_tick - $time);
          sample_value = vif.serial;
        end
        default: `uvm_fatal("UART_RX_SAMPLING", "Monitor received an invalid sampling strategy")
      endcase
    endtask

    local task receive_frame(time origin, output bit accepted, output logic level);
      uart_observation observation;
      logic expected_parity;
      int unsigned cell_index;

      accepted = 0;
      sample_cell(origin, 0, level);
      if (level !== 1'b0) begin
        if (checking == UART_ENABLED)
          `uvm_warning("UART_RX_START_REJECTED", "start")
        return;
      end
      accepted = 1;

      observation = uart_observation::type_id::create("observation");
      observation.start_time = origin;
      observation.data_bits = fmt.data_bits;
      observation.data = '0;
      observation.parity_result = UART_PARITY_NOT_APPLICABLE;
      expected_parity = (fmt.parity == UART_PARITY_ODD);
      cell_index = 1;
      for (int unsigned data_index = 0; data_index < fmt.data_bits; data_index++) begin
        sample_cell(origin, cell_index++, level);
        observation.data[data_index] = level;
        observation.unknown_sample |= $isunknown(level);
        expected_parity ^= level;
      end
      if (fmt.parity != UART_PARITY_NONE) begin
        sample_cell(origin, cell_index++, level);
        observation.unknown_sample |= $isunknown(level);
        if ($isunknown({expected_parity, level}))
          observation.parity_result = UART_PARITY_INDETERMINATE;
        else if (level != expected_parity)
          observation.parity_result = UART_PARITY_MISMATCH;
        else
          observation.parity_result = UART_PARITY_OK;
      end
      repeat (fmt.stop_bits) begin
        sample_cell(origin, cell_index++, level);
        observation.framing_error |= (level !== 1'b1);
        observation.unknown_sample |= $isunknown(level);
      end
      observation.last_sample_time = $time;

      if (checking == UART_ENABLED) begin
        if (observation.parity_result inside {UART_PARITY_MISMATCH, UART_PARITY_INDETERMINATE})
          `uvm_warning("UART_RX_PARITY", "parity")
        if (observation.framing_error)
          `uvm_warning("UART_RX_STOP", "stop")
        if (observation.unknown_sample)
          `uvm_warning("UART_RX_UNKNOWN", "sample")
      end
      analysis_port.write(observation);
    endtask

    virtual task run_phase(uvm_phase phase);
      logic previous;
      logic current_level;
      time origin;
      time frame_ticks;
      time earliest_start;
      bit accepted;

      frame_ticks = uart_emission_ticks(fmt, UART_LEGAL);
      previous = vif.serial;
      earliest_start = 0;
      forever begin
        @(vif.serial);
        current_level = vif.serial;
        if (previous === 1'b1 && current_level === 1'b0 && $time >= earliest_start) begin
          origin = $time;
          if (frame_ticks > UART_MAX_TICK - origin)
            `uvm_fatal("UART_RX_TIME_OVERFLOW", "frame")
          receive_frame(origin, accepted, current_level);
          if (accepted)
            earliest_start = origin + frame_ticks;
        end
        previous = current_level;
      end
    endtask
  endclass

  class uart_driver extends uvm_driver #(uart_tx_item);
    `uvm_component_utils(uart_driver)

    virtual uart_if.driver vif;
    uart_tx_format_t fmt;
    local bit started;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual task run_phase(uvm_phase phase);
      uart_tx_item request;
      forever begin
        seq_item_port.get_next_item(request);
        send(request);
        seq_item_port.item_done();
      end
    endtask

    local task send(uart_tx_item request);
      string issue;
      time startup_ticks;
      time duration_ticks;
      time previous_tick;
      time next_tick;
      bit cells[$];
      bit parity_bit;

      if (request == null) begin
        `uvm_fatal("UART_TX_REQUIRED", "item")
        return;
      end
      issue = uart_injection_issue(request.injection, fmt.parity);
      if (issue != "") begin
        `uvm_fatal(issue, "injection")
        return;
      end
      issue = uart_data_issue(request.data, fmt.data_bits);
      if (issue != "") begin
        `uvm_fatal(issue, "data")
        return;
      end
      startup_ticks = started ? 0 : uart_rounded_tick(2, fmt.baud_rate);
      duration_ticks = uart_emission_ticks(fmt, request.injection);
      if (startup_ticks + duration_ticks > UART_MAX_TICK - $time) begin
        `uvm_fatal("UART_TX_TIME_OVERFLOW", "frame")
        return;
      end

      cells.push_back(1'b0);
      parity_bit = (fmt.parity == UART_PARITY_ODD);
      for (int unsigned index = 0; index < fmt.data_bits; index++) begin
        cells.push_back(request.data[index]);
        parity_bit ^= request.data[index];
      end
      if (fmt.parity != UART_PARITY_NONE)
        cells.push_back(parity_bit ^ (request.injection == UART_PARITY_ERROR));
      for (int unsigned index = 1; index <= fmt.stop_bits; index++)
        cells.push_back(!(index == fmt.stop_bits && request.injection == UART_FRAMING_ERROR));
      if (request.injection == UART_FRAMING_ERROR)
        cells.push_back(1'b1);

      if (!started) begin
        vif.drive_value = 1'b1;
        vif.drive_enabled = 1'b1;
        started = 1;
        #(startup_ticks);
      end
      previous_tick = 0;
      foreach (cells[index]) begin
        vif.drive_value = cells[index];
        next_tick = uart_rounded_tick(2 * (index + 1), fmt.baud_rate);
        #(next_tick - previous_tick);
        previous_tick = next_tick;
      end
      vif.drive_value = 1'b1;
    endtask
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
      monitor.fmt = '{cfg.data_bits, cfg.baud_rate, cfg.parity, cfg.stop_bits};
      monitor.sampling_strategy = cfg.sampling_strategy;
      monitor.checking = cfg.checking;
      monitor.coverage = cfg.coverage;
      if (cfg.mode == UART_ACTIVE) begin
        driver = uart_driver::type_id::create("driver", this);
        driver.vif = cfg.vif;
        driver.fmt = '{cfg.data_bits, cfg.baud_rate, cfg.parity, cfg.stop_bits};
        uvm_config_db #(uart_agent_cfg)::set(this, "sequencer", "agent_snapshot", cfg);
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

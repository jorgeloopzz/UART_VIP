package uart_h1_tests_pkg;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  import uart_pkg::*;
  `include "uvm_macros.svh"

  class uart_h1_expected_fatal extends uvm_report_catcher;
    uvm_report_object expected_reporter;
    string expected_id;
    string expected_message;
    int unsigned matched_count;

    function new(string name = "uart_h1_expected_fatal");
      super.new(name);
    endfunction

    virtual function action_e catch();
      if (get_client() == expected_reporter &&
          get_severity() == UVM_FATAL && get_id() == expected_id &&
          get_message() == expected_message && matched_count == 0) begin
        matched_count++;
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  class uart_h1_subscriber extends uvm_subscriber #(uart_observation);
    int unsigned received;
    uart_observation last_item;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void write(uart_observation t);
      received++;
      last_item = t;
    endfunction
  endclass

  class uart_h1_case extends uvm_env;
    string scenario;
    virtual uart_if line_a;
    virtual uart_if line_b;
    uart_agent agent_a;
    uart_agent agent_b;
    uart_agent_cfg source_a;
    uart_h1_expected_fatal expected;
    uart_h1_subscriber subscriber;
    bit checks_completed;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    local function uart_agent_cfg make_cfg(uart_mode_e mode, virtual uart_if vif,
                                          string omit = "");
      uart_agent_cfg cfg = new("test_cfg");
      if (omit != "missing_vif") cfg.vif = vif;
      if (omit != "missing_mode") cfg.mode = mode;
      if (omit != "missing_data_bits") cfg.data_bits = 8;
      if (omit != "missing_baud") cfg.baud_rate = 115200;
      if (omit != "missing_parity") cfg.parity = UART_PARITY_NONE;
      if (omit != "missing_stop_bits") cfg.stop_bits = 1;
      if (omit != "missing_sampling" && omit != "missing_sampling_passive")
        cfg.sampling_strategy = CENTER_SAMPLE;
      if (omit != "missing_checking") cfg.checking = UART_DISABLED;
      if (omit != "missing_coverage") cfg.coverage = UART_DISABLED;
      return cfg;
    endfunction

    virtual function void build_phase(uvm_phase phase);
      uart_agent_cfg cfg_b;

      super.build_phase(phase);
      if (line_a == null || line_b == null)
        `uvm_fatal("UART_H1_SETUP", "Both fixture bindings are required")

      agent_a = uart_agent::type_id::create("agent_a", this);
      source_a = make_cfg(UART_ACTIVE, line_a, scenario);
      if (scenario == "missing_sampling_passive" || scenario == "unsupported_sampling_passive")
        source_a.mode = UART_PASSIVE;
      if (scenario == "valid" || scenario == "passive_sequencer") begin
        cfg_b = make_cfg(UART_PASSIVE, line_b);
        cfg_b.data_bits = 9;
        cfg_b.baud_rate = 9600;
        cfg_b.parity = UART_PARITY_ODD;
        cfg_b.stop_bits = 2;
        cfg_b.checking = UART_ENABLED;
        cfg_b.coverage = UART_ENABLED;
        uvm_config_db #(uart_agent_cfg)::set(this, "agent_b", "cfg", cfg_b);
        agent_b = uart_agent::type_id::create("agent_b", this);
        subscriber = new("subscriber", this);
        if (scenario == "passive_sequencer") begin
          expected = new();
          expected.expected_reporter = agent_b;
          expected.expected_id = "UART_SEQUENCER_UNAVAILABLE";
          expected.expected_message = "A sequencer is available after a successful ACTIVE build";
          uvm_report_cb::add(agent_b, expected);
        end
      end else begin
        configure_rejection();
      end

      if (scenario != "missing_cfg")
        uvm_config_db #(uart_agent_cfg)::set(this, "agent_a", "cfg", source_a);
    endfunction

    local function void configure_rejection();
      expected = new();
      expected.expected_reporter = agent_a;
      expected.expected_id = "UART_CFG_REQUIRED";

      case (scenario)
        "missing_cfg":  expected.expected_message = "cfg";
        "null_cfg": begin
          source_a = null;
          expected.expected_message = "cfg";
        end
        "missing_mode": begin
          expected.expected_message = "cfg.mode";
          // A legacy UVM mode setting cannot stand in for the VIP selection.
          uvm_config_int::set(this, "agent_a", "is_active", UVM_ACTIVE);
        end
        "invalid_mode": begin
          source_a.mode = uart_mode_e'(99);
          if (int'(source_a.mode) !== 32'd99)
            `uvm_fatal("UART_H1_SETUP", "invalid_mode must supply the enum code 99")
          expected.expected_id = "UART_CFG_UNSUPPORTED";
          expected.expected_message = "cfg.mode";
        end
        "missing_vif": expected.expected_message = "cfg.vif";
        "missing_data_bits", "invalid_data_bits": begin
          expected.expected_message = "cfg.data_bits";
          if (scenario == "invalid_data_bits") begin
            source_a.data_bits = 6;
            expected.expected_id = "UART_CFG_INVALID";
          end
        end
        "missing_baud", "invalid_baud", "unsupported_baud": begin
          expected.expected_message = "cfg.baud_rate";
          if (scenario == "invalid_baud") begin
            source_a.baud_rate = 0;
            expected.expected_id = "UART_CFG_INVALID";
          end else if (scenario == "unsupported_baud") begin
            source_a.baud_rate = 64'd1000000000000;
            expected.expected_id = "UART_CFG_UNSUPPORTED";
          end
        end
        "missing_parity", "unsupported_parity": begin
          expected.expected_message = "cfg.parity";
          if (scenario == "unsupported_parity") begin
            source_a.parity = uart_parity_e'(99);
            expected.expected_id = "UART_CFG_UNSUPPORTED";
          end
        end
        "missing_stop_bits", "invalid_stop_bits": begin
          expected.expected_message = "cfg.stop_bits";
          if (scenario == "invalid_stop_bits") begin
            source_a.stop_bits = 3;
            expected.expected_id = "UART_CFG_INVALID";
          end
        end
        "missing_sampling", "missing_sampling_passive",
        "unsupported_sampling", "unsupported_sampling_passive": begin
          expected.expected_message = "cfg.sampling_strategy";
          if (scenario == "unsupported_sampling" || scenario == "unsupported_sampling_passive") begin
            source_a.sampling_strategy = uart_sampling_strategy_e'(99);
            expected.expected_id = "UART_CFG_UNSUPPORTED";
          end
        end
        "missing_checking": expected.expected_message = "cfg.checking";
        "missing_coverage": expected.expected_message = "cfg.coverage";
        default: `uvm_fatal("UART_H1_SETUP", {"Unknown scenario ", scenario})
      endcase

      uvm_report_cb::add(agent_a, expected);
    endfunction

    virtual function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      if (subscriber != null)
        agent_b.analysis_port.connect(subscriber.analysis_export);
    endfunction

    virtual task run_phase(uvm_phase phase);
      uart_sequencer unexpected_sequencer;

      phase.raise_objection(this);
      #1ps;
      if (agent_b != null) begin
        check_topology();
        check_format_matrix();
        if (scenario == "passive_sequencer") begin
          unexpected_sequencer = agent_b.get_sequencer();
          if (unexpected_sequencer != null || expected.matched_count != 1)
            `uvm_fatal("UART_H1_FAIL", "PASSIVE sequencer access was not rejected")
        end
      end else if (expected.matched_count != 1 || agent_a.get_num_children() != 0) begin
        `uvm_fatal("UART_H1_FAIL", "Expected one precise rejection before creating children")
      end
      checks_completed = 1;
      phase.drop_objection(this);
    endtask

    local function void check_format_matrix();
      uart_agent_cfg cfg;
      uart_parity_e parities[3] = '{UART_PARITY_NONE, UART_PARITY_EVEN, UART_PARITY_ODD};
      string field;

      cfg = make_cfg(UART_PASSIVE, line_b);
      for (int unsigned width = 7; width <= 9; width++) begin
        foreach (parities[index]) begin
          for (int unsigned stops = 1; stops <= 2; stops++) begin
            cfg.data_bits = width;
            cfg.parity = parities[index];
            cfg.stop_bits = stops;
            if (cfg.validate(field) != "")
              `uvm_fatal("UART_H1_FAIL",
                         $sformatf("Valid format rejected: %0d/%s/%0d (%s)",
                                   width, cfg.parity.name(), stops, field))
          end
        end
      end

      cfg.baud_rate = 64'd500000000000;
      if (cfg.validate(field) != "")
        `uvm_fatal("UART_H1_FAIL", "Two ticks per bit must allow a distinct center")
    endfunction

    local function int unsigned count_components(uvm_component parent);
      uvm_component children[$];
      uvm_port_component_base port_proxy;
      int unsigned count = 0;

      parent.get_children(children);
      foreach (children[index]) begin
        if (!$cast(port_proxy, children[index]))
          count++;
      end
      return count;
    endfunction

    local function void check_topology();
      uart_monitor monitor_a;
      uart_monitor monitor_b;
      uart_driver driver_a;
      uart_observation probe;
      uart_sequencer sequencer_a;

      // Changing the caller's object must not alter the validated topology or binding.
      source_a.mode = UART_PASSIVE;
      source_a.vif = line_b;
      if (agent_a.get_is_active() != UVM_ACTIVE || agent_b.get_is_active() != UVM_PASSIVE ||
          count_components(agent_a) != 3 || count_components(agent_b) != 1)
        `uvm_fatal("UART_H1_FAIL", "Unexpected ACTIVE/PASSIVE topology")

      if (!$cast(monitor_a, agent_a.get_child("monitor")) ||
          !$cast(monitor_b, agent_b.get_child("monitor")) ||
          !$cast(driver_a, agent_a.get_child("driver")))
        `uvm_fatal("UART_H1_FAIL", "Unexpected component type")

      sequencer_a = agent_a.get_sequencer();
      if (sequencer_a != agent_a.get_child("sequencer") ||
          driver_a.seq_item_port.size() != 1 ||
          driver_a.seq_item_port.get_if() != sequencer_a.seq_item_export.get_if())
        `uvm_fatal("UART_H1_FAIL", "Incorrect driver/sequencer connection")

      if (monitor_a.vif.serial !== 1'b1 || monitor_b.vif.serial !== 1'b0)
        `uvm_fatal("UART_H1_FAIL", "Monitor bindings do not match the two physical lines")

      probe = new("tlm_probe");
      monitor_b.analysis_port.write(probe);
      if (subscriber.received != 1 || subscriber.last_item != probe)
        `uvm_fatal("UART_H1_FAIL", "Observation port did not forward the TLM probe")
    endfunction

    virtual function void report_phase(uvm_phase phase);
      uvm_report_server server;

      super.report_phase(phase);
      server = uvm_report_server::get_server();
      if (!checks_completed || server.get_severity_count(UVM_ERROR) != 0 ||
          server.get_severity_count(UVM_FATAL) != 0)
        `uvm_fatal("UART_H1_FAIL", "Missing checks or unexpected UVM errors")

      if (expected == null) begin
        `uvm_info("UART_H1_PASS", {"scenario=", scenario}, UVM_NONE)
      end else begin
        `uvm_info("UART_H1_PASS",
                  $sformatf("scenario=%s reporter=%s expected_fatal=%s message=%s matches=%0d",
                            scenario, expected.expected_reporter.get_full_name(), expected.expected_id,
                            expected.expected_message, expected.matched_count), UVM_NONE)
      end
    endfunction
  endclass

  class uart_h1_test extends uvm_test;
    `uvm_component_utils(uart_h1_test)

    local string selection;
    local virtual uart_if line_a;
    local virtual uart_if line_b;
    local uart_h1_case scenarios[$];
    local string negative_cases[21] = '{
      "passive_sequencer", "missing_cfg", "null_cfg", "missing_mode", "invalid_mode",
      "missing_vif", "missing_data_bits", "invalid_data_bits", "missing_baud",
      "invalid_baud", "unsupported_baud", "missing_parity", "unsupported_parity",
      "missing_stop_bits", "invalid_stop_bits", "missing_sampling", "unsupported_sampling",
      "missing_sampling_passive", "unsupported_sampling_passive",
      "missing_checking", "missing_coverage"
    };

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if (!$value$plusargs("UART_H1_CASE=%s", selection))
        `uvm_fatal("UART_H1_SETUP", "Specify +UART_H1_CASE=<scenario|negative>")

      if (!uvm_config_db #(virtual uart_if)::get(this, "", "line_a", line_a) ||
          !uvm_config_db #(virtual uart_if)::get(this, "", "line_b", line_b))
        `uvm_fatal("UART_H1_SETUP", "Both fixture bindings are required")

      if (selection == "negative") begin
        foreach (negative_cases[index])
          add_scenario(negative_cases[index]);
      end else begin
        add_scenario(selection);
      end
    endfunction

    local function void add_scenario(string case_name);
      uart_h1_case instance;
      instance = new({"case_", case_name}, this);
      instance.scenario = case_name;
      instance.line_a = line_a;
      instance.line_b = line_b;
      scenarios.push_back(instance);
    endfunction

    virtual function void report_phase(uvm_phase phase);
      uvm_report_server server;

      super.report_phase(phase);
      if (selection != "negative")
        return;

      server = uvm_report_server::get_server();
      if (scenarios.size() != $size(negative_cases) ||
          server.get_id_count("UART_H1_PASS") != $size(negative_cases) ||
          server.get_severity_count(UVM_ERROR) != 0 ||
          server.get_severity_count(UVM_FATAL) != 0)
        `uvm_fatal("UART_H1_FAIL", "The negative regression did not pass every scenario")

      `uvm_info("UART_H1_BATCH_PASS",
                $sformatf("passed=%0d expected=%0d",
                          server.get_id_count("UART_H1_PASS"), $size(negative_cases)),
                UVM_NONE)
    endfunction
  endclass
endpackage

package uart_h3_tests_pkg;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  import uart_pkg::*;
  `include "uvm_macros.svh"

  class uart_h3_sink extends uvm_subscriber #(uart_observation);
    uart_observation received[$];

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void write(uart_observation t);
      received.push_back(t);
    endfunction
  endclass

  class uart_h3_reports extends uvm_report_catcher;
    uvm_report_object emitter;
    string expected_messages[string];
    int unsigned remaining[string];

    function void expect_warning(string id, string message);
      expected_messages[id] = message;
      remaining[id]++;
    endfunction

    virtual function action_e catch();
      string id;
      id = get_id();
      if (get_client() == emitter && get_severity() == UVM_WARNING &&
          remaining.exists(id) && remaining[id] != 0 && get_message() == expected_messages[id]) begin
        remaining[id]--;
        return CAUGHT;
      end
      return THROW;
    endfunction

    function bit complete();
      foreach (remaining[id])
        if (remaining[id] != 0)
          return 0;
      return 1;
    endfunction
  endclass

  class uart_h3_case extends uvm_env;
    string scenario;
    uart_agent_cfg cfg;
    virtual uart_h3_source source;
    local uart_agent agent;
    local uart_h3_sink sink;
    local uart_h3_reports reports;
    local uart_coverage collector;
    local uart_observation expected[$];
    local bit finished;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      uvm_config_db #(uart_agent_cfg)::set(this, "agent", "cfg", cfg);
      agent = uart_agent::type_id::create("agent", this);
      sink = new("sink", this);
    endfunction

    virtual function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      agent.analysis_port.connect(sink.analysis_export);
    endfunction

    local function void expect_diag(string id, string message);
      if (cfg.checking == UART_ENABLED)
        reports.expect_warning(id, message);
    endfunction

    local task send_word(logic [8:0] data, logic parity_level, logic [1:0] stop_levels,
                         uart_parity_result_e parity_status,
                         bit framing, bit unknown_sample, bit off_center_pulses = 0);
      uart_observation item;
      int unsigned cells;
      item = new("expected");
      cells = 1 + cfg.data_bits + int'(cfg.parity != UART_PARITY_NONE) + cfg.stop_bits;
      item.start_time = $time;
      item.last_sample_time = $time + source.offset(2 * cells - 1, cfg.baud_rate);
      item.data_bits = cfg.data_bits;
      item.data = data;
      item.parity_result = parity_status;
      item.framing_error = framing;
      item.unknown_sample = unknown_sample;
      expected.push_back(item);
      if (parity_status inside {UART_PARITY_MISMATCH, UART_PARITY_INDETERMINATE})
        expect_diag("UART_RX_PARITY", "parity");
      if (framing)
        expect_diag("UART_RX_STOP", "stop");
      if (unknown_sample)
        expect_diag("UART_RX_UNKNOWN", "sample");
      source.drive_frame(data, cfg.data_bits, cfg.parity != UART_PARITY_NONE, parity_level,
                         cfg.stop_bits, stop_levels, cfg.baud_rate, off_center_pulses);
    endtask

    local task legal_word(logic [8:0] data, bit pulses = 0);
      bit even_level;
      even_level = ($countones(data) % 2) != 0;
      send_word(data, cfg.parity == UART_PARITY_ODD ? !even_level : even_level, 2'b11,
                cfg.parity == UART_PARITY_NONE ? UART_PARITY_NOT_APPLICABLE : UART_PARITY_OK,
                0, 0, pulses);
    endtask

    local task stable_high();
      source.level = 1'b1;
      #(source.offset(2, cfg.baud_rate));
    endtask

    local task run_scenario();
      time bit_ticks;
      bit_ticks = source.offset(2, cfg.baud_rate);
      stable_high();
      case (scenario)
        "matrix": begin
          legal_word(9'h000);
          legal_word(9'((1 << cfg.data_bits) - 1));
          #(bit_ticks + 1);
          legal_word(cfg.data_bits == 9 ? 9'h196 : 9'h058);
        end
        "center_only": legal_word(9'h058, 1);
        "false_start", "start_x": begin
          expect_diag("UART_RX_START_REJECTED", "start");
          source.level = 1'b0;
          #(bit_ticks / 4);
          source.level = scenario == "start_x" ? 1'bx : 1'b1;
          #(bit_ticks);
          stable_high();
          legal_word(9'h058);
        end
        "parity_even", "parity_odd": begin
          // 0x58 contains three ones. Correct EVEN=1, correct ODD=0.
          send_word(9'h058, cfg.parity == UART_PARITY_ODD, 2'b11, UART_PARITY_MISMATCH, 0, 0);
          legal_word(9'h058);
        end
        "stop_first": begin
          send_word(9'h058, 0, 2'b10, UART_PARITY_NOT_APPLICABLE, 1, 0);
          legal_word(9'h096);
        end
        "stop_last", "rearm": begin
          send_word(9'h058, 0, 2'b01, UART_PARITY_NOT_APPLICABLE, 1, 0);
          if (scenario == "rearm") begin
            #(bit_ticks * 2);
            source.level = 1'bz;
            #(bit_ticks);
            source.level = 1'b0;
            #(bit_ticks);
          end
          stable_high();
          legal_word(9'h096);
        end
        "data_xz": begin
          send_word(9'b0_0101_1xz0, 1, 2'b11, UART_PARITY_INDETERMINATE, 0, 1);
          legal_word(9'h058);
        end
        "parity_x": send_word(9'h058, 1'bx, 2'b11, UART_PARITY_INDETERMINATE, 0, 1);
        "stop_z": send_word(9'h058, 0, 2'b1z, UART_PARITY_NOT_APPLICABLE, 1, 1);
        "checking_off": begin
          send_word(9'h058, 0, 2'b01, UART_PARITY_MISMATCH, 1, 0);
          stable_high();
          legal_word(9'h058);
        end
        "coverage_mix": begin
          send_word(9'h000, 1, 2'b11, UART_PARITY_MISMATCH, 0, 0);
          if (collector.receive_cg.valid_data_cp.get_inst_coverage() != 0.0)
            `uvm_fatal("UART_H3_FAIL", "An invalid frame reached the valid data bins")
          legal_word(9'h000);
          legal_word(9'h1ff);
          legal_word(9'h196);
        end
        default: `uvm_fatal("UART_H3_SETUP", {"unknown scenario ", scenario})
      endcase
      source.level = 1'b1;
      #(2 * bit_ticks);
    endtask

    virtual task run_phase(uvm_phase phase);
      uart_monitor monitor;
      phase.raise_objection(this);
      if (!$cast(monitor, agent.get_child("monitor")))
        `uvm_fatal("UART_H3_SETUP", "monitor is missing")
      reports = new();
      reports.emitter = monitor;
      uvm_report_cb::add(monitor, reports);
      if (cfg.coverage == UART_ENABLED) begin
        if (!$cast(collector, monitor.get_child("coverage_subscriber")) || collector == null)
          `uvm_fatal("UART_H3_FAIL", "coverage subscriber is missing")
        if (collector.receive_cg.get_inst_coverage() != 0.0)
          `uvm_fatal("UART_H3_FAIL", "coverage sampled before traffic")
      end else if (monitor.has_child("coverage_subscriber")) begin
        `uvm_fatal("UART_H3_FAIL", "coverage subscriber exists while disabled")
      end

      #100ps;
      run_scenario();
      if (expected.size() == 0 || sink.received.size() != expected.size() || !reports.complete())
        `uvm_fatal("UART_H3_FAIL",
                   $sformatf("observation or diagnostic count differs, got=%0d expected=%0d",
                             sink.received.size(), expected.size()))
      foreach (expected[index]) begin
        uart_observation actual;
        uart_observation wanted;
        actual = sink.received[index];
        wanted = expected[index];
        if (actual == null)
          `uvm_fatal("UART_H3_FAIL", "null observation")
        if ({actual.data, actual.data_bits, actual.parity_result, actual.framing_error,
             actual.unknown_sample, actual.start_time, actual.last_sample_time} !==
            {wanted.data, wanted.data_bits, wanted.parity_result, wanted.framing_error,
             wanted.unknown_sample, wanted.start_time, wanted.last_sample_time})
          `uvm_fatal("UART_H3_FAIL", $sformatf("observation %0d differs (data=%h expected=%h)",
                                              index, actual.data, wanted.data))
        if (index > 0 && actual == sink.received[index-1])
          `uvm_fatal("UART_H3_FAIL", "monitor reused an observation object")
      end
      if (collector != null) begin
        if (collector.receive_cg.format_cross.get_inst_coverage() <= 0.0 ||
            collector.receive_cg.parity_cross.get_inst_coverage() <= 0.0 ||
            collector.receive_cg.result_cp.get_inst_coverage() <= 0.0)
          `uvm_fatal("UART_H3_FAIL", "expected coverage bins were not sampled")
        if ((scenario == "matrix" || scenario == "coverage_mix") &&
            collector.receive_cg.valid_data_cp.get_inst_coverage() != 100.0)
          `uvm_fatal("UART_H3_FAIL", "valid data zero, maximum, and other must all be covered")
      end
      finished = 1;
      phase.drop_objection(this);
    endtask

    virtual function void report_phase(uvm_phase phase);
      super.report_phase(phase);
      if (!finished)
        `uvm_fatal("UART_H3_FAIL", "case did not complete")
      `uvm_info("UART_H3_PASS", $sformatf("case=%s observations=%0d", get_name(), expected.size()),
                UVM_NONE)
    endfunction
  endclass

  class uart_h3_test extends uvm_test;
    `uvm_component_utils(uart_h3_test)
    local string selection;
    local int unsigned link_index;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    local function void add_case(string name, string scenario, int unsigned width,
                                 uart_parity_e parity, int unsigned stops,
                                 longint unsigned baud, uart_switch_e checking, uart_switch_e coverage);
      uart_h3_case env;
      env = new(name, this);
      env.scenario = scenario;
      env.cfg = new("cfg");
      env.cfg.mode = UART_PASSIVE;
      env.cfg.data_bits = width;
      env.cfg.parity = parity;
      env.cfg.stop_bits = stops;
      env.cfg.baud_rate = baud;
      env.cfg.sampling_strategy = CENTER_SAMPLE;
      env.cfg.checking = checking;
      env.cfg.coverage = coverage;
      if (!uvm_config_db #(virtual uart_if)::get(this, "", $sformatf("line_%0d", link_index), env.cfg.vif) ||
          !uvm_config_db #(virtual uart_h3_source)::get(this, "", $sformatf("source_%0d", link_index), env.source))
        `uvm_fatal("UART_H3_SETUP", $sformatf("missing source %0d", link_index))
      link_index++;
    endfunction

    virtual function void build_phase(uvm_phase phase);
      uart_parity_e parities[3] = '{UART_PARITY_NONE, UART_PARITY_EVEN, UART_PARITY_ODD};
      string parity_names[3] = '{"N", "E", "O"};
      longint unsigned bauds[3] = '{115200, 9600, 64'd500000000000};
      super.build_phase(phase);
      if (!$value$plusargs("UART_H3_CASE=%s", selection))
        `uvm_fatal("UART_H3_SETUP", "Specify +UART_H3_CASE=formats|edges")
      case (selection)
        "formats": begin
          for (int unsigned width = 7; width <= 9; width++)
            foreach (parities[index])
              for (int unsigned stops = 1; stops <= 2; stops++)
                add_case($sformatf("format_%0d%s%0d", width, parity_names[index], stops),
                         "matrix", width, parities[index], stops, bauds[index],
                         UART_ENABLED, UART_ENABLED);
        end
        "edges": begin
          add_case("center_only", "center_only", 8, UART_PARITY_NONE, 2, 115200, UART_ENABLED, UART_DISABLED);
          add_case("false_start", "false_start", 8, UART_PARITY_NONE, 1, 115200, UART_ENABLED, UART_DISABLED);
          add_case("start_x", "start_x", 8, UART_PARITY_NONE, 1, 115200, UART_ENABLED, UART_DISABLED);
          add_case("parity_even", "parity_even", 8, UART_PARITY_EVEN, 1, 115200, UART_ENABLED, UART_DISABLED);
          add_case("parity_odd", "parity_odd", 8, UART_PARITY_ODD, 2, 115200, UART_ENABLED, UART_DISABLED);
          add_case("stop_first", "stop_first", 8, UART_PARITY_NONE, 2, 115200, UART_ENABLED, UART_ENABLED);
          add_case("stop_last", "stop_last", 8, UART_PARITY_NONE, 2, 115200, UART_ENABLED, UART_DISABLED);
          add_case("rearm", "rearm", 8, UART_PARITY_NONE, 2, 115200, UART_ENABLED, UART_DISABLED);
          add_case("data_xz", "data_xz", 8, UART_PARITY_EVEN, 1, 115200, UART_ENABLED, UART_ENABLED);
          add_case("parity_x", "parity_x", 8, UART_PARITY_EVEN, 1, 115200, UART_ENABLED, UART_DISABLED);
          add_case("stop_z", "stop_z", 8, UART_PARITY_NONE, 1, 115200, UART_ENABLED, UART_ENABLED);
          add_case("checking_off", "checking_off", 8, UART_PARITY_EVEN, 2, 115200, UART_DISABLED, UART_ENABLED);
          add_case("coverage_mix", "coverage_mix", 9, UART_PARITY_EVEN, 2, 115200, UART_ENABLED, UART_ENABLED);
        end
        default: `uvm_fatal("UART_H3_SETUP", {"unknown batch ", selection})
      endcase
    endfunction

    virtual function void report_phase(uvm_phase phase);
      int unsigned expected_count;
      uvm_report_server server;
      super.report_phase(phase);
      expected_count = (selection == "formats") ? 18 : 13;
      server = uvm_report_server::get_server();
      if (link_index != expected_count || server.get_id_count("UART_H3_PASS") != expected_count ||
          server.get_severity_count(UVM_WARNING) != 0 || server.get_severity_count(UVM_ERROR) != 0 ||
          server.get_severity_count(UVM_FATAL) != 0)
        `uvm_fatal("UART_H3_FAIL", "Monitor regression did not pass every scenario")
      `uvm_info("UART_H3_BATCH_PASS",
                $sformatf("batch=%s passed=%0d expected=%0d", selection,
                          server.get_id_count("UART_H3_PASS"), expected_count),
                UVM_NONE)
    endfunction
  endclass
endpackage

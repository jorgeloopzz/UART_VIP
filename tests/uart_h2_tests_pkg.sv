package uart_h2_tests_pkg;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  import uart_pkg::*;
  import uart_h1_tests_pkg::uart_h1_expected_fatal;
  `include "uvm_macros.svh"

  class uart_h2_one_item extends uvm_sequence #(uart_tx_item);
    uart_input_data_t data;
    uart_injection_e injection;

    virtual task body();
      uart_tx_item request;
      request = new("request");
      start_item(request);
      request.data = data;
      request.injection = injection;
      finish_item(request);
    endtask
  endclass

  class uart_h2_case extends uvm_env;
    string scenario;
    bit negative;
    uart_agent_cfg cfg;
    virtual uart_h2_probe probe;
    local uart_agent agent;
    local uart_h1_expected_fatal expected;
    local bit finished;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      uvm_config_db #(uart_agent_cfg)::set(this, "agent", "cfg", cfg);
      agent = uart_agent::type_id::create("agent", this);
    endfunction

    // Independent reference. A whole-bit offset is rounded using quotient and remainder.
    // The test fixture never calls the production serializer or timing routines.
    local function time ref_boundary(int unsigned cell_number);
      time quotient;
      time remainder;
      time fractional;
      quotient = 64'd1000000000000 / cfg.baud_rate;
      remainder = 64'd1000000000000 % cfg.baud_rate;
      fractional = remainder * cell_number;
      return cell_number * quotient + fractional / cfg.baud_rate +
             time'(2 * (fractional % cfg.baud_rate) >= cfg.baud_rate);
    endfunction

    local function time predict_frame(time start_tick, uart_input_data_t value,
                                     uart_injection_e injection);
      int unsigned cell_number;
      bit parity;
      probe.expect_level(start_tick, 1'b0);
      for (int unsigned wire_bit = 0; wire_bit < cfg.data_bits; wire_bit++)
        probe.expect_level(start_tick + ref_boundary(wire_bit + 1), value[wire_bit]);
      cell_number = 1 + cfg.data_bits;
      if (cfg.parity != UART_PARITY_NONE) begin
        parity = ($countones(value) % 2) != 0;
        if (cfg.parity == UART_PARITY_ODD)
          parity = !parity;
        if (injection == UART_PARITY_ERROR)
          parity = !parity;
        probe.expect_level(start_tick + ref_boundary(cell_number), parity);
        cell_number++;
      end
      for (int unsigned stop_index = 1; stop_index <= cfg.stop_bits; stop_index++) begin
        probe.expect_level(start_tick + ref_boundary(cell_number),
                           !(injection == UART_FRAMING_ERROR && stop_index == cfg.stop_bits));
        cell_number++;
      end
      if (injection == UART_FRAMING_ERROR) begin
        probe.expect_level(start_tick + ref_boundary(cell_number), 1'b1);
        cell_number++;
      end
      return start_tick + ref_boundary(cell_number);
    endfunction

    local function uart_input_data_t sample_data(time start_tick);
      uart_input_data_t value;
      logic level;
      time left_tick;
      time right_tick;
      value = 0;
      for (int unsigned wire_bit = 0; wire_bit < cfg.data_bits; wire_bit++) begin
        left_tick = ref_boundary(wire_bit + 1);
        right_tick = ref_boundary(wire_bit + 2);
        level = probe.level_at(start_tick + left_tick + (right_tick - left_tick) / 2);
        if ($isunknown(level))
          `uvm_fatal("UART_H2_FAIL", "Random data cell was unknown on the pin")
        value[wire_bit] = level;
      end
      return value;
    endfunction

    local task verify_plan(time requested_at, time returned_at, bit first_plan,
                           input uart_input_data_t words[$], time gap_ticks,
                           uart_injection_e injection);
      time cursor;
      string mismatch;
      cursor = requested_at;
      if (words.size() == 0)
        `uvm_fatal("UART_H2_FAIL", "Reference plan has no frames")
      if (first_plan) begin
        probe.expect_level(requested_at, 1'b1);
        cursor += ref_boundary(1);
      end
      foreach (words[index]) begin
        cursor = predict_frame(cursor, words[index], injection);
        if (index + 1 < words.size())
          cursor += gap_ticks;
      end
      if (returned_at != cursor)
        `uvm_fatal("UART_H2_FAIL",
                   $sformatf("sequence returned at %0d, expected %0d", returned_at, cursor))
      #(ref_boundary(1) + 1);
      mismatch = probe.verify_trace();
      if (mismatch != "" || probe.serial !== 1'b1)
        `uvm_fatal("UART_H2_FAIL", {"unexpected line trace: ", mismatch})
    endtask

    local task run_positive();
      uart_tx_sequence plan;
      uart_h2_one_item direct_item;
      uart_input_data_t words[$];
      uart_input_data_t repeated;
      bit random_varies;
      process rng;
      time requested_at;
      time returned_at;
      time cursor;
      time gap_ticks;
      uart_injection_e injection;

      if (probe.serial !== 1'bz)
        `uvm_fatal("UART_H2_FAIL", "The line must be released before its first item")
      probe.begin_trace();
      plan = new("plan");
      plan.data_mode = UART_LIST;
      plan.injection = UART_LEGAL;
      plan.inter_frame_delay = (cfg.stop_bits == 1) ? 0 : 17;
      plan.data_list = '{0, (64'd1 << cfg.data_bits) - 1, 64'h58};
      gap_ticks = plan.inter_frame_delay;
      injection = UART_LEGAL;

      case (scenario)
        "fixed": begin
          probe.expect_level($time, 1'b1);
          if (probe.verify_trace() != "saw 0 edges, expected 1")
            `uvm_fatal("UART_H2_FAIL", "The reference accepted an empty line trace")
          probe.begin_trace();
          plan.data_mode = UART_FIXED;
          plan.data_list.delete();
          plan.num_transactions = 2;
          plan.fixed_data = 64'h58;
          words = '{64'h58, 64'h58};
        end
        "list_single": begin
          plan.data_list = '{64'h58};
          plan.inter_frame_delay = 'x;
        end
        "random": begin
          plan.data_mode = UART_RANDOM;
          plan.data_list.delete();
          plan.num_transactions = 8;
          rng = process::self();
          rng.srandom(12345);
        end
        "parity_even", "parity_odd": injection = UART_PARITY_ERROR;
        "framing_one", "framing_two": injection = UART_FRAMING_ERROR;
        "custom": begin
          direct_item = new();
          direct_item.data = 64'h196;
          direct_item.injection = UART_LEGAL;
          words = '{64'h196};
        end
      endcase
      plan.injection = injection;
      if (words.size() == 0 && scenario != "random")
        words = plan.data_list;

      requested_at = $time;
      if (direct_item == null)
        plan.start(agent.get_sequencer());
      else
        direct_item.start(agent.get_sequencer());
      returned_at = $time;

      if (scenario == "random") begin
        #1ps;
        cursor = requested_at + ref_boundary(1);
        repeat (8) begin
          repeated = sample_data(cursor);
          if (words.size() != 0 && repeated != words[0])
            random_varies = 1;
          words.push_back(repeated);
          cursor += ref_boundary(1 + cfg.data_bits + cfg.stop_bits) + gap_ticks;
        end
        if (!random_varies)
          `uvm_fatal("UART_H2_FAIL", "The seeded random stream returned eight identical values")
      end
      verify_plan(requested_at, returned_at, 1, words, gap_ticks, injection);

      if (scenario == "fixed") begin
        probe.predicted[0].level = 1'b0;
        if (probe.verify_trace() == "")
          `uvm_fatal("UART_H2_FAIL", "The reference accepted an incorrect line level")
      end

      if (scenario == "random") begin
        probe.begin_trace();
        rng.srandom(12345);
        requested_at = $time;
        plan.start(agent.get_sequencer());
        returned_at = $time;
        verify_plan(requested_at, returned_at, 0, words, gap_ticks, injection);
      end
    endtask

    local task run_negative();
      uart_tx_sequence plan;
      uart_h2_one_item direct_item;
      plan = new("plan");
      plan.data_mode = UART_FIXED;
      plan.fixed_data = 64'h58;
      plan.num_transactions = 1;
      plan.injection = UART_LEGAL;
      direct_item = new();
      direct_item.data = 64'h58;
      direct_item.injection = UART_LEGAL;
      expected = new();
      expected.expected_reporter = agent.get_sequencer();
      expected.expected_id = "UART_TX_REQUIRED";
      case (scenario)
        "missing_mode": begin
          plan.data_mode = UART_DATA_MODE_UNSET;
          expected.expected_message = "data_mode";
        end
        "missing_fixed": begin
          plan.fixed_data = 'x;
          expected.expected_message = "fixed_data";
        end
        "missing_count", "zero_count": begin
          plan.num_transactions = 'x;
          expected.expected_message = "num_transactions";
          if (scenario == "zero_count") begin
            plan.num_transactions = 0;
            expected.expected_id = "UART_TX_INVALID";
          end
        end
        "missing_gap", "extra_gap", "overflow": begin
          expected.expected_message = "inter_frame_delay";
          if (scenario != "extra_gap")
            plan.num_transactions = 2;
          if (scenario == "extra_gap") begin
            plan.inter_frame_delay = 0;
            expected.expected_id = "UART_TX_NOT_APPLICABLE";
          end else if (scenario == "overflow") begin
            plan.inter_frame_delay = 64'hffffffffffffffff;
            expected.expected_id = "UART_TX_TIME_OVERFLOW";
            expected.expected_message = "schedule";
          end
        end
        "empty_list", "list_count", "late_bad_list": begin
          plan.data_mode = UART_LIST;
          plan.fixed_data = 'x;
          plan.num_transactions = 'x;
          expected.expected_message = "data_list";
          if (scenario == "list_count") begin
            plan.data_list = '{64'h58};
            plan.num_transactions = 1;
            expected.expected_id = "UART_TX_NOT_APPLICABLE";
            expected.expected_message = "num_transactions";
          end else if (scenario == "late_bad_list") begin
            plan.data_list = '{64'h58, 64'h196};
            plan.inter_frame_delay = 0;
            expected.expected_id = "UART_TX_DATA_RANGE";
            expected.expected_message = "data_list[1]";
          end
        end
        "missing_injection", "parity_none": begin
          plan.injection = UART_INJECTION_UNSET;
          expected.expected_message = "injection";
          if (scenario == "parity_none") begin
            plan.injection = UART_PARITY_ERROR;
            expected.expected_id = "UART_TX_PARITY_UNAVAILABLE";
          end
        end
        "direct_range_8", "direct_range_9", "direct_high", "direct_x", "direct_z": begin
          plan = null;
          expected.expected_reporter = agent.get_child("driver");
          expected.expected_id = "UART_TX_DATA_RANGE";
          expected.expected_message = "data";
          case (scenario)
            "direct_range_8": direct_item.data = 64'h196;
            "direct_range_9": direct_item.data = 64'h200;
            "direct_high": direct_item.data = 64'h8000000000000000;
            "direct_x": begin
              direct_item.data = 64'h5x;
              expected.expected_id = "UART_TX_DATA_UNKNOWN";
            end
            "direct_z": begin
              direct_item.data = 64'h5z;
              expected.expected_id = "UART_TX_DATA_UNKNOWN";
            end
          endcase
        end
        "direct_injection", "direct_parity_none": begin
          plan = null;
          expected.expected_reporter = agent.get_child("driver");
          expected.expected_message = "injection";
          if (scenario == "direct_injection") begin
            direct_item.injection = uart_injection_e'(99);
            expected.expected_id = "UART_TX_INVALID";
          end else begin
            direct_item.injection = UART_PARITY_ERROR;
            expected.expected_id = "UART_TX_PARITY_UNAVAILABLE";
          end
        end
        default: `uvm_fatal("UART_H2_SETUP", {"unknown negative case ", scenario})
      endcase

      uvm_report_cb::add(expected.expected_reporter, expected);
      if (probe.serial !== 1'bz)
        `uvm_fatal("UART_H2_FAIL", "The line must be released before its first request")
      probe.begin_trace();
      if (plan != null)
        plan.start(agent.get_sequencer());
      else
        direct_item.start(agent.get_sequencer());
      #(2 * ref_boundary(1));
      if (expected.matched_count != 1 || probe.serial !== 1'bz || probe.verify_trace() != "")
        `uvm_fatal("UART_H2_FAIL", "Expected one precise rejection and no line activity")
    endtask

    virtual task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      #100ps;
      if (negative)
        run_negative();
      else
        run_positive();
      finished = 1;
      phase.drop_objection(this);
    endtask

    virtual function void report_phase(uvm_phase phase);
      super.report_phase(phase);
      if (!finished)
        `uvm_fatal("UART_H2_FAIL", {"case did not complete: ", scenario})
      if (negative)
        `uvm_info("UART_H2_PASS",
                  $sformatf("scenario=%s reporter=%s expected_fatal=%s message=%s matches=%0d",
                            scenario, expected.expected_reporter.get_full_name(), expected.expected_id,
                            expected.expected_message, expected.matched_count), UVM_NONE)
      else
        `uvm_info("UART_H2_PASS", {"scenario=", scenario}, UVM_NONE)
    endfunction
  endclass

  class uart_h2_test extends uvm_test;
    `uvm_component_utils(uart_h2_test)
    local string selection;
    local int unsigned link_index;
    local string negatives[19] = '{
      "missing_mode", "missing_fixed", "missing_count", "zero_count",
      "missing_gap", "extra_gap", "overflow", "empty_list", "list_count", "late_bad_list",
      "missing_injection", "parity_none", "direct_range_8", "direct_range_9", "direct_high",
      "direct_x", "direct_z", "direct_injection", "direct_parity_none"
    };

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    local function void add_case(string name, int unsigned data_bits, uart_parity_e parity,
                                 int unsigned stop_bits, longint unsigned baud, bit negative);
      uart_h2_case env;
      env = new(name, this);
      env.scenario = name;
      env.negative = negative;
      env.cfg = new("cfg");
      env.cfg.mode = UART_ACTIVE;
      env.cfg.data_bits = data_bits;
      env.cfg.baud_rate = baud;
      env.cfg.parity = parity;
      env.cfg.stop_bits = stop_bits;
      env.cfg.sampling_strategy = CENTER_SAMPLE;
      env.cfg.checking = UART_DISABLED;
      env.cfg.coverage = UART_DISABLED;
      if (!uvm_config_db #(virtual uart_if)::get(this, "", $sformatf("line_%0d", link_index), env.cfg.vif) ||
          !uvm_config_db #(virtual uart_h2_probe)::get(this, "", $sformatf("probe_%0d", link_index), env.probe))
        `uvm_fatal("UART_H2_SETUP", $sformatf("missing fixture link %0d", link_index))
      link_index++;
    endfunction

    virtual function void build_phase(uvm_phase phase);
      uart_parity_e parities[3] = '{UART_PARITY_NONE, UART_PARITY_EVEN, UART_PARITY_ODD};
      string parity_names[3] = '{"N", "E", "O"};
      longint unsigned bauds[3] = '{115200, 9600, 64'd500000000000};
      super.build_phase(phase);
      if (!$value$plusargs("UART_H2_CASE=%s", selection))
        `uvm_fatal("UART_H2_SETUP", "Specify +UART_H2_CASE=positive|negative")
      case (selection)
        "positive": begin
          for (int unsigned width = 7; width <= 9; width++)
            foreach (parities[index])
              for (int unsigned stops = 1; stops <= 2; stops++)
                add_case($sformatf("format_%0d%s%0d", width, parity_names[index], stops),
                         width, parities[index], stops, bauds[index], 0);
          add_case("fixed", 8, UART_PARITY_NONE, 1, 115200, 0);
          add_case("list_single", 8, UART_PARITY_NONE, 1, 115200, 0);
          add_case("random", 9, UART_PARITY_NONE, 2, 115200, 0);
          add_case("parity_even", 7, UART_PARITY_EVEN, 1, 9600, 0);
          add_case("parity_odd", 9, UART_PARITY_ODD, 2, 115200, 0);
          add_case("framing_one", 8, UART_PARITY_NONE, 1, 115200, 0);
          add_case("framing_two", 9, UART_PARITY_EVEN, 2, 115200, 0);
          add_case("custom", 9, UART_PARITY_NONE, 1, 115200, 0);
        end
        "negative": foreach (negatives[index])
          add_case(negatives[index], negatives[index] == "direct_range_9" ? 9 : 8,
                   UART_PARITY_NONE, 1, 115200, 1);
        default: `uvm_fatal("UART_H2_SETUP", {"unknown batch ", selection})
      endcase
    endfunction

    virtual function void report_phase(uvm_phase phase);
      int unsigned expected_count;
      uvm_report_server server;
      super.report_phase(phase);
      expected_count = (selection == "positive") ? 26 : 19;
      server = uvm_report_server::get_server();
      if (link_index != expected_count || server.get_id_count("UART_H2_PASS") != expected_count ||
          server.get_severity_count(UVM_ERROR) != 0 || server.get_severity_count(UVM_FATAL) != 0)
        `uvm_fatal("UART_H2_FAIL", "Regression did not pass every scenario")
      `uvm_info("UART_H2_BATCH_PASS",
                $sformatf("batch=%s passed=%0d expected=%0d", selection,
                          server.get_id_count("UART_H2_PASS"), expected_count), UVM_NONE)
    endfunction
  endclass
endpackage

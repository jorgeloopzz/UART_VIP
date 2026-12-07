package uart_h4_tests_pkg;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  import uart_pkg::*;
  `include "uvm_macros.svh"

  class uart_h4_sink extends uvm_subscriber #(uart_observation);
    uart_observation received[$];

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void write(uart_observation t);
      received.push_back(t);
    endfunction
  endclass

  // Test-only factory override. Route the observations to the production covergroup as usual.
  class uart_h4_coverage_audit extends uart_coverage;
    `uvm_component_utils(uart_h4_coverage_audit)
    static uart_h4_coverage_audit instances[$];
    uart_observation sampled[$];

    function new(string name, uvm_component parent);
      super.new(name, parent);
      instances.push_back(this);
    endfunction

    virtual function void write(uart_observation t);
      super.write(t);
      sampled.push_back(t);
    endfunction
  endclass

  class uart_h4_diagnostics extends uvm_report_catcher;
    typedef struct {
      uvm_component owner;
      string id;
      int unsigned remaining;
    } warning_expectation_t;
    local warning_expectation_t expectations[$];

    function void expect_warning(uvm_component agent, string id, int unsigned count);
      expectations.push_back('{owner: agent, id: id, remaining: count});
    endfunction

    virtual function action_e catch();
      uvm_component emitter;
      uvm_component owner;
      string id;
      string message;
      if (get_severity() != UVM_WARNING || !$cast(emitter, get_client()))
        return THROW;
      id = get_id();
      case (id)
        "UART_RX_PARITY": message = "parity";
        "UART_RX_STOP":   message = "stop";
        default: return THROW;
      endcase
      owner = emitter.get_parent();
      if (get_message() != message)
        return THROW;
      foreach (expectations[index])
        if (expectations[index].owner == owner && expectations[index].id == id &&
            expectations[index].remaining != 0) begin
          expectations[index].remaining--;
          return CAUGHT;
        end
      return THROW;
    endfunction

    function bit complete();
      foreach (expectations[index])
        if (expectations[index].remaining != 0)
          return 0;
      return 1;
    endfunction
  endclass

  class uart_h4_link extends uvm_env;
    virtual uart_if tx_vif;
    virtual uart_if rx_vif;
    int unsigned width;
    longint unsigned baud;
    uart_parity_e parity;
    int unsigned stops;
    uart_data_mode_e data_mode;
    uart_injection_e injection;
    uart_switch_e rx_checking;
    uart_switch_e rx_coverage;
    bit silent;
    uart_input_data_t words[$];
    uart_h4_diagnostics diagnostics;
    local uart_agent tx_agent;
    local uart_agent rx_agent;
    local uart_h4_sink tx_sink;
    local uart_h4_sink rx_sink;
    local bit finished;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    local function uart_agent_cfg make_cfg(uart_mode_e mode, virtual uart_if endpoint,
                                            uart_switch_e checking, uart_switch_e coverage);
      uart_agent_cfg cfg;
      cfg = new("cfg");
      cfg.mode = mode;
      cfg.vif = endpoint;
      cfg.data_bits = width;
      cfg.baud_rate = baud;
      cfg.parity = parity;
      cfg.stop_bits = stops;
      cfg.sampling_strategy = CENTER_SAMPLE;
      cfg.checking = checking;
      cfg.coverage = coverage;
      return cfg;
    endfunction

    virtual function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      uvm_config_db #(uart_agent_cfg)::set(this, "tx_agent", "cfg",
                                         make_cfg(UART_ACTIVE, tx_vif, UART_ENABLED, UART_ENABLED));
      uvm_config_db #(uart_agent_cfg)::set(this, "rx_agent", "cfg",
                                         make_cfg(UART_PASSIVE, rx_vif, rx_checking, rx_coverage));
      tx_agent = uart_agent::type_id::create("tx_agent", this);
      rx_agent = uart_agent::type_id::create("rx_agent", this);
      tx_sink = new("tx_sink", this);
      rx_sink = new("rx_sink", this);
    endfunction

    virtual function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      tx_agent.analysis_port.connect(tx_sink.analysis_export);
      rx_agent.analysis_port.connect(rx_sink.analysis_export);
    endfunction

    local function void check_stream(uart_h4_sink sink, int unsigned count);
      uart_parity_result_e parity_status;
      uart_observation observed;
      if (sink.received.size() != count)
        `uvm_fatal("UART_H4_FAIL",
                   $sformatf("%s count=%0d expected=%0d", sink.get_name(), sink.received.size(), count))
      parity_status = UART_PARITY_NOT_APPLICABLE;
      if (parity != UART_PARITY_NONE)
        parity_status = (injection == UART_PARITY_ERROR) ? UART_PARITY_MISMATCH : UART_PARITY_OK;
      foreach (sink.received[index]) begin
        observed = sink.received[index];
        if (observed == null || $isunknown(observed.data) || observed.data_bits !== width ||
            (int'(observed.data) >> width) != 0 || observed.unknown_sample !== 0 ||
            observed.parity_result !== parity_status ||
            observed.framing_error !== (injection == UART_FRAMING_ERROR) ||
            observed.last_sample_time <= observed.start_time)
          `uvm_fatal("UART_H4_FAIL", $sformatf("%s invalid observation %0d", sink.get_name(), index))
        if (data_mode != UART_RANDOM && observed.data !== words[index][8:0])
          `uvm_fatal("UART_H4_FAIL", $sformatf("%s payload/order mismatch at %0d", sink.get_name(), index))
        if (index > 0)
          if (observed == sink.received[index-1] ||
              observed.start_time <= sink.received[index-1].last_sample_time)
            `uvm_fatal("UART_H4_FAIL", "duplicate or out-of-order observation")
      end
    endfunction

    virtual task run_phase(uvm_phase phase);
      uart_tx_sequence plan;
      int unsigned count;
      time bit_ticks;
      string warning_id;
      bit varies;
      phase.raise_objection(this);
      bit_ticks = (64'd1000000000000 + baud - 1) / baud;
      count = (data_mode == UART_RANDOM) ? 8 : words.size();
      if (silent)
        count = 0;
      if (injection != UART_LEGAL) begin
        warning_id = (injection == UART_PARITY_ERROR) ? "UART_RX_PARITY" : "UART_RX_STOP";
        diagnostics.expect_warning(tx_agent, warning_id, count);
        if (rx_checking == UART_ENABLED)
          diagnostics.expect_warning(rx_agent, warning_id, count);
      end
      #100ps;
      if (!silent) begin
        plan = new("loopback_plan");
        plan.data_mode = data_mode;
        plan.injection = injection;
        case (data_mode)
          UART_LIST: plan.data_list = words;
          UART_FIXED: begin
            plan.num_transactions = count;
            plan.fixed_data = words[0];
          end
          UART_RANDOM: plan.num_transactions = count;
        endcase
        plan.inter_frame_delay = (stops == 1) ? 0 : 17;
        plan.start(tx_agent.get_sequencer());
      end
      // The silent link watches through the slowest concurrent burst in this lot.
      #(silent ? 5ms : 16 * bit_ticks);
      check_stream(tx_sink, count);
      check_stream(rx_sink, count);
      foreach (tx_sink.received[index]) begin
        if (tx_sink.received[index] == rx_sink.received[index] ||
            tx_sink.received[index].data !== rx_sink.received[index].data ||
            tx_sink.received[index].start_time !== rx_sink.received[index].start_time ||
            tx_sink.received[index].last_sample_time !== rx_sink.received[index].last_sample_time)
          `uvm_fatal("UART_H4_FAIL", "local TX and remote RX observations disagree")
        varies |= (tx_sink.received[index].data != tx_sink.received[0].data);
      end
      if (data_mode == UART_RANDOM && !varies)
        `uvm_fatal("UART_H4_FAIL", "seeded RANDOM did not vary")
      finished = 1;
      phase.drop_objection(this);
    endtask

    local function void check_coverage(uart_agent owner, uart_h4_sink sink, bit enabled);
      uart_h4_coverage_audit matched;
      for (int index = 0; index < uart_h4_coverage_audit::instances.size(); index++) begin
        uart_h4_coverage_audit candidate;
        candidate = uart_h4_coverage_audit::instances[index];
        // Audit ownership by ancestry, without specifying the monitor or subscriber name.
        if (candidate.get_parent().get_parent() == owner) begin
          if (matched != null)
            `uvm_fatal("UART_H4_FAIL", "duplicate coverage collector")
          matched = candidate;
        end
      end
      if ((matched != null) != enabled)
        `uvm_fatal("UART_H4_FAIL", "coverage enable mismatch")
      if (matched == null)
        return;
      if (matched.parity != parity || matched.stop_bits != stops)
        `uvm_fatal("UART_H4_FAIL", "coverage retained another link's format")
      if (matched.sampled.size() != sink.received.size())
        `uvm_fatal("UART_H4_FAIL", "coverage sample count differs from public port")
      foreach (matched.sampled[index])
        if (matched.sampled[index] != sink.received[index])
          `uvm_fatal("UART_H4_FAIL", "coverage sampled an observation from another stream")
      if (silent) begin
        if (matched.receive_cg.get_inst_coverage() != 0.0)
          `uvm_fatal("UART_H4_FAIL", "the idle instance was included in coverage")
      end else if (matched.receive_cg.format_cross.get_inst_coverage() <= 0.0 ||
                   matched.receive_cg.parity_cross.get_inst_coverage() <= 0.0 ||
                   matched.receive_cg.result_cp.get_inst_coverage() <= 0.0) begin
        `uvm_fatal("UART_H4_FAIL", "the live instance has no protocol coverage hits")
      end
    endfunction

    function time first_start();
      return rx_sink.received[0].start_time;
    endfunction

    function time last_sample();
      return rx_sink.received[rx_sink.received.size()-1].last_sample_time;
    endfunction

    virtual function void report_phase(uvm_phase phase);
      super.report_phase(phase);
      if (!finished)
        `uvm_fatal("UART_H4_FAIL", "link did not complete")
      check_coverage(tx_agent, tx_sink, 1);
      check_coverage(rx_agent, rx_sink, rx_coverage == UART_ENABLED);
      `uvm_info("UART_H4_PASS", $sformatf("case=%s count=%0d", get_name(), rx_sink.received.size()), UVM_NONE)
    endfunction
  endclass

  class uart_h4_test extends uvm_test;
    `uvm_component_utils(uart_h4_test)
    local uart_h4_diagnostics diagnostics;
    local int unsigned link_index;
    local uart_h4_link concurrent_a;
    local uart_h4_link concurrent_b;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    local function void add_link(string name, int unsigned width, uart_parity_e parity,
                                 int unsigned stops, longint unsigned baud, uart_data_mode_e mode,
                                 uart_injection_e injection, uart_switch_e checking,
                                 uart_switch_e coverage, bit silent = 0);
      uart_h4_link link;
      link = new(name, this);
      link.width = width;
      link.parity = parity;
      link.stops = stops;
      link.baud = baud;
      link.data_mode = mode;
      link.injection = injection;
      link.rx_checking = checking;
      link.rx_coverage = coverage;
      link.silent = silent;
      link.diagnostics = diagnostics;
      if (name == "format_7N1")
        concurrent_a = link;
      if (name == "format_9E2")
        concurrent_b = link;
      if (mode == UART_FIXED)
        link.words = '{64'h58, 64'h58, 64'h58};
      else if (mode == UART_LIST && !silent)
        link.words = '{64'd0, (64'd1 << width) - 1,
                       (width == 9 ? 64'h160 : 64'h20) + 64'(link_index)};
      if (!uvm_config_db #(virtual uart_if)::get(this, "", $sformatf("tx_%0d", link_index), link.tx_vif) ||
          !uvm_config_db #(virtual uart_if)::get(this, "", $sformatf("rx_%0d", link_index), link.rx_vif))
        `uvm_fatal("UART_H4_SETUP", "missing loopback link")
      link_index++;
    endfunction

    virtual function void build_phase(uvm_phase phase);
      uart_parity_e parities[3] = '{UART_PARITY_NONE, UART_PARITY_EVEN, UART_PARITY_ODD};
      string parity_names[3] = '{"N", "E", "O"};
      longint unsigned bauds[3] = '{115200, 9600, 64'd500000000000};
      super.build_phase(phase);
      diagnostics = new();
      uvm_report_cb::add(null, diagnostics);
      uart_coverage::type_id::set_type_override(uart_h4_coverage_audit::get_type());
      for (int unsigned width = 7; width <= 9; width++)
        foreach (parities[index])
          for (int unsigned stops = 1; stops <= 2; stops++)
            add_link($sformatf("format_%0d%s%0d", width, parity_names[index], stops),
                     width, parities[index], stops, bauds[index], UART_LIST, UART_LEGAL,
                     UART_ENABLED, UART_ENABLED);
      add_link("fixed", 8, UART_PARITY_NONE, 1, 115200, UART_FIXED, UART_LEGAL, UART_ENABLED, UART_ENABLED);
      add_link("random", 9, UART_PARITY_NONE, 2, 115200, UART_RANDOM, UART_LEGAL, UART_ENABLED, UART_ENABLED);
      add_link("parity_error", 7, UART_PARITY_EVEN, 1, 9600, UART_LIST, UART_PARITY_ERROR,
               UART_ENABLED, UART_ENABLED);
      add_link("framing_error", 9, UART_PARITY_ODD, 2, 115200, UART_LIST, UART_FRAMING_ERROR,
               UART_DISABLED, UART_DISABLED);
      add_link("idle_isolation", 7, UART_PARITY_NONE, 1, 9600, UART_LIST, UART_LEGAL,
               UART_ENABLED, UART_ENABLED, 1);
    endfunction

    virtual function void report_phase(uvm_phase phase);
      uvm_report_server server;
      super.report_phase(phase);
      server = uvm_report_server::get_server();
      if (link_index != 23 || server.get_id_count("UART_H4_PASS") != 23 ||
          uart_h4_coverage_audit::instances.size() != 45 || !diagnostics.complete() ||
          server.get_severity_count(UVM_WARNING) != 0 || server.get_severity_count(UVM_ERROR) != 0 ||
          server.get_severity_count(UVM_FATAL) != 0)
        `uvm_fatal("UART_H4_FAIL", "Loopback or isolation regression did not pass every scenario")
      if (concurrent_a.first_start() >= concurrent_b.last_sample() ||
          concurrent_b.first_start() >= concurrent_a.last_sample())
        `uvm_fatal("UART_H4_FAIL", "The 7N1 and 9E2 links did not overlap")
      `uvm_info("UART_H4_BATCH_PASS", "batch=loopback passed=23 expected=23", UVM_NONE)
    endfunction
  endclass
endpackage

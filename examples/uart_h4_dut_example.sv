package uart_h4_dut_example_pkg;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  import uart_pkg::*;
  `include "uvm_macros.svh"

  class uart_example_sink extends uvm_subscriber #(uart_observation);
    uart_observation received[$];

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void write(uart_observation t);
      received.push_back(t);
    endfunction
  endclass

  class uart_example_test extends uvm_test;
    `uvm_component_utils(uart_example_test)

    local uart_agent to_dut;
    local uart_agent from_dut;
    local uart_example_sink sent;
    local uart_example_sink echoed;
    local uart_input_data_t words[$] = '{64'h96, 64'h00, 64'hff, 64'h58};
    local bit finished;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    local function uart_agent create_agent(string name, string binding, uart_mode_e mode);
      uart_agent_cfg cfg;
      cfg = new("cfg");
      if (!uvm_config_db #(virtual uart_if)::get(this, "", binding, cfg.vif))
        `uvm_fatal("UART_H4_DUT_SETUP", {"missing endpoint ", binding})
      cfg.mode = mode;
      cfg.data_bits = 8;
      cfg.baud_rate = 6250000;
      cfg.parity = UART_PARITY_NONE;
      cfg.stop_bits = 1;
      cfg.sampling_strategy = CENTER_SAMPLE;
      cfg.checking = UART_ENABLED;
      cfg.coverage = UART_ENABLED;
      uvm_config_db #(uart_agent_cfg)::set(this, name, "cfg", cfg);
      return uart_agent::type_id::create(name, this);
    endfunction

    virtual function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      to_dut = create_agent("to_dut", "dut_rx", UART_ACTIVE);
      from_dut = create_agent("from_dut", "dut_tx", UART_PASSIVE);
      sent = new("sent", this);
      echoed = new("echoed", this);
    endfunction

    virtual function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      to_dut.analysis_port.connect(sent.analysis_export);
      from_dut.analysis_port.connect(echoed.analysis_export);
    endfunction

    local function void check_stream(uart_example_sink sink);
      if (sink.received.size() != words.size())
        `uvm_fatal("UART_H4_DUT_FAIL",
                   $sformatf("%s count=%0d expected=%0d", sink.get_name(), sink.received.size(), words.size()))
      foreach (words[index]) begin
        uart_observation item;
        item = sink.received[index];
        if (item == null || item.data !== words[index][8:0] || item.data_bits !== 8 ||
            item.parity_result !== UART_PARITY_NOT_APPLICABLE || item.framing_error !== 0 ||
            item.unknown_sample !== 0)
          `uvm_fatal("UART_H4_DUT_FAIL", $sformatf("%s observation differs at %0d", sink.get_name(), index))
      end
    endfunction

    virtual task run_phase(uvm_phase phase);
      uart_tx_sequence plan;
      phase.raise_objection(this);
      // The top holds reset for 100 ns and the endpoint remains idle after reset.
      #200ns;
      plan = new("echo_plan");
      plan.data_mode = UART_LIST;
      plan.injection = UART_LEGAL;
      plan.data_list = words;
      plan.inter_frame_delay = 64'd2000000; // 2 us, allowing the unbuffered DUT to echo.
      plan.start(to_dut.get_sequencer());
      #4us;
      check_stream(sent);
      check_stream(echoed);
      foreach (words[index])
        if (echoed.received[index].start_time <= sent.received[index].last_sample_time)
          `uvm_fatal("UART_H4_DUT_FAIL", "echo did not follow its input frame")
      finished = 1;
      phase.drop_objection(this);
    endtask

    virtual function void report_phase(uvm_phase phase);
      uvm_report_server server;
      super.report_phase(phase);
      server = uvm_report_server::get_server();
      if (!finished || server.get_severity_count(UVM_WARNING) != 0 ||
          server.get_severity_count(UVM_ERROR) != 0 || server.get_severity_count(UVM_FATAL) != 0)
        `uvm_fatal("UART_H4_DUT_FAIL", "DUT integration did not pass")
      `uvm_info("UART_H4_DUT_PASS", "case=external_echo sent=4 echoed=4", UVM_NONE)
    endfunction
  endclass
endpackage

module uart_h4_dut_top;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  import uart_h4_dut_example_pkg::*;
  `include "uvm_macros.svh"

  logic clk = 0;
  logic rst_n = 0;
  tri1 dut_rx;
  wire dut_tx;
  uart_if tx_endpoint(dut_rx);
  uart_if rx_endpoint(dut_tx);
  uart_echo_dut #(.CLKS_PER_BIT(16)) dut(.clk(clk), .rst_n(rst_n), .rx(dut_rx), .tx(dut_tx));

  always #5ns clk = !clk;

  initial begin
    repeat (10) @(negedge clk);
    rst_n = 1;
  end

  initial begin
    uvm_config_db #(virtual uart_if)::set(null, "uvm_test_top", "dut_rx", tx_endpoint);
    uvm_config_db #(virtual uart_if)::set(null, "uvm_test_top", "dut_tx", rx_endpoint);
    #1ps;
    run_test();
  end

  initial begin
    #30us;
    `uvm_fatal("UART_H4_DUT_TIMEOUT", "DUT integration did not terminate")
  end
endmodule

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

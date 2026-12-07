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

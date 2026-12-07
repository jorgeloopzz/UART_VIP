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

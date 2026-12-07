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

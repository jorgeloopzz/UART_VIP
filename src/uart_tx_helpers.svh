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

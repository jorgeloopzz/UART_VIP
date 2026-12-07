  typedef enum int {UART_MODE_UNSET, UART_ACTIVE, UART_PASSIVE} uart_mode_e;
  typedef enum int {
    UART_PARITY_UNSET, UART_PARITY_NONE, UART_PARITY_EVEN, UART_PARITY_ODD
  } uart_parity_e;
  typedef enum int {UNSET, CENTER_SAMPLE} uart_sampling_strategy_e;
  typedef enum int {UART_SWITCH_UNSET, UART_DISABLED, UART_ENABLED} uart_switch_e;
  typedef enum int {
    UART_DATA_MODE_UNSET, UART_FIXED, UART_LIST, UART_RANDOM
  } uart_data_mode_e;
  typedef enum int {
    UART_INJECTION_UNSET, UART_LEGAL, UART_PARITY_ERROR, UART_FRAMING_ERROR
  } uart_injection_e;
  typedef enum int {
    UART_PARITY_NOT_APPLICABLE, UART_PARITY_OK,
    UART_PARITY_MISMATCH, UART_PARITY_INDETERMINATE
  } uart_parity_result_e;

  // Packed logic is unsigned unless declared signed.
  typedef logic [63:0] uart_input_data_t;
  typedef logic [8:0] uart_observed_data_t;

  localparam longint unsigned UART_TICKS_PER_SECOND = 64'd1000000000000;
  localparam time UART_MAX_TICK = 64'hffffffffffffffff;

  function automatic time uart_rounded_tick(int unsigned half_bits, longint unsigned baud_rate);
    // Absolute offset from the frame origin, nearest tick with ties rounded up.
    return (half_bits * UART_TICKS_PER_SECOND + baud_rate) / (2 * baud_rate);
  endfunction

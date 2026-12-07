module uart_h4_top;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  import uart_h4_tests_pkg::*;
  `include "uvm_macros.svh"

  for (genvar index = 0; index < 23; index++) begin : links
    wire serial;
    uart_if tx_endpoint(serial);
    uart_if rx_endpoint(serial);
    initial begin
      uvm_config_db #(virtual uart_if)::set(null, "uvm_test_top",
                                          $sformatf("tx_%0d", index), tx_endpoint);
      uvm_config_db #(virtual uart_if)::set(null, "uvm_test_top",
                                          $sformatf("rx_%0d", index), rx_endpoint);
    end
  end

  initial begin
    #1ps;
    run_test();
  end

  initial begin
    #30ms;
    `uvm_fatal("UART_H4_TIMEOUT", "Loopback regression did not terminate")
  end
endmodule

module uart_h3_top;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  import uart_h3_tests_pkg::*;
  `include "uvm_macros.svh"

  for (genvar index = 0; index < 18; index++) begin : links
    wire serial;
    uart_if endpoint(serial);
    uart_h3_source source(serial);
    initial begin
      uvm_config_db #(virtual uart_if)::set(null, "uvm_test_top",
                                          $sformatf("line_%0d", index), endpoint);
      uvm_config_db #(virtual uart_h3_source)::set(null, "uvm_test_top",
                                                  $sformatf("source_%0d", index), source);
    end
  end

  initial begin
    #1ps;
    run_test();
  end

  initial begin
    #20ms;
    `uvm_fatal("UART_H3_TIMEOUT", "Monitor regression did not terminate")
  end
endmodule

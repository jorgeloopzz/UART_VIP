module uart_h1_top;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  import uart_h1_tests_pkg::*;
  `include "uvm_macros.svh"

  tri line_a;
  tri line_b;
  uart_if endpoint_a(line_a);
  uart_if endpoint_b(line_b);

  // Fixture-only sources identify the two physical bindings.
  assign line_a = 1'b1;
  assign line_b = 1'b0;

  initial begin
    uvm_config_db #(virtual uart_if)::set(null, "uvm_test_top", "line_a", endpoint_a);
    uvm_config_db #(virtual uart_if)::set(null, "uvm_test_top", "line_b", endpoint_b);
    run_test();
  end

  initial begin
    #1ns;
    `uvm_fatal("UART_H1_TIMEOUT", "The topology test did not terminate")
  end
endmodule

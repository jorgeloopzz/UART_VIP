module uart_h2_top;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  import uart_h2_tests_pkg::*;
  `include "uvm_macros.svh"

  for (genvar link_index = 0; link_index < 26; link_index++) begin : links
    tri serial_line;
    uart_if endpoint(serial_line);
    uart_h2_probe probe(serial_line);

    initial begin
      uvm_config_db #(virtual uart_if)::set(null, "uvm_test_top",
                                          $sformatf("line_%0d", link_index), endpoint);
      uvm_config_db #(virtual uart_h2_probe)::set(null, "uvm_test_top",
                                                $sformatf("probe_%0d", link_index), probe);
    end
  end

  initial begin
    #1ps;
    run_test();
  end

  initial begin
    #20ms;
    `uvm_fatal("UART_H2_TIMEOUT", "Driver regression did not terminate")
  end
endmodule

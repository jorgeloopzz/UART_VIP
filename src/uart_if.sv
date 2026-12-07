interface uart_if (inout wire serial);
  timeunit 1ps;
  timeprecision 1ps;

  logic drive_value;
  // HDL ownership starts released. This is not a VIP configuration choice.
  bit drive_enabled = 1'b0;

  assign serial = drive_enabled ? drive_value : 1'bz;

  modport monitor (input serial);
  modport driver (output drive_value, drive_enabled);
endinterface

interface uart_h3_source(output wire serial);
  timeunit 1ps;
  timeprecision 1ps;

  logic level = 1'bz;
  assign serial = level;

  function automatic time offset(int unsigned half_cells, longint unsigned baud);
    time numerator;
    time denominator;
    numerator = half_cells * 64'd1000000000000;
    denominator = 2 * baud;
    return numerator / denominator + (2 * (numerator % denominator) >= denominator);
  endfunction

  task automatic drive_frame(logic [8:0] data, int unsigned width, bit has_parity,
                             logic parity_level, int unsigned stops, logic [1:0] stop_levels,
                             longint unsigned baud, bit off_center_pulses);
    logic cells[$];
    time origin;
    cells.push_back(1'b0);
    for (int unsigned index = 0; index < width; index++)
      cells.push_back(data[index]);
    if (has_parity)
      cells.push_back(parity_level);
    for (int unsigned index = 0; index < stops; index++)
      cells.push_back(stop_levels[index]);

    origin = $time;
    foreach (cells[index]) begin
      level = cells[index];
      // Short pulses in a data cell and the last STOP, wholly before their centers.
      if (off_center_pulses && (index == 1 || index == cells.size() - 1)) begin
        #1ps;
        level = ~cells[index];
        #1ps;
        level = cells[index];
      end
      #(origin + offset(2 * (index + 1), baud) - $time);
    end
  endtask
endinterface

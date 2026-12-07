interface uart_h2_probe(input wire serial);
  timeunit 1ps;
  timeprecision 1ps;

  typedef struct packed {
    time tick;
    logic level;
  } edge_t;

  edge_t observed[$];
  edge_t predicted[$];
  logic first_level;
  logic predicted_level;
  bit recording;

  always @(serial)
    if (recording)
      observed.push_back('{tick: $time, level: serial});

  function automatic void begin_trace();
    observed.delete();
    predicted.delete();
    first_level = serial;
    predicted_level = serial;
    recording = 1;
  endfunction

  function automatic void expect_level(time tick, logic level);
    if (level !== predicted_level) begin
      predicted.push_back('{tick: tick, level: level});
      predicted_level = level;
    end
  endfunction

  function automatic logic level_at(time tick);
    logic level;
    level = first_level;
    foreach (observed[index]) begin
      if (observed[index].tick > tick)
        break;
      level = observed[index].level;
    end
    return level;
  endfunction

  function automatic string verify_trace();
    if (observed.size() != predicted.size())
      return $sformatf("saw %0d edges, expected %0d", observed.size(), predicted.size());
    foreach (predicted[index])
      if (observed[index] !== predicted[index])
        return $sformatf("edge %0d saw (%0d,%b), expected (%0d,%b)", index,
                         observed[index].tick, observed[index].level,
                         predicted[index].tick, predicted[index].level);
    return "";
  endfunction
endinterface

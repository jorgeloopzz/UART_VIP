// ===================================================================================
// Project:     UART Verification IP (VIP)
// Owner:       Jorge López Viera
// Created:     7 December 2026 (V1 completion)
// AI model:    OpenAI GPT-6 (Codex-assisted development)
// Purpose:     Public SystemVerilog/UVM package that includes the UART VIP
//              component headers in dependency order.
// ===================================================================================

package uart_pkg;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "uart_types.svh"

  `include "uart_agent_cfg.svh"

  `include "uart_transaction.svh"

  `include "uart_tx_helpers.svh"

  `include "uart_sequencer.svh"

  `include "uart_sequences.svh"

  `include "uart_coverage.svh"

  `include "uart_monitor.svh"

  `include "uart_driver.svh"

  `include "uart_agent.svh"
endpackage

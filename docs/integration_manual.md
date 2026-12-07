# Integration Manual — UART VIP V1

## Dependencias y alcance

El hito 1 requiere SystemVerilog, UVM 1.2 y Xcelium. El ejemplo disponible usa dos líneas HDL con niveles estáticos y no requiere un DUT. Valida configuración, topología y conexiones. La emisión y reconstrucción de tramas se incorporarán en sus hitos autorizados.

## Conexión en un entorno UVM

1. Instanciar un `uart_if` por conexión requerida y enlazar su puerto `serial` con la línea HDL de cuatro estados. El montaje debe asignar un conductor físico por línea. Para un DUT con TX y RX, el PASSIVE observa TX y el ACTIVE queda conectado a RX.
2. Transferir el handle de la interface al entorno. Construir un `uart_agent_cfg` y establecer todos los campos antes de construir el agent. Publicarlo bajo `cfg` con la ruta exacta de destino. Este fragmento va en el `build_phase` del padre, con `vif` ya obtenido del top.

   ```systemverilog
   uart_agent_cfg cfg;
   cfg = uart_agent_cfg::type_id::create("cfg_rx");
   cfg.mode = UART_ACTIVE;
   cfg.vif = vif;
   cfg.data_bits = 8;
   cfg.baud_rate = 115200;
   cfg.parity = UART_PARITY_NONE;
   cfg.stop_bits = 1;
   cfg.sampling_strategy = CENTER_SAMPLE;
   cfg.checking = UART_DISABLED;
   cfg.coverage = UART_DISABLED;
   uvm_config_db #(uart_agent_cfg)::set(this, "uart_rx", "cfg", cfg);
   uart_rx = uart_agent::type_id::create("uart_rx", this);
   ```

3. En `connect_phase`, conectar `uart_rx.analysis_port` al subscriber del entorno si aplica. En un ACTIVE, `get_sequencer()` queda disponible después de build. La prueba de referencia prepara y usa estas conexiones sin emitir tramas.

La interface y sus *modports* están en `src/uart_if.sv`. El package `uart_pkg` declara `uart_agent_cfg`, `uart_agent`, `uart_tx_item`, `uart_observation`, sus enums y el tipo `uart_sequencer`. El top y el package de tests dan un ejemplo completo del binding, las rutas y el subscriber.

## Ejecutar el hito 1 en EDA Playground

1. Elegir **Verilog/SystemVerilog**, biblioteca **UVM 1.2** y simulador **Cadence Xcelium**. Registrar la versión mostrada. La selección de la biblioteca corresponde a EDA Playground. [Opciones de EDA Playground](https://eda-playground.readthedocs.io/en/latest/settings.html).
2. Copiar estos cuatro archivos del repositorio en pestañas de **Testbench**, usando los nombres de archivo sin carpetas. Dejar **Design** vacío.

   | Archivo en el repositorio | Pestaña en EDA Playground |
   |---|---|
   | `src/uart_if.sv` | `uart_if.sv` |
   | `src/uart_pkg.sv` | `uart_pkg.sv` |
   | `tests/uart_h1_tests_pkg.sv` | `uart_h1_tests_pkg.sv` |
   | `fixtures/uart_h1_top.sv` | `uart_h1_top.sv` |

3. En la pestaña principal **Testbench**, incluir cada archivo una sola vez, en este orden.

   ```systemverilog
   `include "uart_if.sv"
   `include "uart_pkg.sv"
   `include "uart_h1_tests_pkg.sv"
   `include "uart_h1_top.sv"
   ```

4. Usar `-top uart_h1_top` en **Compile Options**. En **Run Options** usar `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=valid`. El test es dirigido y no requiere fijar semilla. Cada ejecución debe indicar su escenario.
5. Repetir la ejecución cambiando `+UART_H1_CASE` por cada valor de la tabla. Para aceptar un caso, comprobar el marcador `UART_H1_PASS` con el nombre exacto de ese caso y un resumen con cero UVM_ERROR y cero UVM_FATAL. Los casos negativos capturan el fatal esperado en la instancia objetivo y lo contabilizan antes de emitir el marcador. Un fatal inesperado, un diagnóstico que falta, hijos creados tras un rechazo o un timeout deben impedir la aceptación.

| Caso | Resultado esperado |
|---|---|
| `valid` | ACTIVE con tres hijos y PASSIVE con uno. Enlaces HDL y TLM comprobados, configuración aislada y los 18 formatos aceptados por la validación. A 1 ps, dos ticks por bit permiten un centro distinto de ambos bordes. |
| `passive_sequencer` | Además de las comprobaciones positivas, un `UART_SEQUENCER_UNAVAILABLE` capturado al solicitar el sequencer del PASSIVE. |
| `missing_cfg`, `null_cfg` | `UART_CFG_REQUIRED` para `cfg`. |
| `missing_mode`, `missing_vif`, `missing_data_bits`, `missing_baud`, `missing_parity`, `missing_stop_bits`, `missing_checking`, `missing_coverage` | `UART_CFG_REQUIRED` para el campo omitido. `missing_mode` incluye una elección de `is_active` heredada de UVM para comprobar que la elección propia del VIP sigue siendo obligatoria. |
| `missing_sampling`, `missing_sampling_passive` | `UART_CFG_REQUIRED` para `cfg.sampling_strategy` en ACTIVE y PASSIVE, respectivamente. |
| `invalid_data_bits`, `invalid_baud`, `invalid_stop_bits` | `UART_CFG_INVALID` para el campo fuera de rango. |
| `invalid_mode`, `unsupported_baud`, `unsupported_parity`, `unsupported_sampling`, `unsupported_sampling_passive` | `UART_CFG_UNSUPPORTED` para el campo correspondiente. El caso de baud usa una celda nominal de un tick, que carece de un centro representable entre sus bordes. Los dos casos de muestreo cubren ACTIVE y PASSIVE. |

Si aparece `UART_CFG_REQUIRED`, comprobar la clave, la ruta y la elección explícita del campo indicado. En `cfg.sampling_strategy`, asignar `CENTER_SAMPLE`. Si el baud resulta no soportado, comprobar que el formato y el valor permiten distinguir bordes y centros a la precisión de 1 ps. Si se rechaza `get_sequencer()`, comprobar que el agent sea ACTIVE y que su build haya finalizado correctamente.

## Evidencia del hito 1

El primer intento con Xcelium 25.03-s001 se detuvo en compilación con `CVMNMM`. Se corrigió el argumento formal `t` del subscriber de prueba para ajustarlo a UVM 1.2.

El 7 de diciembre de 2026 se ejecutó el caso `valid` con Xcelium **25.03-s001** y UVM **CDNS-1.2** en EDA Playground. El resumen aportado registra una aparición de `UART_H1_PASS`, cero `UVM_WARNING`, cero `UVM_ERROR` y cero `UVM_FATAL`. La simulación terminó mediante `$finish` a 1 ps. El fragmento aportado contiene el resumen y el cierre. Los 21 escenarios restantes están **NOT RUN**.

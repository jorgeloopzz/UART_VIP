# Integration Manual — UART VIP V1

## Dependencias y alcance

Los hitos 1 a 3 requieren SystemVerilog, UVM 1.2 y Xcelium. Los fixtures son autocontenidos y no requieren un DUT. El hito 1 valida configuración, topología y conexiones. El hito 2 verifica la emisión sobre el pin. El hito 3 verifica la recepción con una fuente HDL independiente.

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
5. Para ejecutar los 21 casos negativos en una sola simulación, usar `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=negative`. El resultado esperado incluye 21 marcadores `UART_H1_PASS`, uno por caso con `matches=1`, un `UART_H1_BATCH_PASS` con `passed=21 expected=21`, cero `UVM_ERROR` y cero `UVM_FATAL`.
6. Para reproducir un caso por separado, poner su nombre en `UART_H1_CASE`. Comprobar el nombre exacto en `UART_H1_PASS`. La matriz de casos, los criterios de aceptación y el estado de cada caso están en el [registro de validación del hito 1](hito_1_validation.md).

Si aparece `UART_CFG_REQUIRED`, comprobar la clave, la ruta y la elección explícita del campo indicado. En `cfg.sampling_strategy`, asignar `CENTER_SAMPLE`. Si el baud resulta no soportado, comprobar que el formato y el valor permiten distinguir bordes y centros a la precisión de 1 ps. Si se rechaza `get_sequencer()`, comprobar que el agent sea ACTIVE y que su build haya finalizado correctamente.

## Emitir un plan desde el test

En un test que ya construyó `uart_rx` como ACTIVE, usar `uart_tx_sequence` durante `run_phase`. Este ejemplo envía dos tramas de 8 bits con gap cero.

```systemverilog
uart_tx_sequence tx;
phase.raise_objection(this);
tx = uart_tx_sequence::type_id::create("tx");
tx.data_mode = UART_LIST;
tx.data_list = '{64'h58, 64'h96};
tx.inter_frame_delay = 0;
tx.injection = UART_LEGAL;
tx.start(uart_rx.get_sequencer());
phase.drop_objection(this);
```

`start()` regresa al terminar el último item, incluida su recuperación si aplica. La sequence y el driver pueden informar un fatal si el plan o el item incumplen el contrato. Usar una única fuente de conducción por línea. Si se utiliza una sequence propia, asignar `data` e `injection` de cada `uart_tx_item` y gestionar el gap desde el retorno de su `finish_item()`.

## Ejecutar el hito 2 y repetir el hito 1

Usar **Verilog/SystemVerilog**, **UVM 1.2** y **Cadence Xcelium**. Dejar **Design** vacío. Para correr ambos hitos desde una configuración de EDA Playground, crear estas pestañas con los archivos indicados.

| Orden | Archivo del repositorio |
|---|---|
| 1 | `src/uart_if.sv` |
| 2 | `src/uart_pkg.sv` |
| 3 | `fixtures/uart_h2_probe.sv` |
| 4 | `tests/uart_h1_tests_pkg.sv` |
| 5 | `tests/uart_h2_tests_pkg.sv` |
| 6 | `fixtures/uart_h1_top.sv` |
| 7 | `fixtures/uart_h2_top.sv` |

En la pestaña principal **Testbench**, incluir una vez cada archivo en el orden de la tabla, con su nombre sin carpeta. La otra opción es pegar en **Testbench** un archivo combinado con esas fuentes concatenadas en ese orden. Elegir un solo top por ejecución.

| Lote | Compile Options | Run Options | Resultado esperado |
|---|---|---|---|
| Driver y formatos | `-top uart_h2_top -svseed 12345` | `+UVM_TESTNAME=uart_h2_test +UART_H2_CASE=positive` | 26 casos y `UART_H2_BATCH_PASS` con `batch=positive passed=26 expected=26`. |
| Rechazo de planes e items | `-top uart_h2_top -svseed 12345` | `+UVM_TESTNAME=uart_h2_test +UART_H2_CASE=negative` | 19 casos, cada uno con `matches=1`, y `UART_H2_BATCH_PASS` con `batch=negative passed=19 expected=19`. |
| Regresión de topología | `-top uart_h1_top` | `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=valid` | `UART_H1_PASS` para `valid`. |
| Regresión de configuración | `-top uart_h1_top` | `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=negative` | 21 resultados individuales y `UART_H1_BATCH_PASS` con `passed=21 expected=21`. |

Se espera un resumen con cero UVM_ERROR y cero UVM_FATAL en los cuatro lanzamientos. El lote negativo también registra los fatales esperados que capturó el test. La prueba RANDOM fija la semilla 12345 del proceso antes de cada una de sus dos secuencias para comparar las trazas en una sola simulación. Consultar el [registro del hito 2](hito_2_validation.md) para el diagnóstico y la configuración de cada caso.

Los cuatro lanzamientos están confirmados en Xcelium 25.03-s001 con UVM CDNS-1.2. Pasaron 45 casos del hito 2 y 22 de la regresión del hito 1.

## Conectar el monitor

Para observar una línea conducida externamente, instanciar `uart_if` sobre el pin y crear el agent con `cfg.mode = UART_PASSIVE`. Asignar explícitamente el formato, `CENTER_SAMPLE`, checking y coverage. El modo ACTIVE también publica observaciones de su línea. Conectar `agent.analysis_port` a un subscriber UVM que reciba `uart_observation` en `connect_phase`. Cada publicación corresponde a una trama con START confirmado. El formato del DUT y el del VIP deben coincidir.

## Ejecutar el hito 3 en EDA Playground

Elegir **Verilog/SystemVerilog**, **UVM 1.2** y **Cadence Xcelium**. Mantener **Design** vacío. Para el monitor únicamente, cargar estas fuentes en **Testbench**, mediante pestañas con `include` o como archivo combinado, en el orden indicado.

1. `src/uart_if.sv`
2. `src/uart_pkg.sv`
3. `fixtures/uart_h3_source.sv`
4. `tests/uart_h3_tests_pkg.sv`
5. `fixtures/uart_h3_top.sv`

| Lote | Compile Options | Run Options | Resultado esperado |
|---|---|---|---|
| Formatos | `-top uart_h3_top -coverage u` | `+UVM_TESTNAME=uart_h3_test +UART_H3_CASE=formats` | `UART_H3_BATCH_PASS` con `batch=formats passed=18 expected=18`. |
| Casos límite y controles | `-top uart_h3_top -coverage u` | `+UVM_TESTNAME=uart_h3_test +UART_H3_CASE=edges` | `UART_H3_BATCH_PASS` con `batch=edges passed=13 expected=13`. |

`-coverage u` habilita los covergroups de usuario en Xcelium. Los lotes son dirigidos y no requieren semilla. Cada ejecución debe terminar con cero warnings sin capturar, cero errores y cero fatales. Consultar el [registro del hito 3](hito_3_validation.md) para los nombres y los diagnósticos por escenario.

Con la versión del hito 3 pasaron los dos lotes del monitor y los cuatro lanzamientos de regresión de los hitos 1 y 2. Xcelium 25.03-s001 registró 31 casos propios y 67 de regresión superados.

Para repetir los hitos 1 y 2 desde un archivo combinado con los tres tops, conservar el orden relativo de las fuentes de cada hito y cargar `uart_if.sv` y `uart_pkg.sv` una sola vez. Cambiar al top y test de la tabla del hito 2 y ejecutar sus cuatro lanzamientos. Seleccionar un único top por lanzamiento.

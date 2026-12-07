# Integration Manual — UART VIP V1

## Dependencias y alcance

Los hitos 1 a 3 requieren SystemVerilog, UVM 1.2 y Xcelium. Los fixtures son autocontenidos y no requieren un DUT. El hito 1 valida configuración, topología y conexiones. El hito 2 verifica la emisión sobre el pin. El hito 3 verifica la recepción con una fuente HDL independiente.

## Compilar la biblioteca reorganizada

Seleccionar SystemVerilog y UVM 1.2. Compilar `src/uart_if.sv` antes de `src/uart_pkg.sv`. En una compilación desde la raíz, añadir `+incdir+src`. `uart_pkg.sv` importa `uvm_pkg`, incluye las macros de UVM y resuelve sus headers por nombre dentro del package. Añadir los headers al directorio de inclusión y compilar solamente los puntos de entrada `.sv`.

El orden de inclusiones internas es el siguiente. Los tests y ejemplos importan `uart_pkg::*`.

1. `uart_types.svh`
2. `uart_agent_cfg.svh`
3. `uart_transaction.svh`
4. `uart_tx_helpers.svh`
5. `uart_sequencer.svh`
6. `uart_sequences.svh`
7. `uart_coverage.svh`
8. `uart_monitor.svh`
9. `uart_driver.svh`
10. `uart_agent.svh`

En EDA Playground, añadir los diez archivos `.svh` como pestañas de **Testbench** con esos nombres exactos y sin prefijo de carpeta. Añadir también `uart_if.sv`, `uart_pkg.sv` y las fuentes de la ejecución elegida. La pestaña principal incluye las fuentes `.sv` en el orden de cada sección. `uart_pkg.sv` incluye a su vez los headers. Dejar **Design** vacío. [Carga de archivos en EDA Playground](https://eda-playground.readthedocs.io/en/latest/settings.html#adding-files).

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
2. Añadir los diez headers y estos cuatro archivos del repositorio en pestañas de **Testbench**, usando los nombres de archivo sin carpetas. Dejar **Design** vacío.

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

Usar **Verilog/SystemVerilog**, **UVM 1.2** y **Cadence Xcelium**. Dejar **Design** vacío. Para correr ambos hitos desde una configuración de EDA Playground, añadir los diez headers y las pestañas de fuentes indicadas.

| Orden | Archivo del repositorio |
|---|---|
| 1 | `src/uart_if.sv` |
| 2 | `src/uart_pkg.sv` |
| 3 | `fixtures/uart_h2_probe.sv` |
| 4 | `tests/uart_h1_tests_pkg.sv` |
| 5 | `tests/uart_h2_tests_pkg.sv` |
| 6 | `fixtures/uart_h1_top.sv` |
| 7 | `fixtures/uart_h2_top.sv` |

En la pestaña principal **Testbench**, incluir una vez cada archivo en el orden de la tabla, con su nombre sin carpeta. Para validar la nueva estructura, conservar los headers en pestañas separadas. Elegir un solo top por ejecución.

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

Elegir **Verilog/SystemVerilog**, **UVM 1.2** y **Cadence Xcelium**. Mantener **Design** vacío. Para el monitor únicamente, cargar los diez headers y estas fuentes en **Testbench**, en el orden indicado.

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

## Integrar un DUT UART TX/RX

El ejemplo completo se encuentra en [uart_h4_dut_example.sv](../examples/uart_h4_dut_example.sv) y [uart_echo_dut.sv](../examples/uart_echo_dut.sv). El segundo archivo es RTL independiente. Para adaptar el montaje a otro DUT, sustituir su instancia y conservar el contrato de pines serie y las conexiones del entorno.

1. Conectar una `uart_if` al pin RX del DUT y otra al pin TX. El ACTIVE conduce RX y el DUT conduce TX. La línea RX del ejemplo tiene un pull-up débil mediante `tri1`, para que el DUT vea idle alto antes de que el ACTIVE tome el pin.
2. Desde el módulo top, pasar las interfaces virtuales al test con `uvm_config_db #(virtual uart_if)`. Crear un `uart_agent_cfg` diferente por extremo y asignar `mode`, `vif`, `data_bits`, `baud_rate`, `parity`, `stop_bits`, `sampling_strategy`, `checking` y `coverage`. Usar `UART_ACTIVE` en la conexión a RX y `UART_PASSIVE` en la conexión a TX.
3. Configurar el reloj, reset y formato propios del DUT. El ejemplo usa 100 MHz y 16 ciclos por bit, con formato 8N1 y baud 6 250 000. Libera reset a 100 ns y empieza a enviar tras 200 ns de espera en `run_phase`. El echo es síncrono y admite una respuesta en vuelo. Su gap de 2 us deja tiempo para completar cada respuesta. Para otro DUT, adaptar el ritmo, el reset y las expectativas al hardware.
4. Conectar cada `agent.analysis_port` a un subscriber en `connect_phase`. Tras reset, iniciar `uart_tx_sequence` con `to_dut.get_sequencer()`. En este ejemplo, `UART_LIST` envía `96`, `00`, `FF` y `58` hex. Comprobar el orden, la cantidad y los estados de ambos streams. La espera de 4 us tras la última entrada permite recibir el último eco y detectar observaciones adicionales.

El entorno de ejemplo usa la configuración, el sequencer, la sequence, las observaciones y los analysis ports públicos. Lo que cambia al sustituir el DUT es el montaje y la lógica de verificación asociada al DUT.

## Ejecutar los hitos 1 a 4 en EDA Playground

Seleccionar **Verilog/SystemVerilog**, **UVM 1.2** y **Cadence Xcelium**. Dejar **Design** vacío y usar un único top por lanzamiento. Para validar el refactoring con todos los lotes, añadir los diez headers y las fuentes siguientes como pestañas de **Testbench**. En la pestaña principal, incluir cada fuente por su nombre sin carpeta una sola vez y en el orden indicado.

1. `src/uart_if.sv`, `src/uart_pkg.sv`.
2. `fixtures/uart_h2_probe.sv`, `fixtures/uart_h3_source.sv`.
3. `tests/uart_h1_tests_pkg.sv`, `tests/uart_h2_tests_pkg.sv`, `tests/uart_h3_tests_pkg.sv`, `tests/uart_h4_tests_pkg.sv`.
4. `fixtures/uart_h1_top.sv`, `fixtures/uart_h2_top.sv`, `fixtures/uart_h3_top.sv`, `fixtures/uart_h4_top.sv`.
5. `examples/uart_echo_dut.sv`, `examples/uart_h4_dut_example.sv`.

| Lote | Compile Options | Run Options | Marcador esperado |
|---|---|---|---|
| H1 topología | `-top uart_h1_top` | `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=valid` | `UART_H1_PASS`, 1 caso |
| H1 rechazos | `-top uart_h1_top` | `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=negative` | `UART_H1_BATCH_PASS`, 21/21 |
| H2 positivos | `-top uart_h2_top -svseed 12345` | `+UVM_TESTNAME=uart_h2_test +UART_H2_CASE=positive` | `UART_H2_BATCH_PASS`, 26/26 |
| H2 negativos | `-top uart_h2_top -svseed 12345` | `+UVM_TESTNAME=uart_h2_test +UART_H2_CASE=negative` | `UART_H2_BATCH_PASS`, 19/19 |
| H3 formatos | `-top uart_h3_top -coverage u` | `+UVM_TESTNAME=uart_h3_test +UART_H3_CASE=formats` | `UART_H3_BATCH_PASS`, 18/18 |
| H3 casos límite | `-top uart_h3_top -coverage u` | `+UVM_TESTNAME=uart_h3_test +UART_H3_CASE=edges` | `UART_H3_BATCH_PASS`, 13/13 |
| H4 loopback e independencia | `-top uart_h4_top -coverage u -svseed 12345` | `+UVM_TESTNAME=uart_h4_test` | `UART_H4_BATCH_PASS`, 23/23 |
| H4 ejemplo TX/RX | `-top uart_h4_dut_top -coverage u` | `+UVM_TESTNAME=uart_example_test` | `UART_H4_DUT_PASS`, 4 entradas y 4 ecos |

Cada lote debe mostrar su marcador y terminar con cero warnings sin capturar, cero errores y cero fatales. La validación independiente y el loopback son complementarios. Los resultados de la repetición de los 98 casos y de los 24 nuevos se registran en [hito_4_validation.md](hito_4_validation.md).

Los ocho lanzamientos pasaron con la versión del hito 4 en EDA Playground con Xcelium 25.03-s001 y UVM CDNS-1.2.

Conservar los mismos top, tests, opciones y marcadores al usar la versión reorganizada. Los mismos ocho lanzamientos pasaron con 122/122 casos tras separar los headers. Consultar [refactoring_validation.md](refactoring_validation.md).

# Hito 1 — Validación del UART VIP

## Resumen

**22 de 22 pruebas superadas (100 % del total)**. 22 PASS, cero FAIL y cero casos pendientes.

La regresión se repitió con el código de los hitos 2 y 3 en Xcelium 25.03-s001. En ambas versiones pasaron la topología y los 21 casos de rechazo.

| ID | Escenario | Estado |
|---|---|---|
| H1-01 | `valid` | **PASS** |
| H1-02 | `passive_sequencer` | **PASS** |
| H1-03 | `missing_cfg` | **PASS** |
| H1-04 | `null_cfg` | **PASS** |
| H1-05 | `missing_mode` | **PASS** |
| H1-06 | `invalid_mode` | **PASS** |
| H1-07 | `missing_vif` | **PASS** |
| H1-08 | `missing_data_bits` | **PASS** |
| H1-09 | `invalid_data_bits` | **PASS** |
| H1-10 | `missing_baud` | **PASS** |
| H1-11 | `invalid_baud` | **PASS** |
| H1-12 | `unsupported_baud` | **PASS** |
| H1-13 | `missing_parity` | **PASS** |
| H1-14 | `unsupported_parity` | **PASS** |
| H1-15 | `missing_stop_bits` | **PASS** |
| H1-16 | `invalid_stop_bits` | **PASS** |
| H1-17 | `missing_sampling` | **PASS** |
| H1-18 | `unsupported_sampling` | **PASS** |
| H1-19 | `missing_sampling_passive` | **PASS** |
| H1-20 | `unsupported_sampling_passive` | **PASS** |
| H1-21 | `missing_checking` | **PASS** |
| H1-22 | `missing_coverage` | **PASS** |

## Configuración y criterio comunes

El top es `uart_h1_top` y la clase de test es `uart_h1_test`. Cada nombre de escenario es el valor de `UART_H1_CASE`. La **configuración base** es ACTIVE A, 8N1 a 115 200 baud, virtual interface A, `CENTER_SAMPLE`, checking y coverage `UART_DISABLED`. Los casos modifican solo lo que se indica en su ficha. El fixture conecta dos líneas estáticas y el hito 1 no transmite tramas.

Para un rechazo de configuración se exige exactamente un `UVM_FATAL` del agent A con el ID y el texto indicados, y cero hijos al terminar el build. Para `passive_sequencer` el emisor esperado es B. El capturador deja que UVM procese cualquier fatal distinto o repetido. Una coincidencia ausente, un error imprevisto o un timeout impiden aceptar el caso.

## Regresión de los casos negativos

En EDA Playground con Xcelium y UVM 1.2, seleccionar `+UVM_TESTNAME=uart_h1_test +UART_H1_CASE=negative`. Este modo ejecuta en una simulación los 21 escenarios negativos, incluyendo `passive_sequencer`. Cada escenario tiene su propio entorno UVM, rutas de configuración y capturador. Los 20 casos de configuración se comprueban en build y el acceso al sequencer se prueba después de conectar la topología. El valor `negative` selecciona un lote de los casos existentes.

El éxito exige **21 líneas `UART_H1_PASS` con 21 nombres distintos de la tabla, `matches=1` en cada línea, `UART_H1_BATCH_PASS` con `passed=21 expected=21`, cero `UVM_ERROR` y cero `UVM_FATAL`**. Para reproducir un fallo, volver a lanzar solo el nombre del escenario con el mismo top y test. La configuración de EDA se describe en el [Integration Manual](integration_manual.md).

## Fichas por escenario

### H1-01 · `valid`

- **Test** `uart_h1_test` con `UART_H1_CASE=valid`.
- **Objetivo.** Verificar la construcción y las conexiones de agents con configuraciones válidas.
- **Configuración.** ACTIVE A con 8N1 a 115 200 baud; PASSIVE B con 9O2 a 9 600 baud, checking y coverage `UART_ENABLED`. Ambos con `CENTER_SAMPLE`. Se modifica la configuración original de A después del build y se prueban los 18 formatos fuera de la topología.
- **Comportamiento y diagnóstico esperados.** Tres hijos funcionales en ACTIVE y uno en PASSIVE. Las conexiones HDL y driver/sequencer funcionan, el puerto de observaciones reenvía una sonda TLM y la copia validada de A conserva modo y binding. El validador acepta los 18 formatos y una celda de dos ticks. Se espera `UART_H1_PASS` sin errores ni fatales. La sonda TLM comprueba el cableado del puerto.
- **Estado.** **PASS**.

### H1-02 · `passive_sequencer`

- **Test** `uart_h1_test` con `UART_H1_CASE=passive_sequencer`.
- **Objetivo.** Verificar la restricción de acceso al sequencer de un PASSIVE.
- **Configuración.** Misma pareja válida de `valid`. Se llama a `get_sequencer()` sobre B.
- **Comportamiento y diagnóstico esperados.** B conserva solo su monitor y la llamada devuelve `null`. Un `UART_SEQUENCER_UNAVAILABLE` de B con el mensaje `A sequencer is available after a successful ACTIVE build`. Comprueba que el API no entrega un handle de estímulo en modo pasivo.
- **Estado.** **PASS**.

### H1-03 · `missing_cfg`

- **Test** `uart_h1_test` con `UART_H1_CASE=missing_cfg`.
- **Objetivo.** Detectar que falta el objeto de configuración del agent.
- **Configuración.** No se registra la clave `cfg` para A.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_REQUIRED` con mensaje `cfg`. Previene que la topología arranque con valores implícitos.
- **Estado.** **PASS**.

### H1-04 · `null_cfg`

- **Test** `uart_h1_test` con `UART_H1_CASE=null_cfg`.
- **Objetivo.** Detectar una entrada registrada con handle nulo.
- **Configuración.** Se registra la clave `cfg` con handle `null`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_REQUIRED` con mensaje `cfg`. Comprueba que la existencia de la clave por sí sola sea insuficiente.
- **Estado.** **PASS**.

### H1-05 · `missing_mode`

- **Test** `uart_h1_test` con `UART_H1_CASE=missing_mode`.
- **Objetivo.** Exigir la selección explícita del modo del VIP.
- **Configuración.** Se omite `cfg.mode` y se configura el `is_active` heredado de UVM con `UVM_ACTIVE`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_REQUIRED` con mensaje `cfg.mode`. Evita que la configuración heredada decida el modo del VIP.
- **Estado.** **PASS**.

### H1-06 · `invalid_mode`

- **Test** `uart_h1_test` con `UART_H1_CASE=invalid_mode`.
- **Objetivo.** Rechazar un código de modo no soportado que sea distinto del sentinel de ausencia.
- **Configuración.** `cfg.mode = uart_mode_e'(99)`. Se comprueba que el código 99 llegue al objeto antes del build del agent.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_UNSUPPORTED` con mensaje `cfg.mode` y cero hijos. El requisito distingue un código fuera del conjunto soportado de un campo omitido.
- **Estado.** **PASS**.

### H1-07 · `missing_vif`

- **Test** `uart_h1_test` con `UART_H1_CASE=missing_vif`.
- **Objetivo.** Exigir una conexión HDL.
- **Configuración.** Se omite `cfg.vif`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_REQUIRED` con mensaje `cfg.vif`. Previene construir componentes conectados a un handle nulo.
- **Estado.** **PASS**.

### H1-08 · `missing_data_bits`

- **Test** `uart_h1_test` con `UART_H1_CASE=missing_data_bits`.
- **Objetivo.** Exigir la selección del ancho UART.
- **Configuración.** Se omite `cfg.data_bits`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_REQUIRED` con mensaje `cfg.data_bits`. Distingue la ausencia de ancho de un valor fuera de rango.
- **Estado.** **PASS**.

### H1-09 · `invalid_data_bits`

- **Test** `uart_h1_test` con `UART_H1_CASE=invalid_data_bits`.
- **Objetivo.** Aplicar el conjunto de anchos soportados.
- **Configuración.** `cfg.data_bits = 6`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_INVALID` con mensaje `cfg.data_bits`. Verifica que el VIP rechace un ancho fuera de 7, 8 y 9.
- **Estado.** **PASS**.

### H1-10 · `missing_baud`

- **Test** `uart_h1_test` con `UART_H1_CASE=missing_baud`.
- **Objetivo.** Exigir el baud rate explícito.
- **Configuración.** Se omite `cfg.baud_rate`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_REQUIRED` con mensaje `cfg.baud_rate`. Previene adoptar un baud por defecto.
- **Estado.** **PASS**.

### H1-11 · `invalid_baud`

- **Test** `uart_h1_test` con `UART_H1_CASE=invalid_baud`.
- **Objetivo.** Rechazar un baud de cero.
- **Configuración.** `cfg.baud_rate = 0`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_INVALID` con mensaje `cfg.baud_rate`. Comprueba el dominio de entrada antes de calcular el período.
- **Estado.** **PASS**.

### H1-12 · `unsupported_baud`

- **Test** `uart_h1_test` con `UART_H1_CASE=unsupported_baud`.
- **Objetivo.** Rechazar un baud positivo no representable con la precisión del VIP.
- **Configuración.** `cfg.baud_rate = 1 000 000 000 000`. A 1 ps el período nominal es un tick.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_UNSUPPORTED` con mensaje `cfg.baud_rate`. Comprueba que un centro indistinguible de un borde invalida la configuración.
- **Estado.** **PASS**.

### H1-13 · `missing_parity`

- **Test** `uart_h1_test` con `UART_H1_CASE=missing_parity`.
- **Objetivo.** Exigir la elección de paridad.
- **Configuración.** Se omite `cfg.parity`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_REQUIRED` con mensaje `cfg.parity`. La paridad NONE también requiere una selección explícita.
- **Estado.** **PASS**.

### H1-14 · `unsupported_parity`

- **Test** `uart_h1_test` con `UART_H1_CASE=unsupported_parity`.
- **Objetivo.** Rechazar un código de paridad ajeno al enum soportado.
- **Configuración.** `cfg.parity = uart_parity_e'(99)`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_UNSUPPORTED` con mensaje `cfg.parity`. Comprueba el rechazo de un valor introducido mediante un cast.
- **Estado.** **PASS**.

### H1-15 · `missing_stop_bits`

- **Test** `uart_h1_test` con `UART_H1_CASE=missing_stop_bits`.
- **Objetivo.** Exigir la cantidad explícita de STOP.
- **Configuración.** Se omite `cfg.stop_bits`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_REQUIRED` con mensaje `cfg.stop_bits`. Evita asumir una longitud de STOP.
- **Estado.** **PASS**.

### H1-16 · `invalid_stop_bits`

- **Test** `uart_h1_test` con `UART_H1_CASE=invalid_stop_bits`.
- **Objetivo.** Aplicar los valores de STOP admitidos.
- **Configuración.** `cfg.stop_bits = 3`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_INVALID` con mensaje `cfg.stop_bits`. Comprueba que solo se aceptan 1 y 2.
- **Estado.** **PASS**.

### H1-17 · `missing_sampling`

- **Test** `uart_h1_test` con `UART_H1_CASE=missing_sampling`.
- **Objetivo.** Exigir una estrategia explícita en ACTIVE.
- **Configuración.** Modo ACTIVE. Se omite `cfg.sampling_strategy`, que conserva `UNSET`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_REQUIRED` con mensaje `cfg.sampling_strategy`. Confirma que el sentinel no habilita una estrategia operativa.
- **Estado.** **PASS**.

### H1-18 · `unsupported_sampling`

- **Test** `uart_h1_test` con `UART_H1_CASE=unsupported_sampling`.
- **Objetivo.** Rechazar una estrategia ajena a V1 en ACTIVE.
- **Configuración.** Modo ACTIVE. `cfg.sampling_strategy = uart_sampling_strategy_e'(99)`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_UNSUPPORTED` con mensaje `cfg.sampling_strategy`. Se comprueba antes de crear driver, sequencer o monitor.
- **Estado.** **PASS**.

### H1-19 · `missing_sampling_passive`

- **Test** `uart_h1_test` con `UART_H1_CASE=missing_sampling_passive`.
- **Objetivo.** Exigir una estrategia explícita en PASSIVE.
- **Configuración.** Modo PASSIVE. Se omite `cfg.sampling_strategy`, que conserva `UNSET`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_REQUIRED` con mensaje `cfg.sampling_strategy`. Comprueba que la obligación se aplica también al agent pasivo.
- **Estado.** **PASS**.

### H1-20 · `unsupported_sampling_passive`

- **Test** `uart_h1_test` con `UART_H1_CASE=unsupported_sampling_passive`.
- **Objetivo.** Rechazar una estrategia ajena a V1 en PASSIVE.
- **Configuración.** Modo PASSIVE. `cfg.sampling_strategy = uart_sampling_strategy_e'(99)`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_UNSUPPORTED` con mensaje `cfg.sampling_strategy`. Comprueba el rechazo antes de crear el monitor pasivo.
- **Estado.** **PASS**.

### H1-21 · `missing_checking`

- **Test** `uart_h1_test` con `UART_H1_CASE=missing_checking`.
- **Objetivo.** Exigir una elección explícita para los diagnósticos.
- **Configuración.** Se omite `cfg.checking`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_REQUIRED` con mensaje `cfg.checking`. Distingue omitir el campo de elegir `UART_DISABLED`.
- **Estado.** **PASS**.

### H1-22 · `missing_coverage`

- **Test** `uart_h1_test` con `UART_H1_CASE=missing_coverage`.
- **Objetivo.** Exigir una elección explícita para la recogida de coverage.
- **Configuración.** Se omite `cfg.coverage`.
- **Comportamiento y diagnóstico esperados.** `UART_CFG_REQUIRED` con mensaje `cfg.coverage`. Verifica la obligación de configuración en hito 1. La recogida efectiva se prueba en un hito posterior.
- **Estado.** **PASS**.

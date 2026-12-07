# Hito 4 — Integración y regresión del UART VIP

## Estado

**24 de 24 casos propios y 98 de 98 casos de regresión superados.** El 7 de diciembre de 2026 se ejecutaron los ocho lotes con las fuentes del hito 4 en EDA Playground con Xcelium 25.03-s001 y UVM CDNS-1.2. El commit `225ddad` conserva la referencia previa de los hitos 1–3.

El loopback registró 23 resultados individuales, `UART_H4_BATCH_PASS` y los nueve avisos esperados. El ejemplo registró `UART_H4_DUT_PASS` tras comprobar las cuatro entradas y los cuatro ecos. Los seis lotes de regresión registraron los 98 resultados esperados. Todos los lanzamientos terminaron con cero warnings, cero errores y cero fatales sin capturar. Los lanzamientos con coverage generaron sus archivos de cobertura.

El responsable aprobó y cerró formalmente el hito 4 y confirmó la validación funcional de la V1 con 122/122 casos superados.

## Criterios

El lote `uart_h4_test` monta 23 enlaces independientes en paralelo. Cada enlace tiene un agent ACTIVE y otro PASSIVE sobre la misma línea, con dos handles de interface explícitos. Las configuraciones coinciden dentro de cada enlace y varían entre enlaces. Se comprueba el solapamiento real del tráfico entre `format_7N1` y `format_9E2`. Los LIST usan cero, máximo del ancho y un tercer dato distinto por enlace. El test compara las observaciones contra el plan y contra el monitor local. Para RANDOM se compara la secuencia observada en ambos extremos y se exige variedad, rango, cantidad y estados correctos. La validación independiente de la forma de onda y de la decodificación se conserva en los hitos 2 y 3.

Cada enlace verifica el número exacto de observaciones, el orden temporal, que los objetos sean distintos y la ausencia de eventos adicionales durante una ventana posterior. El auditor de coverage del test comprueba 45 collectors habilitados, sus formatos, la correspondencia por handle entre muestras y observaciones de cada puerto y la ausencia de hits en el enlace silencioso. El caso de framing comprueba por separado la supresión de diagnósticos y coverage en el PASSIVE. Los avisos esperados del lote son seis de paridad y tres de STOP, sin warnings, errores o fatales sin capturar.

El ejemplo `uart_example_test` verifica el DUT desde sus dos pines, mediante configuración, sequence, sequencer y analysis ports públicos. Los tests de integración son autocontenidos y usan un watchdog. La aceptación del hito exige 24 casos propios y 98 casos de regresión superados.

## Casos del hito

| ID | Escenario | Configuración | Objetivo y comportamiento esperado | Resultado | Estado |
|---|---|---|---|---|---|
| H4-01 | `format_7N1` | 7N1 a 115 200 baud. LIST legal, tres datos. Gap 0 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-02 | `format_7N2` | 7N2 a 115 200 baud. LIST legal, tres datos. Gap 17 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-03 | `format_7E1` | 7E1 a 9 600 baud. LIST legal, tres datos. Gap 0 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-04 | `format_7E2` | 7E2 a 9 600 baud. LIST legal, tres datos. Gap 17 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-05 | `format_7O1` | 7O1 a 500 000 000 000 baud. LIST legal, tres datos. Gap 0 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-06 | `format_7O2` | 7O2 a 500 000 000 000 baud. LIST legal, tres datos. Gap 17 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-07 | `format_8N1` | 8N1 a 115 200 baud. LIST legal, tres datos. Gap 0 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-08 | `format_8N2` | 8N2 a 115 200 baud. LIST legal, tres datos. Gap 17 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-09 | `format_8E1` | 8E1 a 9 600 baud. LIST legal, tres datos. Gap 0 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-10 | `format_8E2` | 8E2 a 9 600 baud. LIST legal, tres datos. Gap 17 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-11 | `format_8O1` | 8O1 a 500 000 000 000 baud. LIST legal, tres datos. Gap 0 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-12 | `format_8O2` | 8O2 a 500 000 000 000 baud. LIST legal, tres datos. Gap 17 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-13 | `format_9N1` | 9N1 a 115 200 baud. LIST legal, tres datos. Gap 0 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-14 | `format_9N2` | 9N2 a 115 200 baud. LIST legal, tres datos. Gap 17 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-15 | `format_9E1` | 9E1 a 9 600 baud. LIST legal, tres datos. Gap 0 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-16 | `format_9E2` | 9E2 a 9 600 baud. LIST legal, tres datos. Gap 17 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-17 | `format_9O1` | 9O1 a 500 000 000 000 baud. LIST legal, tres datos. Gap 0 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-18 | `format_9O2` | 9O2 a 500 000 000 000 baud. LIST legal, tres datos. Gap 17 ps. | Comparar cantidad, orden, datos y estados en ACTIVE y PASSIVE. Verificar el ownership de ambas instancias de coverage. | Lote loopback confirmado | **PASS** |
| H4-19 | `fixed` | 8N1 a 115 200 baud. FIXED legal con `0x58` y cantidad 3. | Recibir tres valores iguales en orden, sin repeticiones adicionales. | Lote loopback confirmado | **PASS** |
| H4-20 | `random` | 9N2 a 115 200 baud. RANDOM legal, cantidad 8, `-svseed 12345`. | Comprobar ocho datos válidos y variados. Igualdad en orden entre ambos monitores de la misma línea. | Lote loopback confirmado | **PASS** |
| H4-21 | `parity_error` | 7E1 a 9 600 baud. LIST de tres datos con `UART_PARITY_ERROR`. Checking y coverage habilitados en ambos extremos. | Conservar payload y orden. Marcar tres errores de paridad y capturar tres avisos exactos por extremo. | Lote loopback confirmado | **PASS** |
| H4-22 | `framing_error` | 9O2 a 115 200 baud. LIST de tres datos con `UART_FRAMING_ERROR`. Checking y coverage deshabilitados en PASSIVE. | Marcar framing en ambos extremos y recuperar la siguiente trama. Capturar tres avisos solo en ACTIVE. Confirmar ausencia de collector en PASSIVE. | Lote loopback confirmado | **PASS** |
| H4-23 | `idle_isolation` | 7N1 a 9 600 baud. Link sin estímulo, checking y coverage habilitados. | Cero observaciones y cero coverage en ambos extremos mientras los demás enlaces transmiten. | Lote loopback confirmado | **PASS** |
| H4-24 | `external_echo` | DUT de ejemplo independiente, 8N1 a 6 250 000 baud, reloj de 100 MHz y LIST `96`, `00`, `FF`, `58` hex. | Comparar cuatro observaciones hacia RX y cuatro ecos desde TX con la lista original. El eco debe comenzar tras la muestra de STOP de su trama de entrada. | Cuatro entradas y cuatro ecos confirmados | **PASS** |

## Regresión de referencia

| Lote | Casos esperados en la versión del hito 4 | Estado |
|---|---:|---|
| H1 `valid` | 1 | **PASS** |
| H1 `negative` | 21 | **PASS** |
| H2 `positive` | 26 | **PASS** |
| H2 `negative` | 19 | **PASS** |
| H3 `formats` | 18 | **PASS** |
| H3 `edges` | 13 | **PASS** |

El orden de compilación, las opciones de Xcelium y los marcadores de aceptación están en el [Integration Manual](integration_manual.md). Registrar solo resultados observados.

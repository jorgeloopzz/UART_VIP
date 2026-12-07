# Hito 3 — Validación independiente del monitor UART

## Estado

**31 de 31 casos superados (100 % de los casos).** Ambos lotes pasaron el 7 de diciembre de 2026 en EDA Playground con Xcelium 25.03-s001 y UVM CDNS-1.2. Los dos resúmenes confirman el marcador de cierre y el recuento exacto de casos, con cero errores, cero fatales y cero warnings sin capturar. El lote `edges` capturó los 14 avisos esperados. Xcelium generó archivos de coverage en ambos lanzamientos.

Las regresiones con el código del hito 3 también pasaron el 7 de diciembre de 2026 con Xcelium 25.03-s001 y UVM CDNS-1.2.

| Regresión | Resultado |
|---|---|
| Hito 1 · Topología | 1/1 PASS |
| Hito 1 · Rechazos | 21/21 PASS |
| Hito 2 · Driver y formatos | 26/26 PASS |
| Hito 2 · Rechazos | 19/19 PASS |

En total pasaron **67 de 67 casos de regresión**. Los cuatro lanzamientos terminaron con cero warnings, cero errores y cero fatales sin capturar. Los lotes de rechazo capturaron los 21 y 19 fatales esperados, respectivamente.

## Criterio común

`uart_h3_top` conecta una fuente HDL independiente a un agent PASSIVE por caso. El test `uart_h3_test` compara observaciones TLM en orden, incluyendo cantidad, datos de cuatro estados, ancho, timestamps, paridad, framing y muestra desconocida. Una ventana final de dos bits detecta observaciones espurias y un watchdog de 20 ms evita aceptar un caso bloqueado. La prueba exige al menos una trama esperada por escenario e inspecciona el número exacto de avisos de cada ID, texto y monitor emisor. Los avisos esperados se capturan. Se espera un cierre con cero warnings sin capturar, cero errores y cero fatales.

En `formats`, todos los casos usan `CENTER_SAMPLE`, checking y coverage habilitados. Cada fuente envía cero y el máximo back-to-back, y luego un patrón asimétrico con más de un bit de separación. El patrón es `0x196` en 9 bits y `0x58` en 7 u 8 bits. Se esperan tres observaciones legales sin diagnósticos y hits en los crosses de formato y paridad, en el resultado legal y en las tres categorías de dato válido.

## Lote formats

| ID | Escenario | Configuración | Objetivo | Resultado y estado |
|---|---|---|---|---|
| H3-F01 | `format_7N1` | 7N1 a 115 200 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F02 | `format_7N2` | 7N2 a 115 200 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F03 | `format_7E1` | 7E1 a 9 600 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F04 | `format_7E2` | 7E2 a 9 600 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F05 | `format_7O1` | 7O1 a 500 000 000 000 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F06 | `format_7O2` | 7O2 a 500 000 000 000 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F07 | `format_8N1` | 8N1 a 115 200 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F08 | `format_8N2` | 8N2 a 115 200 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F09 | `format_8E1` | 8E1 a 9 600 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F10 | `format_8E2` | 8E2 a 9 600 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F11 | `format_8O1` | 8O1 a 500 000 000 000 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F12 | `format_8O2` | 8O2 a 500 000 000 000 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F13 | `format_9N1` | 9N1 a 115 200 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F14 | `format_9N2` | 9N2 a 115 200 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F15 | `format_9E1` | 9E1 a 9 600 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F16 | `format_9E2` | 9E2 a 9 600 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F17 | `format_9O1` | 9O1 a 500 000 000 000 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |
| H3-F18 | `format_9O2` | 9O2 a 500 000 000 000 baud | Decodificar las tres tramas, con bordes back-to-back y gap, y comprobar sus bins. | **PASS** |

Se esperan 18 marcadores `UART_H3_PASS` y `UART_H3_BATCH_PASS` con `batch=formats passed=18 expected=18`.

## Lote edges

Todos los casos usan 115 200 baud y `CENTER_SAMPLE`. El checking se habilita salvo en `checking_off`. El coverage se habilita en los casos indicados y se comprueba la ausencia del subscriber cuando está deshabilitado.

| ID | Escenario | Configuración | Objetivo y resultado esperado | Resultado y estado |
|---|---|---|---|---|
| H3-E01 | `center_only` | 8N2, pulsos breves fuera del centro de D0 y del último STOP | Dato y STOP correctos. Una observación y ningún diagnóstico. | **PASS** |
| H3-E02 | `false_start` | 8N1, START bajo durante un cuarto de bit | Descartar el candidato y emitir `UART_RX_START_REJECTED` / `start`. Recibir la trama legal posterior. | **PASS** |
| H3-E03 | `start_x` | 8N1, X en el centro del START | Descartar y emitir `UART_RX_START_REJECTED` / `start`. Recibir la trama legal posterior. | **PASS** |
| H3-E04 | `parity_even` | 8E1, dato `0x58` y paridad 0 | Clasificar `UART_PARITY_MISMATCH`, emitir `UART_RX_PARITY` / `parity` y comprobar la trama legal posterior. | **PASS** |
| H3-E05 | `parity_odd` | 8O2, dato `0x58` y paridad 1 | Clasificar `UART_PARITY_MISMATCH`, emitir `UART_RX_PARITY` / `parity` y comprobar la trama legal posterior. | **PASS** |
| H3-E06 | `stop_first` | 8N2, primer STOP bajo y segundo alto, coverage habilitado | Publicar framing error y emitir `UART_RX_STOP` / `stop`. Recibir la siguiente trama back-to-back. | **PASS** |
| H3-E07 | `stop_last` | 8N2, segundo STOP bajo | Publicar framing error y emitir `UART_RX_STOP` / `stop`. Rearmar tras volver al alto. | **PASS** |
| H3-E08 | `rearm` | 8N2, último STOP bajo y secuencia posterior bajo, Z, bajo, alto | Solo publicar la trama con framing error y la trama posterior al flanco desde alto conocido. Un `UART_RX_STOP`. | **PASS** |
| H3-E09 | `data_xz` | 8E1, X y Z en bits de datos, coverage habilitado | Preservar ambos estados y marcar paridad indeterminada. Emitir `UART_RX_PARITY` y `UART_RX_UNKNOWN`. | **PASS** |
| H3-E10 | `parity_x` | 8E1, X en el bit de paridad | Paridad indeterminada con dato intacto. Emitir `UART_RX_PARITY` y `UART_RX_UNKNOWN`. | **PASS** |
| H3-E11 | `stop_z` | 8N1, Z en el STOP, coverage habilitado | Marcar framing y muestra desconocida. Emitir `UART_RX_STOP` y `UART_RX_UNKNOWN`. | **PASS** |
| H3-E12 | `checking_off` | 8E2, checking deshabilitado y coverage habilitado | Publicar el error de paridad y framing y recoger coverage sin emitir diagnósticos. Recibir la trama legal posterior. | **PASS** |
| H3-E13 | `coverage_mix` | 9E2, coverage habilitado; error de paridad en dato cero y tres datos legales | Excluir el dato inválido de los bins de datos válidos. Cubrir cero, máximo y otro valor con las tramas legales. Comprobar ambos crosses. | **PASS** |

Se esperan 13 marcadores `UART_H3_PASS` y `UART_H3_BATCH_PASS` con `batch=edges passed=13 expected=13`. Consultar el [Integration Manual](integration_manual.md) para el montaje y las opciones de cobertura.

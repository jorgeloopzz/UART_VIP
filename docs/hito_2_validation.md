# Hito 2 — Validación independiente del driver UART

## Estado

**45 de 45 casos superados (100 %).** La regresión del [hito 1](hito_1_validation.md) también pasó con el código del hito 2, con 22 de 22 casos superados.

Los 26 casos positivos y los 19 negativos volvieron a pasar con el código del hito 3 en Xcelium 25.03-s001.

El 7 de diciembre de 2026 se ejecutaron los dos lotes del hito 2 en EDA Playground con Xcelium 25.03-s001 y UVM CDNS-1.2. Los resúmenes confirmaron el marcador de cierre de cada lote y los 26 resultados positivos y 19 negativos esperados. El lote negativo capturó los 19 fatales previstos. Ambos terminaron con cero warnings, cero errores y cero fatales sin capturar.

## Ejecución y criterios comunes

El top es `uart_h2_top` y la clase de test es `uart_h2_test`. El selector `UART_H2_CASE` ejecuta `positive` con 26 casos o `negative` con 19 casos. El [Integration Manual](integration_manual.md) contiene el orden de compilación y los parámetros para Xcelium.

Todos los casos usan agents ACTIVE, conexiones HDL independientes, `CENTER_SAMPLE` y controles de checking y coverage explícitamente deshabilitados. Las líneas empiezan liberadas. El fixture de positivos comprueba todas las transiciones, incluyendo la toma inicial de la línea, y el instante en que termina la sequence. Registra el pin durante una ventana posterior de un bit más 1 ps para detectar actividad adicional. Las filas de formato usan los mismos tres datos LIST y alternan gap cero y 17 ps según STOP. Los tres baud rates recorren casos con redondeo fraccionario y el formato con solo dos ticks por bit. Un watchdog de 20 ms evita aceptar un caso bloqueado.

En el lote negativo, un caso de plan requiere exactamente un fatal del sequencer. Un caso de item directo requiere exactamente un fatal del driver. El capturador compara severidad, emisor, ID y mensaje, y deja sin capturar coincidencias repetidas o distintas. La línea debe permanecer en Z y sin transiciones durante la comprobación. El escenario base de plan usa 8N1 a 115 200 baud, FIXED con `0x58`, cantidad 1, inyección legal y gap sin asignar. Los escenarios de item directo entregan `0x58` e inyección legal salvo indicación.

## Lote positive

| ID | Escenario | Configuración | Objetivo y resultado esperado | Resultado y estado |
|---|---|---|---|---|
| H2-P01 | `format_7N1` | 7N1, 115 200 baud. LIST con `0`, `2^7−1` y `0x58`; gap 0 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P02 | `format_7N2` | 7N2, 115 200 baud. LIST con `0`, `2^7−1` y `0x58`; gap 17 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P03 | `format_7E1` | 7E1, 9 600 baud. LIST con `0`, `2^7−1` y `0x58`; gap 0 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P04 | `format_7E2` | 7E2, 9 600 baud. LIST con `0`, `2^7−1` y `0x58`; gap 17 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P05 | `format_7O1` | 7O1, 500 000 000 000 baud. LIST con `0`, `2^7−1` y `0x58`; gap 0 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P06 | `format_7O2` | 7O2, 500 000 000 000 baud. LIST con `0`, `2^7−1` y `0x58`; gap 17 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P07 | `format_8N1` | 8N1, 115 200 baud. LIST con `0`, `2^8−1` y `0x58`; gap 0 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P08 | `format_8N2` | 8N2, 115 200 baud. LIST con `0`, `2^8−1` y `0x58`; gap 17 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P09 | `format_8E1` | 8E1, 9 600 baud. LIST con `0`, `2^8−1` y `0x58`; gap 0 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P10 | `format_8E2` | 8E2, 9 600 baud. LIST con `0`, `2^8−1` y `0x58`; gap 17 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P11 | `format_8O1` | 8O1, 500 000 000 000 baud. LIST con `0`, `2^8−1` y `0x58`; gap 0 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P12 | `format_8O2` | 8O2, 500 000 000 000 baud. LIST con `0`, `2^8−1` y `0x58`; gap 17 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P13 | `format_9N1` | 9N1, 115 200 baud. LIST con `0`, `2^9−1` y `0x58`; gap 0 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P14 | `format_9N2` | 9N2, 115 200 baud. LIST con `0`, `2^9−1` y `0x58`; gap 17 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P15 | `format_9E1` | 9E1, 9 600 baud. LIST con `0`, `2^9−1` y `0x58`; gap 0 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P16 | `format_9E2` | 9E2, 9 600 baud. LIST con `0`, `2^9−1` y `0x58`; gap 17 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P17 | `format_9O1` | 9O1, 500 000 000 000 baud. LIST con `0`, `2^9−1` y `0x58`; gap 0 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P18 | `format_9O2` | 9O2, 500 000 000 000 baud. LIST con `0`, `2^9−1` y `0x58`; gap 17 ps. | Reconstruir en el pin las tres tramas legales, con START, bits LSB first, paridad aplicable y STOP completo. Comprobar orden, bordes y gap. | **PASS** |
| H2-P19 | `fixed` | 8N1 a 115 200 baud. FIXED con `0x58`, cantidad 2 y gap 0. | Verificar dos tramas iguales back-to-back. Confirmar que el checker detecta una traza vacía y un nivel incorrecto. | **PASS** |
| H2-P20 | `list_single` | 8N1 a 115 200 baud. LIST con `[0x58]` y gap sin asignar. | Verificar una trama. La cantidad se deriva de la lista. | **PASS** |
| H2-P21 | `random` | 9N2 a 115 200 baud. RANDOM con cantidad 8, gap 17 ps y semilla de proceso 12345. | Verificar el número, el formato y los bordes a partir del pin. Comprobar que hay más de un dato distinto y que repetir la semilla reproduce la secuencia completa. | **PASS** |
| H2-P22 | `parity_even` | 7E1 a 9 600 baud. LIST de tres datos; gap 0; `UART_PARITY_ERROR`. | Invertir el bit EVEN en cada trama. El resto de la traza debe concordar con el formato. | **PASS** |
| H2-P23 | `parity_odd` | 9O2 a 115 200 baud. LIST de tres datos; gap 17 ps; `UART_PARITY_ERROR`. | Invertir el bit ODD en cada trama y mantener ambos STOP altos. | **PASS** |
| H2-P24 | `framing_one` | 8N1 a 115 200 baud. LIST de tres datos; gap 0; `UART_FRAMING_ERROR`. | Mantener el único STOP bajo y luego alto durante la celda de recuperación, antes del siguiente START. | **PASS** |
| H2-P25 | `framing_two` | 9E2 a 115 200 baud. LIST de tres datos; gap 17 ps; `UART_FRAMING_ERROR`. | Mantener el primer STOP alto, el último bajo y un bit alto de recuperación antes de los 17 ps adicionales. | **PASS** |
| H2-P26 | `custom` | 9N1 a 115 200 baud. Sequence propia con un item `0x196` y `UART_LEGAL`. | Transmitir el noveno bit significativo y comprobar que el API de items directos funciona. | **PASS** |

Se esperan 26 marcadores `UART_H2_PASS` de casos distintos y `UART_H2_BATCH_PASS` con `batch=positive passed=26 expected=26`. El resumen debe tener cero UVM_ERROR y cero UVM_FATAL.

## Lote negative

| ID | Escenario | Configuración | Objetivo | Diagnóstico exacto esperado | Resultado y estado |
|---|---|---|---|---|---|
| H2-N01 | `missing_mode` | Modo de datos omitido. | Exige elegir FIXED, LIST o RANDOM. | `UART_TX_REQUIRED` · `data_mode` | **PASS** |
| H2-N02 | `missing_fixed` | FIXED sin `fixed_data`. | Exige el dato antes de enviarlo. | `UART_TX_REQUIRED` · `fixed_data` | **PASS** |
| H2-N03 | `missing_count` | FIXED sin cantidad. | Evita una cantidad implícita. | `UART_TX_REQUIRED` · `num_transactions` | **PASS** |
| H2-N04 | `zero_count` | FIXED con cantidad 0. | Rechaza un plan que no genera ninguna trama. | `UART_TX_INVALID` · `num_transactions` | **PASS** |
| H2-N05 | `missing_gap` | FIXED con cantidad 2 y gap omitido. | Distingue gap cero de campo omitido. | `UART_TX_REQUIRED` · `inter_frame_delay` | **PASS** |
| H2-N06 | `extra_gap` | FIXED con cantidad 1 y gap 0 explícito. | El gap solo aplica entre tramas. | `UART_TX_NOT_APPLICABLE` · `inter_frame_delay` | **PASS** |
| H2-N07 | `overflow` | FIXED con cantidad 2 y gap `2^64−1` ps. | Rechaza el desbordamiento antes de emitir. | `UART_TX_TIME_OVERFLOW` · `schedule` | **PASS** |
| H2-N08 | `empty_list` | LIST sin elementos. | Exige una lista no vacía. | `UART_TX_REQUIRED` · `data_list` | **PASS** |
| H2-N09 | `list_count` | LIST de un elemento con `num_transactions=1`. | La longitud de la lista es la única fuente de cantidad. | `UART_TX_NOT_APPLICABLE` · `num_transactions` | **PASS** |
| H2-N10 | `late_bad_list` | LIST `[0x58, 0x196]` en 8N1 con gap 0. | El segundo dato invalida todo el plan antes de emitir el primero. | `UART_TX_DATA_RANGE` · `data_list[1]` | **PASS** |
| H2-N11 | `missing_injection` | FIXED sin selección de inyección. | El modo legal también se elige explícitamente. | `UART_TX_REQUIRED` · `injection` | **PASS** |
| H2-N12 | `parity_none` | FIXED con `UART_PARITY_ERROR` en 8N1. | NONE carece de un bit de paridad que se pueda invertir. | `UART_TX_PARITY_UNAVAILABLE` · `injection` | **PASS** |
| H2-N13 | `direct_range_8` | Item `0x196` en 8N1. | El driver detecta el exceso antes de reducir a 8 bits. | `UART_TX_DATA_RANGE` · `data` | **PASS** |
| H2-N14 | `direct_range_9` | Item `0x200` en 9N1. | El driver detecta el exceso antes de reducir a 9 bits. | `UART_TX_DATA_RANGE` · `data` | **PASS** |
| H2-N15 | `direct_high` | Item con `0x8000000000000000` en 8N1. | Comprueba los bits altos del dato original de 64 bits. | `UART_TX_DATA_RANGE` · `data` | **PASS** |
| H2-N16 | `direct_x` | Item con dato `64'h5x`. | El driver rechaza un X antes de serializar. | `UART_TX_DATA_UNKNOWN` · `data` | **PASS** |
| H2-N17 | `direct_z` | Item con dato `64'h5z`. | El driver rechaza un Z antes de serializar. | `UART_TX_DATA_UNKNOWN` · `data` | **PASS** |
| H2-N18 | `direct_injection` | Item con valor de inyección enum 99. | Rechaza un selector de error no soportado. | `UART_TX_INVALID` · `injection` | **PASS** |
| H2-N19 | `direct_parity_none` | Item con `UART_PARITY_ERROR` en 8N1. | La validación también aplica a las sequences propias. | `UART_TX_PARITY_UNAVAILABLE` · `injection` | **PASS** |

Se esperan 19 marcadores `UART_H2_PASS` con `matches=1`, 19 fatales esperados capturados, cero errores y cero fatales sin capturar. El cierre es `UART_H2_BATCH_PASS` con `batch=negative passed=19 expected=19`.

Para registrar una ejecución, anotar fecha, versión de Xcelium, opciones y resultado. En un lote, el marcador de cierre y el recuento exacto de casos confirman su resultado, porque el test solo emite ese marcador después de verificar todos los escenarios del lote.

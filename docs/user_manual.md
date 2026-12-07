# User Manual — UART VIP V1

## Estado

Los hitos 1 y 2 están cerrados con 22 y 45 casos superados respectivamente en Xcelium 25.03-s001. El hito 3 implementa recepción, checking y coverage. Con esta versión pasaron sus 31 casos propios y los 67 casos de regresión de los hitos anteriores.

## Configurar una instancia

Importar `uart_pkg::*`. La biblioteca ahora distribuye sus definiciones en archivos `.svh` que incluye `uart_pkg.sv`. Para integrar el VIP, compilar primero `uart_if.sv` y después `uart_pkg.sv`, con `src/` en la ruta de inclusión. El [Integration Manual](integration_manual.md) explica cómo cargar los archivos en EDA Playground.

Crear un `uart_agent_cfg` por instancia y suministrarlo por la clave `cfg` a la ruta del agent. Elegir todos estos campos en ACTIVE y PASSIVE.

| Campo | Valores |
|---|---|
| `mode` | `UART_ACTIVE` o `UART_PASSIVE`. |
| `vif` | Handle de la instancia `uart_if` asociada a la línea. |
| `data_bits` | 7, 8 o 9. |
| `baud_rate` | Entero positivo representable para el formato a 1 ps de precisión. |
| `parity` | `UART_PARITY_NONE`, `UART_PARITY_EVEN` o `UART_PARITY_ODD`. |
| `stop_bits` | 1 o 2. |
| `sampling_strategy` | `CENTER_SAMPLE`. Es obligatorio asignarlo explícitamente. |
| `checking` | `UART_DISABLED` o `UART_ENABLED`. |
| `coverage` | `UART_DISABLED` o `UART_ENABLED`. |

El modo ACTIVE da acceso a un sequencer de `uart_tx_item` mediante `agent.get_sequencer()` tras un build correcto. En PASSIVE, esa llamada se rechaza. `agent.analysis_port` publica `uart_observation` en ambos modos.

Un objeto vacío contiene marcadores de ausencia. `UNSET` es el sentinel de `sampling_strategy`. El agent distingue un valor omitido, inválido o no soportado y emite un fatal con el campo correspondiente. El objeto entregado al agent se copia durante build y los cambios posteriores no modifican la configuración de esa instancia.

## Estrategia de muestreo y límites de datos

`CENTER_SAMPLE` toma una lectura en el centro de cada celda. Un flanco desde alto conocido proporciona la referencia temporal y el monitor confirma START a medio bit. El primer dato se lee a 1,5 períodos. El monitor comprueba el centro de cada STOP. Una perturbación entre centros puede escapar a la detección. Oversampling y majority voting quedan fuera de V1.

Cada observación incluye el dato de cuatro estados, su ancho, el instante de START y el de la última muestra de STOP. La paridad puede ser válida, incorrecta, indeterminada o no aplicable. `framing_error` y `unknown_sample` son independientes. Un START rechazado se descarta sin publicar una observación.

Con `checking = UART_ENABLED` el monitor puede emitir los siguientes avisos. Deshabilitarlo suprime estos avisos y conserva los estados publicados.

| Aviso | Condición |
|---|---|
| `UART_RX_START_REJECTED` | START candidato alto o desconocido en el centro. |
| `UART_RX_PARITY` | Paridad incorrecta o indeterminada cuando el formato la incluye. |
| `UART_RX_STOP` | Algún STOP muestreado distinto de alto conocido. |
| `UART_RX_UNKNOWN` | Alguna muestra desconocida de dato, paridad o STOP después de confirmar START. |

`coverage = UART_ENABLED` recoge métricas por instancia de formato, resultado, paridad y categorías de dato válido. El coverage se puede habilitar con checking deshabilitado. Los porcentajes corresponden a los bins ejercitados y los formatos se reparten entre las instancias de la prueba.

`uart_tx_item.data` es un integral de **64 bits, sin signo y de cuatro estados**. El dominio numérico es `0` a `2^64 − 1`. El contrato de transmisión exige rechazar X/Z y valores mayores que `2^cfg.data_bits − 1` antes de reducir el dato. Por ejemplo, `0x196` cabe en 9 bits y excede 8 bits. La API solo recibe los bits y estados que llegan a ese campo. Si el llamador ya truncó el dato o perdió un estado X/Z, esa información se ha perdido antes de la llamada. La validación de items y su emisión corresponden al hito 2.

## Estímulo del driver

Configurar `uart_tx_sequence` y lanzarla con `start(agent.get_sequencer())` sobre el agent ACTIVE.

| `data_mode` | Campos de datos aplicables |
|---|---|
| `UART_FIXED` | `fixed_data` y `num_transactions` positivo. |
| `UART_LIST` | `data_list` no vacía. Su longitud determina la cantidad. |
| `UART_RANDOM` | `num_transactions` positivo. El generador produce valores dentro del ancho UART. |

`num_transactions` admite valores positivos de 32 bits. Para dos o más tramas se elige `inter_frame_delay` en ticks de 1 ps, incluido cero. Para una sola trama se deja sin asignar. Dejar los demás campos no aplicables sin asignar y la lista vacía en modos que no la usan. Configurar el plan antes de llamar a `start()` y mantenerlo fijo durante la ejecución.

Seleccionar `injection` como `UART_LEGAL`, `UART_PARITY_ERROR` o `UART_FRAMING_ERROR`. El error de paridad requiere EVEN u ODD. El error de framing fuerza a bajo el último STOP y mantiene un bit alto de recuperación antes del gap. Ese bit pertenece a la regla de **error injection de V1**. La línea queda liberada hasta el primer item válido.

Una sequence propia puede enviar `uart_tx_item` con `data` e `injection` explícitos. El driver valida estos items y la sequence propia controla el gap. Consultar el [registro de validación del hito 2](hito_2_validation.md) para los escenarios.

El [Integration Manual](integration_manual.md) contiene el ejemplo completo y las instrucciones de ejecución individual y en lote. Los resultados por caso están en el [registro de validación del hito 1](hito_1_validation.md).

## Loopback e integración con un DUT

Para comprobar un enlace sin DUT, conectar el ACTIVE y el PASSIVE a una misma línea y configurar el mismo formato en ambos. Para un DUT con puertos RX y TX, conectar el ACTIVE a RX y el PASSIVE a TX, cada uno con su propia interface y configuración. Ajustar el formato de cada dirección al DUT. Usar los puertos de análisis para comparar entradas y respuestas.

`examples/` contiene un DUT 8N1 de eco y su test autocontenido. Usa cuatro bytes conocidos y comprueba que cada eco sale después de su trama de entrada. El ejemplo y los 23 casos de loopback pasaron en Xcelium 25.03-s001, junto con los 98 casos de regresión. Consultar [hito_4_validation.md](hito_4_validation.md).

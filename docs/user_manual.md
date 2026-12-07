# User Manual — UART VIP V1

## Estado

El hito 1 entrega la interface, configuración, tipos públicos y jerarquía ACTIVE/PASSIVE. El caso `valid` pasó en Xcelium 25.03-s001. Los otros 21 escenarios están **NOT RUN**. La transmisión, el muestreo de la línea y la recogida de coverage están **PLANNED**.

## Configurar una instancia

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

El modo ACTIVE da acceso a un sequencer de `uart_tx_item` mediante `agent.get_sequencer()` tras un build correcto. En PASSIVE, esa llamada se rechaza. `agent.analysis_port` es un analysis port de `uart_observation`. La elección de checking y coverage ya es obligatoria. Su efecto operativo se implementará con el monitor.

Un objeto vacío contiene marcadores de ausencia. `UNSET` es el sentinel de `sampling_strategy`. El agent distingue un valor omitido, inválido o no soportado y emite un fatal con el campo correspondiente. El objeto entregado al agent se copia durante build y los cambios posteriores no modifican la configuración de esa instancia.

## Estrategia de muestreo y límites de datos

`CENTER_SAMPLE` tomará una lectura en el centro de cada celda. El flanco de START proporciona la referencia temporal y el monitor confirma START a medio bit. El primer dato se lee a 1,5 períodos. El monitor comprueba el centro de cada STOP. Una perturbación entre centros puede escapar a la detección. Oversampling y majority voting quedan fuera de V1.

`uart_tx_item.data` es un integral de **64 bits, sin signo y de cuatro estados**. El dominio numérico es `0` a `2^64 − 1`. El contrato de transmisión exige rechazar X/Z y valores mayores que `2^cfg.data_bits − 1` antes de reducir el dato. Por ejemplo, `0x196` cabe en 9 bits y excede 8 bits. La API solo recibe los bits y estados que llegan a ese campo. Si el llamador ya truncó el dato o perdió un estado X/Z, esa información se ha perdido antes de la llamada. La validación de items y su emisión corresponden al hito 2.

## Estímulo previsto en V1

FIXED y RANDOM requieren una cantidad positiva y explícita. LIST usa la longitud de una lista no vacía. Para planes con dos o más tramas se elige un gap, que puede ser cero. El futuro estímulo distinguirá tráfico legal, error de paridad y error de framing. En este último, el driver forzará a bajo el último STOP y mantendrá un bit alto de recuperación antes de aplicar el gap. Ese bit pertenece a la regla de **error injection de V1**.

El [Integration Manual](integration_manual.md) contiene el ejemplo completo y los casos ejecutables del hito 1.

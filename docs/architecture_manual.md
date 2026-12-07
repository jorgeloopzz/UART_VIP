# Architecture Manual — UART VIP V1

## Hito 1

**IMPLEMENTED**. El caso `valid` compiló, elaboró y pasó en Xcelium 25.03-s001. Los otros 21 escenarios están **NOT RUN**.

```text
uart_agent (uvm_agent)
├── uart_agent_cfg               copia validada de la configuración
├── uart_monitor (uvm_monitor)   ACTIVE y PASSIVE
│   └── analysis_port <uart_observation> → puerto del agent → subscribers
├── uart_driver <uart_tx_item>   solo ACTIVE
└── uart_sequencer <uart_tx_item> solo ACTIVE → puerto de items del driver
```

`uart_tx_item` y `uart_observation` extienden `uvm_sequence_item`. Las clases comparten el mismo tipo TLM para todos los anchos UART. El driver y el sequencer usan `uart_tx_item`. El monitor y los subscribers usan `uart_observation`. El dato de estímulo conserva 64 bits sin signo y cuatro estados. La observación reserva 9 bits de cuatro estados, el ancho efectivo, timestamps y estados de protocolo.

## Configuración y línea HDL

El entorno instala un `uart_agent_cfg` bajo la clave `cfg` en la ruta concreta del agent. El agent toma una copia en `build_phase`, valida todos los campos antes de crear hijos y conecta los puertos en `connect_phase`. La copia mantiene el binding a la misma interface HDL y aísla los valores frente a modificaciones del objeto original. El modo validado gobierna la topología y el resultado de `get_is_active()`.

Los enums tienen sentinels sin valor operativo. Para los campos numéricos, el patrón íntegramente X identifica ausencia y otros valores desconocidos se rechazan. Una virtual interface nula identifica falta de conexión. El modo propio del VIP se valida aunque el entorno haya establecido el `is_active` heredado de UVM.

`uart_if` conecta una línea de cuatro estados. El *modport* del monitor es de solo lectura y el del driver accede a las señales de conducción. La salida de la interface parte liberada, en alta impedancia. El montaje HDL asigna un conductor físico por línea. En hito 1 el driver y el monitor disponen de sus conexiones, sin actividad de protocolo.

## Representación temporal y estrategia de muestreo

La validación de configuración usa 1 ps por tick y calcula, mediante aritmética entera, cada borde y cada centro respecto al origen de una trama del formato elegido. Redondea al tick más próximo con empate hacia el instante posterior. Acepta el baud solo si cada centro queda estrictamente entre los dos bordes de su celda. La prueba de representabilidad depende del formato y de la precisión. La generación y el muestreo efectivos de esos instantes corresponden a los hitos 2 y 3.

`cfg.sampling_strategy` solo acepta la selección explícita de `CENTER_SAMPLE`. `UNSET` identifica una selección ausente y se rechaza antes de crear hijos. En el hito 3, un método interno del monitor obtendrá el valor de cada celda según la estrategia validada. El decodificador consumirá ese valor para reconstruir la trama y clasificar su estado. Una nueva estrategia podrá ampliar el enum y la lógica interna de adquisición conservando el campo de configuración, la jerarquía del agent y el puerto TLM.

El checker independiente del driver verificará la duración completa de STOP. El monitor comprobará el centro de cada STOP. La recogida de coverage usará las observaciones del monitor en el hito 3.

## Verificación de la estructura

El fixture proporciona dos líneas distinguibles. El test comprueba las jerarquías ACTIVE y PASSIVE, las conexiones HDL y TLM, y el efecto de modificar el objeto de configuración original tras el build. Una observación artificial prueba el reenvío del analysis port. Los casos de rechazo capturan solo el fatal esperado en la instancia objetivo y comprueban que el agent no creó hijos. El log de Xcelium será la evidencia de aceptación. Consultar el [Integration Manual](integration_manual.md).

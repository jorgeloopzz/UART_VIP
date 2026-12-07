# Architecture Manual — UART VIP V1

## Hito 1

**IMPLEMENTED · VALIDATED**. El caso `valid` y los 21 casos negativos están superados en Xcelium 25.03-s001.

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

`uart_if` conecta una línea de cuatro estados. El *modport* del monitor es de solo lectura y el del driver accede a las señales de conducción. La salida de la interface parte liberada, en alta impedancia. El montaje HDL asigna un conductor físico por línea. Tras validar el primer item, el driver pasa a idle alto durante un bit y después conduce la primera trama. Mantiene idle alto entre emisiones.

## Representación temporal y estrategia de muestreo

La validación de configuración usa 1 ps por tick y calcula, mediante aritmética entera, cada borde y cada centro respecto al origen de una trama del formato elegido. Redondea al tick más próximo con empate hacia el instante posterior. Acepta el baud solo si cada centro queda estrictamente entre los dos bordes de su celda. El driver obtiene cada duración restando dos bordes redondeados respecto al origen común. De este modo, el redondeo de un bit no se acumula en el siguiente.

`cfg.sampling_strategy` solo acepta la selección explícita de `CENTER_SAMPLE`. `UNSET` identifica una selección ausente y se rechaza antes de crear hijos. El método interno `sample_cell` toma una lectura de cuatro estados en el centro absoluto de cada celda. El decodificador consume la muestra para reconstruir la trama y clasificar su estado.

El checker independiente del driver verifica la duración completa de STOP. El monitor comprueba el centro de cada STOP.

## Hito 2

**IMPLEMENTED · VALIDATED**. Los 26 casos positivos y los 19 negativos pasaron en Xcelium 25.03-s001. La regresión del hito 1 volvió a superar sus 22 casos con el driver implementado.

`uart_tx_sequence` valida el plan completo con el formato que entrega el sequencer del agent. El sequencer lee el snapshot del agent durante build. La sequence prepara y envía un item a la vez. Mantiene su turno durante el burst para que el gap medido desde el retorno de `finish_item` se conserve. Una sequence propia puede enviar `uart_tx_item` usando el mismo sequencer y controla su propia separación.

El driver vuelve a validar cada item antes de conducir. Comprueba X/Z y el valor original de 64 bits, y solo después extrae los bits significativos. La paridad se obtiene durante la serialización LSB first. Para `PARITY_ERROR` invierte el bit calculado. Para `FRAMING_ERROR` fuerza a bajo el último STOP y añade una celda alta antes de completar el item. La comprobación de ventanas temporales evita que el plan o la emisión desborden el tipo `time`.

El fixture de hito 2 observa todas las transiciones del pin y las compara con una traza independiente de nivel y tiempo. Así detecta bordes adicionales, celdas que cambian de nivel antes de tiempo y un STOP demasiado corto, aun cuando el valor en el centro sea correcto. Los casos negativos capturan un diagnóstico exacto, comprueban que la línea siga liberada y verifican que no se registró ninguna transición. La [matriz del hito 2](hito_2_validation.md) describe los dos lotes.

## Hito 3

**IMPLEMENTED · VALIDATED**. Los 31 casos del monitor y los 67 casos de regresión de los hitos 1 y 2 pasaron en Xcelium 25.03-s001.

El agent entrega el formato y los controles validados al monitor. El monitor reconoce una transición conocida de alto a bajo, confirma START a medio bit y recoge datos LSB first, paridad cuando aplica y todos los STOP. Marca el flanco original en `start_time` y la última muestra de STOP en `last_sample_time`. Publica una nueva `uart_observation` por START confirmado, incluidos los resultados con error. Mantiene X/Z en los datos recibidos y rellena con cero los bits fuera del ancho configurado.

Después de un START confirmado, solo admite el siguiente candidato desde el final nominal de la trama. Sigue los cambios de línea desde el último centro, de modo que puede aceptar el flanco justo al final de STOP y rearmarse desde un alto conocido tras un STOP inválido. Un START rechazado no genera observación. Las muestras indeterminadas de paridad o de datos producen paridad indeterminada si existe celda de paridad. Un STOP bajo, X o Z indica framing error.

`uart_coverage` es un subscriber del puerto del monitor. Se construye bajo el monitor solo si `cfg.coverage` se habilita. Registra ancho, paridad, STOP, estado de paridad, resultado y extremos del dato válido por instancia. Incluye los crosses de formato y paridad con su estado y excluye combinaciones imposibles de paridad. La topología de alto nivel del agent conserva sus componentes ACTIVE y PASSIVE.

El fixture de hito 3 alimenta al monitor desde un generador HDL independiente. Compara los objetos recibidos y comprueba los avisos exactos y los bins ejercitados. Consultar el [registro del hito 3](hito_3_validation.md).

## Hito 4

**IMPLEMENTED · VALIDATED**. El loopback, el ejemplo de eco y los 98 casos de regresión pasaron en Xcelium 25.03-s001.

El loopback conecta un ACTIVE y un PASSIVE a la misma línea mediante interfaces separadas. Sus puertos de análisis alimentan dos subscribers de prueba. Cada monitor reconstruye sus propias observaciones. El test compara ambos streams y verifica la identidad separada de los objetos. Para LIST y FIXED también compara cada elemento contra el plan original. El lote monta varios enlaces a la vez con configuraciones distintas y exige tráfico realmente solapado.

Un auditor de prueba usa un override de factory para observar los collectors sin modificar la biblioteca. Comprueba el formato de cada collector, el vínculo uno a uno entre sus muestras y el puerto público correspondiente, y la ausencia de hits en el enlace silencioso. El override pertenece únicamente al lote de loopback.

El ejemplo usa dos líneas distintas. `ACTIVE → DUT.rx` transporta el estímulo y `DUT.tx → PASSIVE` transporta las respuestas. El DUT y los subscribers del ejemplo están en `examples/`. El DUT usa su propio reloj y reset, y las clases de verificación del ejemplo usan únicamente la API pública del VIP.

Los fixtures independientes de los hitos 2 y 3 se conservan. Consulte el [registro del hito 4](hito_4_validation.md) para el estado de ejecución.

## Organización de los fuentes

`src/uart_pkg.sv` es el punto de compilación del único package público. Incluye los diez archivos `.svh` dentro del mismo scope de `uart_pkg`. Los tipos, la configuración, las transactions y los helpers se declaran antes de sus consumidores. El subscriber de coverage se declara antes del monitor. El agent queda al final y crea los componentes según el modo configurado. `src/uart_if.sv` se compila antes del package.

La [matriz del refactoring](refactoring_validation.md) registra el orden exacto y la referencia de la V1 validada. Se mantiene la misma jerarquía UVM.

## Verificación de la estructura

El fixture proporciona dos líneas distinguibles. El test comprueba las jerarquías ACTIVE y PASSIVE, las conexiones HDL y TLM, y el efecto de modificar el objeto de configuración original tras el build. Una observación artificial prueba el reenvío del analysis port. El modo agrupado instancia un entorno por escenario con su propia ruta de configuración y captura únicamente la primera coincidencia exacta de emisor, severidad, ID y mensaje. Los rechazos de configuración comprueban cero hijos y el caso de acceso al sequencer verifica la topología PASSIVE antes de hacer la llamada. El [registro de validación del hito 1](hito_1_validation.md) contiene el detalle y el estado de cada caso.

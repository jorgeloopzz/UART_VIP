# UART VIP — Especificación V1

**Fecha:** 06/12/2026  
**Estado:** contrato V1 aprobado y validado funcionalmente. Hitos 1 a 4 cerrados. Refactoring de fuentes autorizado como fase independiente.

**Tecnología:** SystemVerilog, UVM 1.2. Validación de referencia con Xcelium en EDA Playground.

## 1. Objetivo y límites

Construir una biblioteca de verificación UART capaz de generar y observar tráfico sobre una línea serie, sin depender de un DUT concreto. Reutilizar el mismo código en distintos testbenches y en varias instancias simultáneas con configuraciones independientes.

No se está construyendo un transmisor/receptor RTL ni un testbench específico como producto principal. El DUT y su adaptación particular podrán utilizarse en ejemplos de integración; el predictor y scoreboard funcional de ese DUT quedan fuera del núcleo genérico.

El proyecto parte de un nuevo diseño conceptual; no se atribuyen a la V1 resultados de implementaciones anteriores.

## 2. Alcance V1 aprobado

La tabla define el alcance completo. El estado de la implementación autorizada se indica en el apartado 8.

| ID | Requisito |
|---|---|
| A01 | Una única clase UART agent seleccionable como ACTIVE o PASSIVE desde V1. |
| A02 | Monitor en ambos modos; driver y sequencer únicamente en ACTIVE. Sequences reutilizables para generar tráfico. |
| A03 | Múltiples instancias independientes, cada una con su configuración y conexión HDL; sin dependencia del DUT. |
| C01 | Selección explícita de todos los parámetros aplicables del VIP y del estímulo, sin valores operativos por defecto. |
| C02 | Validación de configuración ausente, inválida, contradictoria o no soportada. |
| C03 | Validación de datos antes de asignaciones/conversiones que puedan truncarlos. |
| P01 | Número de data bits configurable mediante `cfg.data_bits`. Admite 7, 8 y 9 bits. |
| P02 | Baud rate configurable, con precisión temporal y límites documentados. |
| P03 | Paridad NONE, EVEN y ODD. |
| P04 | Stop bits: 1 y 2. |
| P05 | Selección explícita de `cfg.sampling_strategy`. V1 soporta `CENTER_SAMPLE`, con una lectura en el centro de cada celda. |
| S01 | Datos fijos, listas de datos y datos aleatorios; estímulos acordes con el ancho configurado. |
| S02 | Número de transactions configurable. |
| S03 | Inter-frame delay configurable. |
| S04 | Error injection básico, con selección explícita de escenario legal o error soportado. |
| V01 | Protocol checking básico para los formatos soportados. |
| V02 | Functional coverage básica del protocolo. |
| V03 | Validación independiente del driver y monitor, además de integración ACTIVE/PASSIVE. |
| V04 | Tests orientados a escenarios, configurables y ejecutables en EDA Playground con UVM 1.2. |
| D01 | Architecture Manual, User Manual e Integration Manual actualizados durante el desarrollo. |
| D02 | Integration Manual autocontenido, apto para otra persona o IA que desconozca el código y el DUT original. |

V1 usa idle alto, START bajo durante una celda, datos LSB first y STOP alto. Quedan fuera de V1 salvo nueva aprobación las distribuciones ponderadas avanzadas, oversampling, majority voting, jitter o desviaciones temporales intencionadas, break, flow control, MARK/SPACE, 1,5 STOP, polaridad invertida y MSB first.

## 3. Arquitectura conceptual

```text
Biblioteca UART VIP
├── Package / tipos públicos
├── Interface HDL
├── Configuration Object
├── Transaction(s)
├── Sequences reutilizables
├── UART Agent
│   ├── Monitor              (ACTIVE y PASSIVE)
│   ├── Driver               (solo ACTIVE)
│   └── Sequencer            (solo ACTIVE)
├── Protocol checking básico
└── Functional coverage básica
```

El diseño completo prevé que el driver genere señales UART a partir de items y que el monitor reconstruya transactions de la línea HDL de forma independiente. El monitor publica observaciones mediante el analysis port del agent. El monitor clasifica el estado de la trama. Los controles de diagnósticos y coverage son independientes y el subscriber de coverage consume las observaciones cuando se habilita.

Ejemplo de uso con un DUT TX/RX:

```text
Sequence → agent ACTIVE / driver → DUT.rx
                    └ monitor observa la línea RX

DUT.tx → agent PASSIVE / monitor → consumers (TLM)
```

Una sola instancia trabaja inicialmente sobre una línea serie; un DUT TX/RX puede utilizar dos instancias. La configuración de un agent no afecta accidentalmente a otra. Una configuración de protocolo no modifica el RTL del DUT.

## 4. Configuración de usuario

Separar conceptualmente:

| Protocolo / agent | Estímulo aplicable al modo activo |
|---|---|
| Modo ACTIVE/PASSIVE, número de data bits, baud rate, parity, stop bits y estrategia de sampling | Modo de datos FIXED/LIST/RANDOM (nombres ilustrativos), valor o lista cuando corresponda, número de tramas, separación entre tramas, opciones de error injection. |

Cada agent requiere modo, virtual interface, formato, baud, estrategia de muestreo y elecciones separadas de checking y coverage. Todos los campos aplicables son explícitos. `UNSET` identifica una estrategia omitida y su uso se rechaza. Los valores no soportados también se rechazan durante `build_phase`, antes de crear hijos.

La API recibe el dato original en un integral de 64 bits, sin signo y de cuatro estados. Debe rechazar X/Z y valores fuera de rango antes de reducir el dato. Por ejemplo, 0x196 se rechaza para 8 bits y se acepta para 9 bits. El límite de la garantía es la entrada pública de 64 bits.

## 5. Organización y responsabilidades

- `src/`: código del producto; no depender de fixtures, tests ni DUTs particulares.
- `fixtures/`: generadores de referencia, checkers y montajes reutilizables.
- `tests/`: tests SystemVerilog/UVM por escenarios; fijan configuración, estímulos/expectativas y criterios de aceptación. No crear un archivo por cada valor de datos.
- `examples/`: integración de la biblioteca con ejemplos de DUT transmisor y receptor compatibles; pueden desarrollarse tras validar el núcleo.
- `docs/`: esta especificación y los tres manuales.

Fixtures conceptuales:

1. Monitor: generador de referencia HDL → VIP PASSIVE → checker de transactions.
2. Driver: sequence → VIP ACTIVE → checker independiente de la señal HDL. Su monitor existe, pero no es la referencia de corrección.
3. Integración: VIP ACTIVE → línea serie → VIP PASSIVE → scoreboard. Comprobar compatibilidad y coordinación de instancias.

El test elige, por ejemplo, 8N1, 115200 baud y una lista de tramas. La sequence/SV de referencia genera los estímulos según el montaje. El fixture no debe fijar el dato o cantidad de tramas. La referencia de verificación no debe reutilizar las rutinas de serialización/deserialización bajo prueba de forma que comparta sus errores.

## 6. Criterios de aceptación V1 (propuesta de pruebas a concretar)

La aceptación requiere revisión del código y evidencia reproducible para los requisitos aprobados. Los siguientes escenarios son mínimos propuestos, no resultados:

| Escenario | Evidencia esperada |
|---|---|
| Driver independiente, dato 0x58, 8N1 | Bits, orden, idle/START/STOP y temporización de la señal conformes al contrato. |
| Monitor independiente, trama conocida 0x58 u 0x96, 8N1 | Ítem observado correcto sin información del estímulo original. |
| Ancho distinto (ej. 9N1, 0x196) | No se pierde el bit superior; test del driver y del monitor por separado. |
| Paridad NONE/EVEN/ODD y STOP 1/2 | Casos válidos y de error según formato; combinaciones admitidas verificadas. |
| Distintos baud rates | Temporización y decodificación correctas respecto de una referencia independiente. |
| FIXED, LIST y RANDOM | Valores y cantidad conformes a la configuración; reproducibilidad del random. |
| Tramas consecutivas y con separación adicional | Sin pérdida, duplicados ni reordenamientos; duración e intervalos correctos. |
| Configuración omitida/inválida | Diagnóstico explícito, sin fallback silencioso y antes de generar tráfico. |
| Datos fuera de rango | Rechazo antes de truncamiento, incluso al superar el máximo de almacenamiento de la representación interna dentro del dominio de entrada documentado. |
| Error injection básico | El checker independiente confirma el error físico solicitado y la observación informa su estado según contrato. |
| START falso y STOP incorrecto | Tratamiento explícito según contrato, sin publicar falsamente una trama válida. |
| Instancias independientes | Dos líneas con configuraciones diferentes simultáneamente y sin interferencia; topología activa/pasiva correcta. |
| Loopback ACTIVE/PASSIVE | Dato, número y estado de tramas acordes con expectativas. |
| Control negativo del checker/scoreboard | Una discrepancia o trama faltante se detecta; no se acepta un PASS vacío. |
| Functional coverage básica | Métricas definidas y recogidas para escenarios de protocolo; no equivale por sí sola a validación. |
| Integración documentada | Ejemplo reproducible usando únicamente código público y manuales; valorar prueba de integración a ciegas. |

Los tests deben disponer de una estrategia de terminación/timeout y contabilizar transacciones esperadas y observadas. Las pruebas negativas deben distinguir errores esperados de fallos inesperados. Registrar nombre del test, configuración, semilla si procede, recuentos, resultado y evidencia. Si no se ejecuta una prueba, marcar NOT RUN.

## 7. Contrato técnico aprobado

- **Formato y tipos.** Los 18 formatos son el producto de 7/8/9 bits, NONE/EVEN/ODD y 1/2 STOP. Las clases tienen tipos comunes y ancho efectivo elegido en runtime. Estímulo y observación usan transactions distintas. La observación preserva X/Z en los bits muestreados, rellena con cero los que queden por encima del ancho UART e informa los estados de protocolo de forma independiente.
- **Configuración y API.** Cada agent recibe un objeto tipado por ruta de instancia y valida una copia durante `build_phase`. La conexión HDL conserva su identidad. La configuración de protocolo y del agent permanece fija durante la ejecución. El consumidor usa el analysis port del agent y obtiene el sequencer mediante acceso tipado en ACTIVE. La interface da al monitor una vista de solo lectura y el montaje HDL asigna un conductor físico por línea.
- **Timing.** Baud entero positivo. La base temporal adoptada es 1 ps y los instantes se calculan respecto al origen de la trama. El redondeo es al tick más próximo, con empate hacia el instante posterior. La configuración se rechaza si los bordes y centros necesarios no son representables. El monitor comprueba el centro de cada STOP y el checker independiente del driver comprueba la duración completa de la celda.
- **Muestreo.** `CENTER_SAMPLE` se selecciona explícitamente mediante `cfg.sampling_strategy`. `UNSET` solo indica ausencia. Un método interno del monitor encapsula la obtención de la muestra por celda. Para START, primero se detecta el flanco de bajada desde un alto conocido y se confirma a medio bit. El primer dato se lee a 1,5 bits. Un START falso se descarta. Tras un STOP inválido, el monitor espera un alto conocido y un nuevo flanco de bajada.
- **Estímulo.** FIXED y RANDOM requieren `num_transactions` positivo. LIST requiere una lista no vacía, usa su longitud y tiene `num_transactions` como campo no aplicable. La lista se valida antes de emitir. Una sola sequence emite por línea. Con dos o más tramas se elige el gap en ticks, incluido cero, desde el fin de emisión anterior hasta el nuevo START. El test o el simulador gestiona y registra la semilla.
- **Errores.** Se elige LEGAL, PARITY_ERROR o FRAMING_ERROR. Una solicitud de PARITY_ERROR con NONE es inválida. FRAMING_ERROR fuerza a bajo el último STOP, precedido de un STOP alto si el formato tiene dos, y añade un bit alto de recuperación antes del gap. El bit de recuperación es parte de ese escenario del VIP. La emisión legal permite gap cero.
- **Límites de observación.** El driver inicia con un bit de idle alto. El test sincroniza el arranque y el reset del DUT. La clasificación refleja las muestras de línea. Si una emisión incompleta produce muestras indistinguibles de una trama válida, la intención del transmisor queda fuera de lo observable. Los tests detectan observaciones faltantes mediante recuentos y timeout.
- **Checking y coverage.** La observación conserva su estado aunque se deshabilite la emisión de diagnósticos. El checking cubre START rechazado, paridad, STOP y X/Z en los centros. El coverage inicial recoge formato, resultado y extremos del dato válido, con crosses del formato y de la paridad con su estado.

## 8. Hitos y estado

| Hito | Alcance | Estado |
|---|---|---|
| 1 | Interface, tipos, validación de configuración, topología y conexiones HDL/TLM. Rechazo de estrategia omitida o no soportada. | **IMPLEMENTED · VALIDATED**. 22 de 22 casos superados en Xcelium 25.03-s001. |
| 2 | Driver, sequences, timing del estímulo, error injection y fixture independiente del driver. | **IMPLEMENTED · VALIDATED**. 45 de 45 casos superados. La regresión del hito 1 pasó con 22 de 22 casos en Xcelium 25.03-s001. |
| 3 | Monitor y método interno de muestreo, checking, coverage y fixture independiente del monitor. | **IMPLEMENTED · VALIDATED**. 31 de 31 casos propios y 67 de 67 casos de regresión superados en Xcelium 25.03-s001. |
| 4 | Regresión de formatos, loopback, aislamiento, ejemplo TX/RX y documentación de integración completa. | **CERRADO · IMPLEMENTED · VALIDATED**. 24 de 24 casos propios y 98 de 98 casos de regresión superados en Xcelium 25.03-s001. |

El hito 2 implementa la validación del dato original, los planes de estímulo y la emisión serie. El hito 3 implementa la recepción y los controles operativos de checking y coverage.

Consultar el [Architecture Manual](architecture_manual.md) para jerarquía, flujos y decisiones internas, el [User Manual](user_manual.md) para uso y limitaciones, y el [Integration Manual](integration_manual.md) para la ejecución reproducible. El inicio de cada hito posterior requiere autorización expresa.

El [registro de validación del hito 1](hito_1_validation.md) recoge los casos, los diagnósticos esperados y el estado de cada caso.

El [registro de validación del hito 2](hito_2_validation.md) recoge los lotes de driver y los estados de ejecución.

El [registro de validación del hito 3](hito_3_validation.md) recoge los lotes de monitor, los diagnósticos esperados y los estados de ejecución.

El [registro del hito 4](hito_4_validation.md) reúne los casos de integración y el estado de cada lote de regresión.

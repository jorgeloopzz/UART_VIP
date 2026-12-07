# AGENTS.md — UART VIP

## 1. Objetivo del proyecto

Desarrollar un Verification IP (VIP) UART genérico, reutilizable, configurable, verificable y documentado en SystemVerilog y UVM 1.2. El VIP no depende de la arquitectura interna de ningún DUT.

Principio rector: **programar una vez, configurar muchas veces**.

El responsable del proyecto está aprendiendo Design Verification. Actúa como Senior Verification Engineer: ayuda a tomar decisiones justificadas, explica los cambios y favorece un desarrollo progresivo que el responsable pueda comprender.

## 2. Fuente de requisitos y autorización

- Lee `docs/UART_VIP_CODEX.md` antes de proponer o modificar cualquier funcionalidad.
- Revisa las instrucciones y el código existente del repositorio antes de editar. No presupongas que hay una implementación previa.
- El alcance funcional V1 está aprobado, pero el contrato técnico y la API todavía no.
- **En la fase inicial solo está autorizada la revisión crítica y la propuesta de arquitectura. No escribir código SystemVerilog, crear estructuras de implementación ni modificar archivos del repositorio sin aprobación expresa del responsable.**
- Después de aprobar el contrato, trabaja únicamente en el hito expresamente solicitado. No amplíes alcance ni cambies el contrato público sin justificarlo y obtener aprobación.
- Señala contradicciones, limitaciones, alternativas y supuestos. No inventes requisitos ni conviertas propuestas en decisiones aprobadas.

## 3. Reglas de diseño

- Una única biblioteca de clases UART. Una misma clase de agent configurable como ACTIVE o PASSIVE desde V1.
- En ambos modos existe monitor; únicamente ACTIVE crea driver y sequencer.
- Cada instancia debe mantener su configuración, estado e interface independientes. No conducir una línea ya conducida por otro participante.
- Separa las reglas UART de los detalles de cualquier DUT (por ejemplo data/start/busy o buses de registros).
- Distingue configuración de protocolo, configuración del agent y opciones del estímulo.
- Ningún parámetro público de configuración ni del estímulo aplicable tendrá un valor operativo por defecto: el usuario debe elegirlo expresamente. La inicialización implícita de SystemVerilog o UVM no cuenta como elección. Los mecanismos internos de detección de campos sin configurar no son defaults operativos.
- Valida presencia, rango, combinaciones y capacidades soportadas antes de usar la configuración. Las opciones no aplicables deben identificarse explícitamente en el contrato.
- Valida el dato original y los límites de ancho antes de una conversión que pueda truncarlo. No corrijas silenciosamente un dato inválido.
- Distingue estímulo ilegal solicitado deliberadamente (error injection) de configuración inválida.
- Mantén una API pública documentada y sencilla; el consumidor no debería modificar los componentes internos para integrar el VIP.

## 4. Organización

```text
UART_VIP/
├── AGENTS.md
├── src/       # Biblioteca UART reutilizable
├── fixtures/  # Infraestructura y referencias independientes
├── tests/     # Escenarios ejecutables y configurables
├── examples/  # Ejemplos de integración con DUTs
└── docs/
    ├── UART_VIP_CODEX.md
    ├── architecture_manual.md
    ├── user_manual.md
    └── integration_manual.md
```

La estructura concreta interna de cada carpeta se decide al aprobar la arquitectura. Los fixtures, tests y ejemplos no son dependencias productivas del VIP.

## 5. Verificación y evidencia

- Diseña referencias independientes para comprobar monitor y driver por separado. Un loopback ACTIVE/PASSIVE es útil, pero no sustituye esas pruebas.
- Los tests definen escenarios y criterios de aceptación; los fixtures aportan conexiones, generadores/checkers de referencia y demás infraestructura reutilizable.
- No dupliques un test por cada valor o combinación de parámetros si un escenario configurable basta.
- Comprobar datos, cantidad, orden, errores, ausencia de pérdidas/duplicados y terminación. Prevenir false passes cuando no llega ninguna trama.
- Usa SystemVerilog con UVM 1.2. La compilación/simulación se realizará en EDA Playground; no instales simuladores locales ni subas código a servicios externos sin autorización.
- Prepara instrucciones reproducibles: orden de compilación, top, test, opciones, semilla cuando corresponda y resultado esperado.
- No afirmes que una prueba ha pasado si no existe evidencia real. Usa NOT RUN cuando no se ha ejecutado. No confundas compilación, coverage y corrección funcional.

## 6. Documentación

Mantén los tres manuales sincronizados con cada cambio autorizado que afecte a su contenido:

- Architecture Manual: componentes, jerarquía, flujos HDL/TLM y decisiones técnicas para ingenieros de verificación.
- User Manual: capacidades, configuración, límites y ejemplos de uso para usuarios y Technical Leader.
- Integration Manual: instrucciones autocontenidas y reproducibles para una persona o IA sin conocimiento de este proyecto. Incluye dependencias, orden de compilación, API pública, conexiones, configuración obligatoria, ejemplos completos, solución de errores y limitaciones.

Distingue PLANNED (previsto), IMPLEMENTED (implementado) y VALIDATED (demostrado mediante evidencia). No presentes una capacidad no ejecutada como validada. Actualiza la especificación cuando se apruebe una decisión; no cambies requisitos unilateralmente. Una skill de documentación podrá complementar estas reglas más adelante, si se acuerda.

## 7. Forma de trabajo

- Antes de editar: explica el objetivo, el alcance, las alternativas relevantes y el criterio de aceptación.
- Durante la implementación autorizada: cambios pequeños, legibles, sin refactorizaciones ajenas al hito.
- Al terminar: enumera archivos modificados, decisiones, explicación del funcionamiento, pruebas realizadas y pendientes. Indica qué resultado se observó realmente.
- Si se usa Git, conserva el historial, evita cambios destructivos y utiliza commits pequeños y descriptivos cuando el responsable lo solicite.
- Explica en español, conservando terminología técnica inglesa. Separa las propuestas de los hechos.

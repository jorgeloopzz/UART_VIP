# Validación del refactoring de fuentes

## Objetivo y referencia

Separar las definiciones de `src/uart_pkg.sv` por responsabilidad, manteniendo el único package público `uart_pkg`, la interface independiente `uart_if`, el orden de declaración, la API y el comportamiento de la V1. Los requisitos y los 122 casos de aceptación de la V1 se conservan.

El commit local **`560b594`** registra la V1 anterior a la separación. Conserva el cierre formal del hito 4 y los 122/122 casos superados en EDA Playground con Xcelium 25.03-s001 y UVM 1.2.

## Jerarquía anterior y posterior

```text
Antes                               Después
src/                                src/
├── uart_if.sv                      ├── uart_if.sv
└── uart_pkg.sv                     ├── uart_pkg.sv
                                    ├── uart_types.svh
                                    ├── uart_agent_cfg.svh
                                    ├── uart_transaction.svh
                                    ├── uart_tx_helpers.svh
                                    ├── uart_sequencer.svh
                                    ├── uart_sequences.svh
                                    ├── uart_coverage.svh
                                    ├── uart_monitor.svh
                                    ├── uart_driver.svh
                                    └── uart_agent.svh
```

`fixtures/`, `tests/` y `examples/` conservan sus fuentes originales. `docs/` incorpora este registro y actualiza los tres manuales.

## Componentes y orden de dependencias

Compilar `uart_if.sv` y luego `uart_pkg.sv`. El package importa `uvm_pkg`, incluye las macros de UVM y después procesa los siguientes headers en este orden.

| Orden | Archivo | Definiciones y dependencia relevante |
|---|---|---|
| 1 | `uart_types.svh` | Enums, tipos de datos, constantes y redondeo de ticks. |
| 2 | `uart_agent_cfg.svh` | Configuración validada y copia por instancia. Usa tipos, timing e interface. |
| 3 | `uart_transaction.svh` | `uart_tx_item` y `uart_observation`. Usa los tipos del package. |
| 4 | `uart_tx_helpers.svh` | Formato de transmisión, duración y validadores de estímulo. Usa los tipos y el redondeo. |
| 5 | `uart_sequencer.svh` | Sequencer tipado, snapshot de configuración y formato de transmisión. |
| 6 | `uart_sequences.svh` | Sequence FIXED/LIST/RANDOM. Usa transactions, sequencer y helpers. |
| 7 | `uart_coverage.svh` | Subscriber y covergroup. Consume `uart_observation`. |
| 8 | `uart_monitor.svh` | Muestreo, decodificación y checking. Usa formato, timing y coverage. |
| 9 | `uart_driver.svh` | Emisión e inyección. Usa el item y los helpers de transmisión. |
| 10 | `uart_agent.svh` | Configuración, creación y conexión de los componentes anteriores. |

## Regresión antes y después

| Lanzamiento | Casos | V1 original | Después de separar |
|---|---:|---|---|
| H4 loopback | 23 | **PASS** | **PASS** |
| H4 ejemplo TX/RX | 1 | **PASS** | **PASS** |
| H1 topología | 1 | **PASS** | **PASS** |
| H1 rechazos | 21 | **PASS** | **PASS** |
| H2 positivos | 26 | **PASS** | **PASS** |
| H2 negativos | 19 | **PASS** | **PASS** |
| H3 formatos | 18 | **PASS** | **PASS** |
| H3 casos límite | 13 | **PASS** | **PASS** |
| **Total** | **122** | **122/122 PASS** | **122/122 PASS** |

La comparación local expandió las diez inclusiones UART y obtuvo el mismo texto que el `uart_pkg.sv` de `560b594`, tras normalizar los finales de línea. La referencia de macros UVM se mantuvo en el mismo sitio. La comparación de Git confirmó que `uart_if.sv`, los fixtures, los tests y los ejemplos siguen iguales.

El 7 de diciembre de 2026, el responsable repitió los ocho lanzamientos del [Integration Manual](integration_manual.md) en EDA Playground con Xcelium 25.03-s001 y UVM CDNS-1.2. Los resúmenes aportados confirman los marcadores de lote, los recuentos de casos y cero errores, fatales y warnings sin capturar. Se capturaron los nueve avisos esperados del loopback H4, los 21 y 19 fatales esperados de los rechazos H1 y H2, respectivamente, y los 14 avisos esperados de los casos límite H3. Los lanzamientos con coverage generaron sus archivos de cobertura.

La nota `COVCGN` se refiere a los nombres de instancia de los covergroups. La automatización de Firefox quedó bloqueada por la política de URL en Windows, por lo que la evidencia procede de la ejecución del responsable. Con estos resultados, el responsable aprobó y cerró formalmente el refactoring.

**Tarea JKmate:** #6982 -- Corregir estatus de otorgamiento de 4 contratos sin servicio (ISR, caso 7) según IT
**Ticket JKmate:** #72215 -- Reportes Fiscales

# Proposal

## Why

Después de `apt-tarea-6937-isr-otorgamiento-al-corte` (archivado el 2026-11-25), el estatus de
otorgamiento de `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` difiere del Excel de Intelisis
en **44 renglones** (`docs/explorations/isr-intelsis-v2-otorgamiento-44-diferencias.csv` / `.xlsx`).

IT de TEPIC revisó la lista y respondió (2026-11-26):

- **CEN6084, CEN6364 y CEN7134** (caso 7, "otorgado sin servicio"): deben quedar **como Intelisis**,
  es decir "No Otorgado".
- **El resto** (40 renglones) está bien en JakeMate.

En JakeMate esos contratos figuran como "Otorgado" porque `CONTRATOS.COD_ESTADO_OTORGAMIENTO = 3`, sin
ningún servicio cargado. El SP informa bien el dato: lo que está mal es el dato del contrato.

## What Changes

- Corrección de datos en **tepic-prod**: `CONTRATOS.COD_ESTADO_OTORGAMIENTO` de 3 (Otorgado) a 2 (No
  Otorgado) en 3 contratos: 4 filas de `CONTRATOS` y 4 renglones del reporte, porque CEN6084 tiene
  dos productos.

  | Contrato | `COD_CONTRATO` | Producto |
  |---|---|---|
  | CEN6084 | 130855 | SERV-0007 |
  | CEN6084 | 130856 | ATAU-4400 |
  | CEN6364 | 132905 | SERV-0007 |
  | CEN7134 | 140713 | ATAU-4200 |

- Respaldo del estado previo en `rollback/` antes del `UPDATE`.
- Comparación de nuevo contra el Excel: quedan **40 diferencias**, todas aceptadas por IT.
  La tarea #6982 dice "4 contratos (5 renglones)" y "39 diferencias": es un error de conteo. Los
  valores correctos son 3 contratos, 4 renglones y 40 diferencias.
- Registro de la respuesta de IT en los documentos de exploración: el caso 7 queda cerrado y las
  demás diferencias quedan aceptadas como están en JakeMate.

Sin cambios en `PROC_CONSULTA_ISR_TEPIC` ni en otro objeto de BD.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

Ninguna. Es una corrección de datos puntual: el comportamiento del reporte ISR
(`openspec/specs/proc_consulta_isr_tepic/consulta-isr/spec.md`) no cambia. El change declara
`skip_specs: true`.

## Impact

- **Código/formulario afectado:** ninguno. El panel 913 "ISR" (`PROC_CONSULTA_ISR_TEPIC`) muestra
  el estatus nuevo de esos contratos sin cambios de código.
- **Tools MCP para cambio estructural:** no aplica.
- **Cambios de BD:** sin cambios de esquema. `UPDATE` de 4 filas de `CONTRATOS` en tepic-prod, con
  `firebird-clientes` (`base: "tepic-prod"`):
  - script: `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-6982-isr-otorgados-sin-servicio-it.sql`;
  - rollback: `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/apt-tarea-6982-isr-otorgados-sin-servicio-it-rollback.sql`.

  Es un cambio de datos de producción **fuera de la excepción** de trabajo directo en tepic-prod, que
  cubre SPs y tablas del ISR, no `CONTRATOS`. Se aplica solo con el ok explícito del desarrollador
  sobre el script y no se sube al repositorio de migraciones, porque son datos y no DDL.
- **Otros consumidores del dato:** `COD_ESTADO_OTORGAMIENTO` es el estatus actual del contrato y lo
  ven otros formularios y consultas de contratos. Para estos contratos, pasar a "No Otorgado" coincide con la
  realidad que informa IT (no tienen servicio). Si más adelante se carga un servicio, el circuito
  normal lo vuelve a otorgar.
- **Triggers:** en `CONTRATOS` (tepic-prod) solo `TR_CONTRATOS_2` menciona el estado de otorgamiento,
  y es `BEFORE INSERT` (tipo 1): no se dispara con un `UPDATE`. Los `CHECK_*` de tipo 4 y 6 son
  acciones de FK (after update/delete) sobre la PK, que no cambia. Se revisa de nuevo en la task 1.2.
- **Dependencias nuevas en `dependencias.json`:** ninguna.
- **Plazo:** la validación usa `TMP_ISR_V2_JK` y `TMP_ISR_V2_EXCEL`, que se borran con
  `99-tmp-drop.sql` (≈ 2026-11-28). Validar antes.

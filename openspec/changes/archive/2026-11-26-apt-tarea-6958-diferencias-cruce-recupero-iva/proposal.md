**Tarea JKmate:** #6958 -- Analizar diferencias del cruce de recupero de IVA vs mayor (septiembre 2026)

# Proposal

## Why

El listado "Control Recupero de IVA vs Mayor" (#5963) de septiembre 2026 muestra 636,12 de diferencia en
CLIENTES CONTADO y 1.934,57 en IVA TRASLADADO. La exploración
(`docs/explorations/tarea-6958-diferencias-cruce-recupero-iva.md`) explicó cada grupo. Dos se resuelven en
código: un bug de `PROC_LIST_RECUPERO_IVA` que duplica los traslados que saldan más de un grupo (636 y su IVA,
87,72), y tres NC de contado que el cruce muestra como diferencias aunque se anulan con su factura de
servicio (675,52 contra -675,53).

## What Changes

- `PROC_LIST_RECUPERO_IVA`: en las secciones CREDITOS y CTA CTE CONTADO, una fila que viene de un traslado
  prorratea la parte del traslado que corresponde a su grupo (lo imputado al grupo sobre lo imputado a todo
  el traslado), en lugar del total del traslado. Con un solo grupo por traslado el resultado no cambia.
- `PROC_LIST_CRUCE_RECUPERO_IVA`: nueva clasificación `NC_COMPENSADA` en IVA TRASLADADO para la nota de
  crédito que está solo en el mayor y la factura del mismo cliente cuya diferencia la anula. Ambas filas se
  siguen listando con su diferencia.
- Fuera de alcance (registrado en la exploración): asientos de NC G-0001 (modelo 76) y de hijas con cuota no
  cobrada (modelo 77), que van a otro change sin tocar asientos generados; cobros sin factura hija (tarea
  aparte); línea de tasa 0 de `PRV_DET_FACTURA_RECUPERO_IVA`; diferencias de período y redondeos.

## Capabilities

### New Capabilities
- `proc_list_recupero_iva/prorrateo-traslados-recupero-iva`: cómo `PROC_LIST_RECUPERO_IVA` reparte un
  traslado de anticipo entre los grupos (crédito / factura hija) que salda.

### Modified Capabilities
- `exportador_excel/control-recupero-iva-mayor`: el requisito "Clasificación de cada diferencia" suma la
  clasificación `NC_COMPENSADA`.

## Impact

- **Código / formulario**: sin cambios de formulario. El panel 914 (Recupero de IVA, webservice 170204
  `PROC_LIST_RECUPERO_IVA`) y el panel 929 (Control Recupero de IVA vs Mayor, webservice 1702012
  `PROC_LIST_CRUCE_RECUPERO_IVA`) del formulario `abm/exportador_excel` (111741648) muestran el resultado
  nuevo sin tocar el formulario.
- **Tools MCP**: ninguna estructural. Se aplica con `firebird-clientes` (`base: "tepic-prod"`), por la
  excepción tepic-prod vigente hasta ~2026-12-01.
- **Base de datos** (sin cambios de esquema, solo lógica de SP con la misma firma):
  - `db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/05-proc-list-recupero-iva-prorrateo-traslado.sql`
    (`CREATE OR ALTER PROCEDURE PROC_LIST_RECUPERO_IVA`, destructivo, con rollback).
  - `db-scripts/exportador_excel/pendientes/05-proc-list-cruce-recupero-iva-nc-compensada.sql`
    (`CREATE OR ALTER PROCEDURE PROC_LIST_CRUCE_RECUPERO_IVA`, destructivo, con rollback).
- **Consumidores** (`JKMT_DONDE_SE_USA` no devuelve nada porque los paneles llaman al webservice desde
  `PARAMETROS_PANELES`; se relevaron con `METODOS_WEBSERVICES.SSQL` y `RDB$DEPENDENCIES`):
  - webservice 170204 / panel 914 (riesgo MEDIO): `PROC_LIST_RECUPERO_IVA` cambia la lógica interna con la
    misma firma; cambian los importes de las filas de traslados que saldan más de un grupo.
  - `PROC_LIST_CRUCE_RECUPERO_IVA` (riesgo MEDIO): lee `PROC_LIST_RECUPERO_IVA`; deja de listar esas
    diferencias.
  - webservice 1702012 / panel 929 (riesgo BAJO): aparece un valor nuevo en `CLASIFICACION`, misma columna.
- **Dependencias nuevas** en `dependencias.json`: ninguna.

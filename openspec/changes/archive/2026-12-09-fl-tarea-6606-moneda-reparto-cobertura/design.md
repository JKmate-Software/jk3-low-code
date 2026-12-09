# Design

## Context

Ver `proposal.md` (Why). Estado actual en DESARROLLO (2026-12-09):

- `LIST_COBERTURA_ART_A_FACTURAR` no tiene encabezado y no lee `COBERTURA.COD_MONEDA`. En la rama
  `1W` calcula `SUM(CF.MONTO - CF.DESCUENTO)` y `(CF.MONTO - CF.DESCUENTO)` por fila.
- `SEPENT_MONTO_CUBRE` (`MONTO_CUBRE - DESCUENTO` de `SERVICIO_SEPELIO_ENTIDADES`) ya está en pesos.
  `PROC_RECOTIZAR_ART_COBERTURA` lo recotiza a la fecha del comprobante antes de listar.
- `CF.MONTO` y `CF.DESCUENTO` salen en vivo del catálogo (`COBERTURAS_ARTICULOS_FACTURAR`), con la
  moneda que hoy tiene `COBERTURA.COD_MONEDA`.

## Goals / Non-Goals

**Goals:**
- Que la rama `1W` calcule el peso en moneda local, con cambios mínimos sobre el cuerpo actual.

**Non-Goals:**
- Tocar `PROC_LLAMADA_A_SERVICIO_SEP` o completar `COD_MONEDA`/`COTIZACION` en
  `SERVICIO_SEPELIO_ENTIDADES` (ver `proposal.md`, Fuera de alcance).
- Recalcular facturas ya emitidas.
- Reformatear o refactorizar `LIST_COBERTURA_ART_A_FACTURAR` más allá de lo necesario. Lo único que
  se agrega es el encabezado obligatorio, porque no tenía. Además, el comentario de la rama `2E` pasa
  a ASCII ("deberia") y el tab de `CASO='3'` pasa a espacios. Ninguno de esos dos cambia el
  comportamiento.

## Decisions

### 1. Cotización del peso: la vigente hoy, a partir de la moneda de la cobertura
Si `COBERTURA.COD_MONEDA` no es `NULL` y es distinta de `MONEDA_COR`, se usa
`DATOS_MONEDA(COD_MONEDA, CURRENT_DATE)`, o 1 si no hay cotización cargada. Es el mismo criterio que
`PROC_INS_COB_LLAMADA_COMPL`. Si la cobertura no tiene moneda o tiene la local, la cotización es 1.

- **Por qué alcanza:** el total a repartir (`SEPENT_MONTO_CUBRE`) ya viene en pesos y recotizado. La
  cotización solo pasa `CF.MONTO` a pesos para que la resta con `CF.DESCUENTO` tenga sentido y la
  proporción entre artículos sea correcta.
- **Por qué no `SERVICIO_SEPELIO_ENTIDADES.COTIZACION`**, que sugería la tarea:
  - está en `NULL` en los servicios convertidos desde llamadas;
  - queda vieja después de que `PROC_RECOTIZAR_ART_COBERTURA` recotiza;
  - es la cotización del alta, mientras que `CF.MONTO` se lee del catálogo actual.
- **Por qué no la fecha de la factura:** `LIST_COBERTURA_ART_A_FACTURAR` no la recibe, y agregarla
  sería un cambio de firma de riesgo ALTO para sus dos consumidores. La diferencia con la cotización
  de hoy solo mueve levemente el peso relativo del descuento, y el total no cambia.
- **Comparación con `MONEDA_COR`:** igual que en `PROC_INS_COB_LLAMADA_COMPL`. Si la macro no
  existe, la condición no es verdadera y se trata como moneda local (cotización 1, sin cambios).

### 2. `CF.DESCUENTO` sin `COALESCE`
Hoy `CF.MONTO - CF.DESCUENTO` da `NULL` si `DESCUENTO` es `NULL`. En el `SUM` esa fila no cuenta, y
en la rama `W` su `TOTAL_ARTICULO` sale `NULL` y no se devuelve. Ese comportamiento se mantiene
tal cual para cumplir el control negativo (sin moneda, mismos valores que hoy). Corregirlo sería
otro cambio de comportamiento, fuera del alcance de la tarea.

## Risks / Trade-offs

- [Trade-off] El peso usa la cotización de hoy y no la de la factura (decisión 1). → Impacto acotado
  a la proporción del descuento. El total no cambia.
- [Riesgo] Si `LIST_COBERTURA_ART_A_FACTURAR` cambia antes de aplicar, el script pisaría ese cambio.
  → Mitigación: la task de rollback extrae la versión vigente y la compara contra la base del script.

## Migration Plan

1. Extraer el rollback (`extract_ddl` de `jk3-PLENITEST`) a `rollback/`.
2. Aplicar el `CREATE OR ALTER` desde `pendientes/` con el ok del desarrollador (`jkmate-apply`).
3. Revertir: recrear el SP con el archivo de `rollback/`. No hay datos que deshacer.

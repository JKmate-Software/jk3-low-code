## Context

Ver proposal.md (Why) y `docs/explorations/75594-cta-cte-proveedores-imputacion-exploracion.md`
(diagrama de las dos cadenas y comparación por hash con Plenitud).

Cadena estándar (DESARROLLO, Plenitud):

```
form 1002011680 ──▶ reporte cuentaCorrienteProveedorPorImputacion (11112141)
                      └ ws PROC_GET_CTA_CTE_PROV_IMPU_FMT        (formatea importes)
                          └ PROC_CTACTEPROVEEDOR_IMPUTACION      (SEMI_CTA_CTE_PROVEEDOR, saldo, TOTAL_*)
                              └ CTA_CTE_PROVEEDOR_IMPUTACION     (factura → sus pagos, retención)
                                  ├ DET_IMPUTACION_FECHA_POST    (pagos del período de facturas anteriores)
                                  ├ DET_CTA_CTE_PROV_IMPUTACION  (pagos de cada factura)
                                  ├ SALDO_INICIAL_PROVEEDOR
                                  ├ PROC_GET_PROV_RETEN_X_COMP   (retención de la factura)
                                  └ PROC_GET_RETENCIONES_MOVI    (retención de la OP)
```

Flores tiene la versión vieja de `PROC_CTACTEPROVEEDOR_IMPUTACION`, `CTA_CTE_PROVEEDOR_IMPUTACION` y
`DET_CTA_CTE_PROV_IMPUTACION`, no tiene `PROC_GET_CTA_CTE_PROV_IMPU_FMT`, `PROC_GET_RETENCIONES_MOVI`,
`SEMI_CTA_CTE_PROVEEDOR` ni `GEN_SEMI_CTA_CTE_PROV`, y su reporte 11112141 lee directo
`PROC_CTACTEPROVEEDOR_IMPUTACION`. Motor: Firebird 3.

## Goals / Non-Goals

**Goals:**
- Corregir fecha y retención en la versión estándar (DESARROLLO) y llevarla tal cual a Flores.
- Que `PROC_GET_CTA_CTE_PROV_IMPU_FMT` de DESARROLLO vuelva a ser el del VCS de scripts.

**Non-Goals:**
- Publicar en Plenitud ni en otros clientes (otro pase).
- Corregir el saldo inicial (`PRIMERO` lo suma solo en la primera fila del listado y `TOTAL_SALDO` no lo
  incluye): cambia los saldos de todos los clientes y va en otro ticket.
- Tocar `SALDO_INICIAL_PROVEEDOR` en cualquier base.
- Agregar el contrato `RESULTADO`/`MENSAJE_ERROR` o encabezados nuevos a SPs de listado existentes que
  el reporte lee por nombre de columna: cambiaría su firma sin necesidad.

## Decisions

### D1. Fecha: cambiar el enlace del reporte, no el SP
`Text23` pasa de `{PROC_GET_CTA_CTE_PROV_IMPU_FMT.FECHA}` a
`{PROC_GET_CTA_CTE_PROV_IMPU_FMT.FECHA_COMP_IMPUTADO}`. `FECHA_COMP_IMPUTADO` ya es la fecha propia de
cada fila (factura, ND, pago, no imputado), y `FECHA` se queda como está porque es la clave del
`ORDER BY` que pone cada pago debajo de su factura.
- Alternativa descartada: cambiar `FECHA` en el SP para los pagos. Rompe la agrupación.
- Alternativa descartada: expresión condicional por `PRIORIDAD`. Da el mismo resultado con más lógica en
  el reporte.

### D2. Retención: enlazar `RETENCIONES` y alinear `_FMT` con el VCS
El último script del VCS (= Plenitud) deja la retención con formato en `RETENCIONES` (VARCHAR 22) y no
asigna `RETENCION`. DESARROLLO tiene una variante que mete ese texto (`1.234,56`) en `RETENCION`
(NUMERIC 13,3): con separadores argentinos puede fallar la conversión. Se adopta la del VCS sin cambios
y `Text31` pasa a `{PROC_GET_CTA_CTE_PROV_IMPU_FMT.RETENCIONES}`. Ambas columnas ya están en el
diccionario del reporte.

### D3. Retención de los pagos en `CTA_CTE_PROVEEDOR_IMPUTACION`
`DET_CTA_CTE_PROV_IMPUTACION` devuelve el pago de una factura de contado con el propio movimiento de la
factura (`COD_MOVIMIENTO_FONDO`, sin `COD_MOVIMIENTO_FONDO_CUOTA`) y los pagos de cuotas con
`COD_MOVIMIENTO_FONDO_CUOTA`. El código actual tiene la condición invertida: con
`COD_MOVIMIENTO_FONDO IS NULL` (cuenta corriente) consulta `PROC_GET_RETENCIONES_MOVI(NULL)` → 0.
Corrección en los dos bloques (PRIORIDAD 2 y 4):

```
IF (:COD_MOVIMIENTO_FONDO IS NOT NULL) THEN  -> PROC_GET_RETENCIONES_MOVI(:COD_MOVIMIENTO_FONDO)
ELSE                                         -> PROC_GET_RETENCIONES_MOVI(:COD_MOVIMIENTO_FONDO_CUOTA)
```

En el bloque de `DET_IMPUTACION_FECHA_POST` (que hoy no asigna `RETENCION` y arrastra la de la fila
anterior) se calcula con `COD_MOVIMIENTO_FONDO_CUOTA`. En el bloque "No Imputados" se pone
`RETENCION = 0` al inicio de cada fila, porque las ramas de comprobantes tampoco la asignan. Se mantiene `COD_MOVIMIENTO_FONDO=NULL` después
del primer pago del bloque PRIORIDAD 2, como hoy.

### D4. Limpieza de `SEMI_CTA_CTE_PROVEEDOR`
Después del `FOR ... SUSPEND` de `PROC_CTACTEPROVEEDOR_IMPUTACION`:
`DELETE FROM SEMI_CTA_CTE_PROVEEDOR WHERE COD_FILTRO = :COD_FILTRO;`. En un SP selectable esa sentencia
corre cuando el llamador pide la fila siguiente a la última; `PROC_GET_CTA_CTE_PROV_IMPU_FMT` recorre
todo el cursor, así que siempre se ejecuta. No se usa el patrón `PROC_DEL_SEMI` de la convención
porque la tabla no es staging de un lote editable: es una tabla de trabajo de un solo listado.
- Alternativa descartada: borrar al inicio los lotes viejos. Puede borrar el de otro usuario que está
  emitiendo.

### D5. Pase a Flores: mismos scripts, orden por dependencias
Los scripts de `otras-bases/` contienen el mismo texto que los de `pendientes/` de DESARROLLO para los
tres SP corregidos, más los objetos que faltan en Flores, tomados con `extract_ddl` de DESARROLLO
(= Plenitud). Orden:

1. `SEMI_CTA_CTE_PROVEEDOR` + `GEN_SEMI_CTA_CTE_PROV` (nuevos).
2. `PROC_GET_RETENCIONES_MOVI` (nuevo).
3. Stubs, con la firma nueva y cuerpo vacío, de `PROC_CTACTEPROVEEDOR_IMPUTACION` (libera
   `CTA_CTE_PROVEEDOR_IMPUTACION`) y después de `CTA_CTE_PROVEEDOR_IMPUTACION` (libera
   `DET_CTA_CTE_PROV_IMPUTACION`). Firebird 3 puede rechazar el cambio de parámetros (salidas nuevas o
   tipos distintos a los de Flores) de un SP usado por otro; los stubs lo evitan sin depender de eso.
4. `DET_CTA_CTE_PROV_IMPUTACION` (suma `COD_MOVIMIENTO_FONDO_CUOTA`).
5. `CTA_CTE_PROVEEDOR_IMPUTACION` corregido.
6. `PROC_CTACTEPROVEEDOR_IMPUTACION` corregido (cambia sus salidas; en Flores no tiene dependientes de
   base, solo el webservice viejo que usa `SELECT *`).
7. `PROC_GET_CTA_CTE_PROV_IMPU_FMT` (VCS).

Después, el desarrollador da de alta el webservice `PROC_GET_CTA_CTE_PROV_IMPU_FMT` (nombre = SP), lo
linkea al reporte y publica el reporte 11112141 corregido. Entre los pasos 3 y 5 el listado devuelve
vacío: aplicar en un momento sin uso.

## Risks / Trade-offs

- [Una OP que paga varias facturas muestra su retención completa debajo de cada una] → Es lo que ya hace
  con el importe del pago. El reporte no suma la columna Retención; se avisa al cliente si pregunta.
- [El reporte 11112141 de Flores (70094 b) puede tener algo propio que se pierde al reemplazarlo] →
  Task previa: compararlo en el diseñador contra el de DESARROLLO antes de publicarlo.
- [`PROC_CTA_CTE_PROVEEDOR_FECHA` de DESARROLLO escribe en `SEMI_CTA_CTE_PROVEEDOR` con
  `GEN_TABLA_FILTRO` (1.566.131) y el listado con `GEN_SEMI_CTA_CTE_PROV` (41): un `COD_FILTRO` podría
  coincidir algún día y el `DELETE` borraría filas ajenas] → Riesgo ya presente en los `UPDATE` de
  totales y muy lejano por la diferencia de magnitud. En Flores esa versión no usa la tabla.
- [Cambian números visibles en DESARROLLO y en todos los clientes que reciban el reporte: aparece la
  retención de los pagos] → Es la corrección pedida; se informa en el mensaje de cierre.
- [Los pasos 3 a 5 en Flores producción dejan el listado vacío un momento] → Aplicar fuera de horario,
  todos seguidos.

## Migration Plan

1. DESARROLLO: rollback de los tres SP, scripts de `pendientes/` (con ok, `jkmate-apply`), cambio del
   reporte, verificación con datos reales.
2. flores-test: rollback de la versión de Flores, scripts `otras-bases/` 01→07 a mano, alta del
   webservice, publicación del reporte; validación con el caso del ticket.
3. Flores producción: mismos pasos, con ok del cliente sobre flores-test.

Rollback en Flores: aplicar los `otras-bases/rollback/*` (DET, CTA_CTE y PROC_CTACTE viejos) y volver a
publicar el reporte anterior; la tabla, el generador y los SP nuevos pueden quedar (nadie más los usa).

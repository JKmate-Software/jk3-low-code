# Exploración ticket #75594 — Cta. cte. proveedores por imputación (Flores)

Fecha: 2026-12-11 · Base del cliente: `flores-test` (copia actualizada a hoy) · Validación previa:
`75594-cta-cte-proveedores-imputacion-fecha-pago-validacion.md`.

## Cadenas comparadas

```
FLORES (hoy)                                   DESARROLLO
form 1002011680 (igual en ambas, JS 2707 c.)   form 1002011680
  └ sin PRJ_FUTURO → cuentaCorrienteProveedorPorImputacion (11112141)
reporte 70094 b                                 reporte 63265 b
  └ ws PROC_CTACTEPROVEEDOR_IMPUTACION            └ ws PROC_GET_CTA_CTE_PROV_IMPU_FMT  (no existe en Flores)
      └ SP 2073 c. (saldo corrido, sin totales)       └ PROC_CTACTEPROVEEDOR_IMPUTACION 5015 c.
          │                                               (COD_FILTRO + TOTAL_* vía tabla SEMI_CTA_CTE_PROVEEDOR)
          └ CTA_CTE_PROVEEDOR_IMPUTACION 11856 c.          └ CTA_CTE_PROVEEDOR_IMPUTACION 13340 c.
              ├ DET_CTA_CTE_PROV_IMPUTACION (9 salidas)        ├ DET_CTA_CTE_PROV_IMPUTACION (+COD_MOVIMIENTO_FONDO_CUOTA)
              ├ DET_IMPUTACION_FECHA_POST (=)                  ├ DET_IMPUTACION_FECHA_POST (=)
              ├ SALDO_INICIAL_PROVEEDOR 6695 c. (propio)       ├ SALDO_INICIAL_PROVEEDOR 6307 c.
              └ PROC_GET_PROV_RETEN_X_COMP (=)                 ├ PROC_GET_PROV_RETEN_X_COMP (=)
                                                               └ PROC_GET_RETENCIONES_MOVI (no existe en Flores)
```

`ctaCteProvPorImputacion` (1118550) solo se usa con `PRJ_FUTURO`; Flores tiene `PRJ_ARGENTINA` y
`PRJ_FLORES`. En Flores, `RDB$DEPENDENCIES` no muestra otros consumidores de la cadena.
`JKMT_DONDE_SE_USA` (DESARROLLO): `PROC_CTACTEPROVEEDOR_IMPUTACION` → ws → reporte 1118550;
`DET_CTA_CTE_PROV_IMPUTACION` sin consumidores JK3; reporte 11112141 → formulario 1002011680.

## Lo que ya resuelve la versión de DESARROLLO y lo que no

| Tema | Flores hoy | DESARROLLO |
|---|---|---|
| Fecha del pago en filas OP (el reclamo) | Muestra la fecha de la factura | **También**: el reporte muestra `_FMT.FECHA`. Hay que corregirlo en los dos |
| Total Saldo por proveedor | Inconsistente (38.000 con debe = haber = 98.000) | `TOTAL_SALDO` = Σdebe − Σhaber por proveedor y tipo, calculado en el SP |
| Orden FAC → OP | El reporte reordena (OP antes que su FAC) | Respeta el orden del SP |
| Retención en filas de pago | No | Sí (`PROC_GET_RETENCIONES_MOVI`), pero con la condición invertida (abajo) |
| Formato de importes por país | No | Sí (`FORMATO_IMPORTES_CON_SEP`) |

Bugs que se llevarían tal cual si se copia DESARROLLO:
1. **Retención de pagos con la condición invertida**: `IF (:COD_MOVIMIENTO_FONDO IS NULL)` consulta
   `PROC_GET_RETENCIONES_MOVI(:COD_MOVIMIENTO_FONDO)` (NULL). En facturas a cuenta corriente, la
   retención del pago sale siempre 0.
2. **Saldo inicial**: `PRIMERO` suma el saldo inicial solo en la primera fila de todo el listado, y
   `TOTAL_SALDO` no lo incluye.
3. **`SEMI_CTA_CTE_PROVEEDOR` nunca se limpia**: cada ejecución deja sus filas (384 en DESARROLLO).
   En producción crece sin tope.

## Análisis de la idea: llevar a Flores Producción la versión de DESARROLLO actualizada y corregida

**Es correcta, y conviene más que parchear solo el reporte de Flores**, con cuatro condiciones.

Por qué conviene:
- Flores queda en la misma versión que el resto de los clientes sin `PRJ_FUTURO`: el próximo arreglo
  se hace una vez y no en dos versiones.
- Además de la fecha, arregla el Total Saldo y el orden, que también se ven en la captura.

Condiciones:
1. **"Corregida" todavía no existe**: DESARROLLO tiene el mismo error de fecha. Primero se corrige en
   DESARROLLO (expresión en la columna Fecha: `FECHA_COMP_IMPUTADO` en las filas de pago,
   `PRIORIDAD` 2 y 4, sin tocar el `ORDER BY`) y se decide qué hacer con los tres bugs.
2. **No es copiar un reporte: es un paquete de migración** de 8 objetos, en este orden:

   | # | Objeto | En Flores | Nota |
   |---|---|---|---|
   | 1 | Tabla `SEMI_CTA_CTE_PROVEEDOR` + generador `GEN_SEMI_CTA_CTE_PROV` | No existen | DDL con `extract_ddl` de DESARROLLO |
   | 2 | `PROC_GET_RETENCIONES_MOVI` | No existe | Usa `PROVEEDORES_RETENCIONES`/`TALONARIOS` (existen; verificar columnas) |
   | 3 | `DET_CTA_CTE_PROV_IMPUTACION` | Cambia (suma 1 salida) | Único consumidor: `CTA_CTE_PROVEEDOR_IMPUTACION`. Firebird puede rechazar el cambio de salidas con dependientes: preverlo en el script (vaciar antes el cuerpo del SP que lo usa) |
   | 4 | `CTA_CTE_PROVEEDOR_IMPUTACION` | Cambia | Misma firma |
   | 5 | `PROC_CTACTEPROVEEDOR_IMPUTACION` | Cambia (suma `COD_FILTRO` y `TOTAL_*`) | El ws usa `SELECT *` y el reporte enlaza por nombre: no se rompe |
   | 6 | `PROC_GET_CTA_CTE_PROV_IMPU_FMT` | No existe | Sus dependencias ya existen en Flores |
   | 7 | Webservice `PROC_GET_CTA_CTE_PROV_IMPU_FMT` | No existe | Alta y link al reporte |
   | 8 | Reporte 11112141 | Reemplazo | Su diferencia de tamaño con DESARROLLO no se pudo leer (filtro de seguridad): mirarla en el diseñador antes de pisarlo, por si tiene algo propio de Flores |

3. **No llevar `SALDO_INICIAL_PROVEEDOR`**: Flores tiene una versión propia y más larga. Si alguien la
   "sincroniza" con DESARROLLO, cambia el saldo inicial de Flores sin que nadie lo pida.
4. **Primero en `flores-test`**, con validación del cliente sobre los mismos proveedores de la captura
   (SUC. DE DOMINGO WEHBE, noviembre 2026), y recién después en producción. Los scripts para Flores
   los corre el desarrollador a mano (`db-scripts/<Formulario>/otras-bases/`): el agente nunca los
   aplica en una base de cliente.

Riesgo para los demás clientes: el cambio de fecha en el reporte 11112141 de DESARROLLO lo reciben
todos los que no tienen `PRJ_FUTURO`. Es la corrección del mismo error, así que el riesgo es bajo.
Arreglar los bugs 1 y 2 sí cambia los números que ven hoy: hay que decidirlo explícitamente.

## Plenitud y versión del VCS de scripts (2026-12-11)

Comparación por `HASH(RDB$PROCEDURE_SOURCE)` y posición de los enlaces en el JSON del reporte:

| Objeto | DESARROLLO | Plenitud prod = test | Flores | VCS de scripts |
|---|---|---|---|---|
| `PROC_GET_CTA_CTE_PROV_IMPU_FMT` | Variante: retención formateada `INTO :RETENCION` (NUMERIC 13,3) | `INTO :RETENCIONES` (VARCHAR 22) | No existe | = Plenitud (último script subido) |
| `PROC_CTACTEPROVEEDOR_IMPUTACION` | A | A | Vieja | — |
| `CTA_CTE_PROVEEDOR_IMPUTACION` | A | A | Vieja | — |
| `DET_CTA_CTE_PROV_IMPUTACION` | A | A | Vieja (sin salida extra) | — |
| `PROC_GET_RETENCIONES_MOVI` | A | A | No existe | — |
| `SALDO_INICIAL_PROVEEDOR` | **Distinta** (6307 c.) | B (6695 c.) | B | — |
| Reporte 11112141 | 63265 b, Fecha = `_FMT.FECHA`, Retención = `_FMT.RETENCION` | Idéntico a DESARROLLO | 70094 b, versión vieja | — |

Conclusiones:
- **Plenitud tampoco está corregido**: muestra la fecha de la factura en las filas de pago. El error es
  general del reporte, no propio de Flores.
- La versión de referencia del `_FMT` es la del VCS (= Plenitud), no la de DESARROLLO. DESARROLLO
  tiene una variante local que mete un texto con formato (`1.234,56`) en una salida NUMERIC: con
  separadores argentinos puede fallar la conversión.
- Con la versión del VCS, `RETENCION` nunca se asigna y el reporte la enlaza: **en Plenitud la columna
  Retención sale vacía**. Para que funcione, el reporte tiene que enlazar `RETENCIONES`.
- `SALDO_INICIAL_PROVEEDOR`: lo raro es DESARROLLO. Flores y Plenitud coinciden; no se toca.
- Ningún objeto de la cadena está en el cliente de migraciones (sin pendientes con filtro por SP y
  tabla; tampoco en `DB_AUDITORIA_CAMBIOS`, que registra desde el 10/11/2026).

## Preguntas abiertas

- ¿Los bugs 1 a 3 entran en este change o van aparte? Recomendado: 1 y 3 sí (son baratos y viajan a
  producción); el 2 (saldo inicial) cambia los saldos de todos los clientes y merece su propio ticket.
- ¿El reporte de Flores tiene algo propio (columnas, logo, textos) que hay que conservar?
- ¿Otros clientes argentinos tienen la misma versión vieja que Flores? No se pudo verificar: tepic-test
  y plenitud-test no respondieron.

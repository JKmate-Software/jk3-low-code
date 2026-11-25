# Design

## Context

Relevado en tepic-prod el 2026-11-24:

- `TMP_CORREGIR_IVA_FACTURAS_ART(P_FECHA_DESDE)` existe en tepic-prod. Es un objeto descartable de
  seguimiento de `apt-tarea-6818-tasa0-proveedor` (design D11) y su fuente está en
  `db-scripts/exportar_diot/otras-bases/tepic-prod-tmp-corregir-iva-facturas-art.sql`. Solo corrige
  renglones sin IVA, casos A (exento/no gravado → tasa 0%) y B (tasa 0% → exento). Tiene un `WHEN ANY DO`
  que traduce errores a `RESULTADO` = 0. El 24/11 corrigió 18 renglones y dejó 2 de CAFE-1054 excluidos.
- Tipos con `IVA_NO_COMPUTABLE` = 1, todos 'Factura' con `PASAJE_CONTABLE` = 1: 10731 Cajas Chicas No
  Deducible, 10939 Gastos No Deducible, 10940 Comprobación No Deducible y 10941 Construcción (este también
  con `ES_CONSTRUCCION_DIOT` = 1). Desde octubre hay renglones de 10731 y 10940 con artículos 'Gravado' en
  `NO_GRAVADO` y artículos 'No gravado' en `EXENTO`, desalineados con su configuración.
- `GENERAR_ASIENTO_PROV` (macro `CP_DARTNET`): si el tipo tiene `IVA_NO_COMPUTABLE` = 1, imputa por renglón
  `NETO + NO_GRAVADO + EXENTO + SUM(filas ES_IVA = 1)` a `COD_CUENTA_COMPRA` (CTA 1..4 según el modelo) del
  artículo, o a la cuenta de `PROC_GET_CUENTA_X_COND_REG_PROV` si el modelo resuelve condicional. La macro
  `CP_DARTIMP` saltea las filas `ES_IVA` = 1 y deja las retenciones (`ES_IVA` = 0) en su propia cuenta.
- `DET_ASIENTOS_MODULOS` no guarda el renglón de origen (`MACRO` nulo): solo cuenta, `DEBE`, `HABER` y
  leyenda. Los 209 comprobantes no computables no anulados de 2026 tienen exactamente un `ASIENTOS_MODULOS`.
- `DET_COMPROBANTES_PROVEEDORES.TOTAL` incluye las retenciones (CAFE-1054: `NO_GRAVADO` 911.39, ISR −11.39,
  `TOTAL` 900). Por eso el importe a conservar es `T = NETO + EXENTO + NO_GRAVADO + IVA`, no `TOTAL`.
- El proveedor 10258 tiene los tipos 1 (`LIQUIDA` 1) y 55 (`LIQUIDA` 0).

## Goals / Non-Goals

**Goals:**
- En tipos no computables, alinear el desglose de cada renglón con la configuración actual de su artículo
  en cualquier dirección (16%, 0%, exento, no gravado), sin alterar el asiento.
- No tocar comprobantes cuyo asiento no cierre con las cuentas de los artículos actuales.

**Non-Goals:**
- Regenerar asientos o corregir los de comprobantes con otra cuenta (quedan excluidos para revisar a mano).
- Cambiar el artículo de un renglón: el SP toma el artículo que ya tiene.
- Tipos con IVA computable en renglones con IVA: siguen fuera de alcance, porque ahí el IVA va a cuentas
  propias y el asiento sí cambiaría.
- Llevar el SP a DESARROLLO o al repositorio de migraciones.

## Decisions

### D1. Modo nuevo en el mismo SP, filtrado por tipo
El modo no computable se agrega a `TMP_CORREGIR_IVA_FACTURAS_ART` como bloque C. A, B y el conteo de
excluidos suman `COALESCE(TC.IVA_NO_COMPUTABLE, 0) = 0`, así ningún renglón entra en dos bloques. Se descarta
un SP aparte porque el procedimiento operativo (conteo, respaldo, corrida, verificación) es el mismo y los
dos se corren juntos después de cada reclasificación.

### D2. Configuración destino por artículo
- 'Gravado' + única fila de `ARTICULOS_TIPOS_ALICUOTAS` con `COD_ALICUOTA_COMPRA` 77 → 16%, tipo de esa fila.
- 'Gravado' + única fila con 102 → 0%, tipo de esa fila.
- 'Exento' sin filas → exento. 'No gravado' sin filas → no gravado.
- Otra combinación → excluido (`RENGLONES_EXCLUIDOS`).

Mismo criterio que `TMP_CORREGIR_IVA_CONSTRUCCION` (77 y 102 únicamente), ampliado a exento y no gravado.

### D3. Renglón alineado
No se toca si ya cumple su destino:
- 16%: `IVA` > 0, `EXENTO` = `NO_GRAVADO` = 0, una única fila `ES_IVA` = 1 de alícuota 77.
- 0%: `IVA` = 0, `NETO` = T, una única fila `ES_IVA` = 1 de alícuota 102.
- Exento: `EXENTO` = T y sin filas `ES_IVA` = 1. No gravado: `NO_GRAVADO` = T y sin filas `ES_IVA` = 1.

Un 16% ya discriminado con otro redondeo no se recalcula.

### D4. Rearmado
Se borran las filas `ES_IVA` = 1 del renglón y se aplica el destino (spec, "Rearmado"). Las filas nuevas se
insertan con `ORDEN` = MAX + 1 del comprobante, `ORDEN_DETALLE` del renglón, `ES_IVA` 1, `ES_PERCEPCION` 0,
cuentas de traslado nulas (las completa `PRV_ACT_CTAS_PROV_ALI` desde el borrador de la DIOT) y `DETALLE`
'IVA 16% AJUSTE NO COMPUTABLE' o 'IVA 0% AJUSTE NO COMPUTABLE'. La fila 77 lleva `IMPORTE` = `IVA`. Las
filas `ES_IVA` = 0 (retenciones) no se tocan.

### D5. Chequeo de cuenta por comprobante
Por comprobante candidato (con algún renglón no alineado y destino soportado):
1. Debe tener exactamente un `ASIENTOS_MODULOS`.
2. Por cada `COD_CUENTA_COMPRA` de los artículos de sus renglones, `SUM(T)` de esos renglones debe igualar
   (±0.05) `SUM(DEBE − HABER)` de `DET_ASIENTOS_MODULOS` de ese asiento en esa cuenta.

Si falla, sus renglones no alineados suman en `RENGLONES_EXCL_CUENTA` y no se toca nada del comprobante.

Se usa `COD_CUENTA_COMPRA` (CTA 1), que es lo que usan los modelos de estos tipos. Un modelo con CTA 2..4
o con regla condicional va a dar diferencia y queda excluido. Eso es conservador: no corrige de más.
Se compara por suma por cuenta y no por línea porque el asiento no guarda el renglón. Dos renglones en la
misma cuenta pueden intercambiar artículos sin que se note, pero eso no cambia el asiento.

Alternativa descartada: solo verificar que exista una línea con la cuenta del artículo. No detecta un
renglón movido a otra cuenta si esa cuenta ya estaba en el asiento por otro renglón.

### D6. Proveedor
16% y 0% asocian al proveedor el tipo del artículo si no lo tiene, con el `LIQUIDA` del proveedor 10258
para ese tipo (generaliza el modelo actual de A, que usa el tipo 55 de 10258). Si 10258 no tiene el tipo, el
renglón queda excluido.

### D7. Cabecera
Por cada comprobante tocado en C: `NETO`, `IVA`, `EXENTO`, `NO_GRAVADO` de la cabecera = suma del detalle
(como `TMP_CORREGIR_IVA_CONSTRUCCION`). `TOTAL` e `IMPUESTO` no se tocan. A y B siguen ajustando la cabecera
por diferencia, como hoy.

### D8. Sin `WHEN ANY DO`
Se quita el bloque `WHEN ANY DO` (convención Firebird del repo). Ante un error, la excepción se propaga y
Firebird deshace lo hecho por la llamada. `RESULTADO` = 0 queda solo para la validación de `P_FECHA_DESDE`
y la del proveedor modelo.

### D9. Script fuera de `pendientes/`, con respaldo del fuente
Como en 6818 D7, el SP es descartable y se aplica directo en tepic-prod (excepción DIOT vigente hasta
~2026-12-01), así que no pasa por `pendientes/` ni por DESARROLLO. Antes del `CREATE OR ALTER` se guarda el
fuente vigente de tepic-prod en
`db-scripts/exportar_diot/rollback/tepic-prod-tmp-corregir-iva-facturas-art-sp-20261124-rollback.sql`
(`SELECT RDB$PROCEDURE_SOURCE` por `firebird-clientes`).

### D10. Respaldo de datos por SELECT
El filtro `validateSql` bloquea la consulta generadora del paso 2 (arma texto con `DELETE`/`INSERT`). Como
en las corridas anteriores, el paso 2 se mantiene para IBExpert y, por MCP, el rollback se arma con
`SELECT` de los valores previos: renglones, cabeceras, filas `ES_IVA` = 1 a borrar (todas sus columnas) y
proveedores sin el tipo.

### D11. Validación contra la planilla de la contadora
Fuente: `workspace/Diot/Correcion Articulos No Deducibles.xlsx`, hoja COME-004, filas con `Cód. comprobante`
numérico (69; se descarta la fila TOTALES). Se lee con openpyxl en local. Los datos de tepic-prod salen por
`SELECT` con `IN (...)` sobre los 69 códigos (sin `UNION`, que bloquea `validateSql`) y la comparación se hace
en local.

| Columna planilla | tepic-prod |
|---|---|
| Tipo | `TIPOS_COMPROBANTES` del comprobante |
| Tasa 0% | `SUM(NETO)` de renglones con fila de alícuota 102 (COME-0003) |
| Exento | `SUM(EXENTO)` de los renglones |
| Gravado | `SUM(NETO)` de renglones con fila de alícuota 77 (COME-0004) |
| IVA | `SUM(IVA)` de los renglones |
| Otros impuestos | `SUM(IMPORTE)` de filas con `ES_IVA` = 0 |
| Total factura | `COMPROBANTES_PROVEEDORES.TOTAL` |

La columna sin encabezado entre Total factura y Artículos filtrados (total del comprobante impreso) se ignora:
el sistema guarda Total factura. Tolerancia ±0.05 por importe.

Clasificación por comprobante: OK; REDONDEO (todas las diferencias ≤ 0.05); DESGLOSE (mismo total y mismo
importe por renglón, distinto reparto entre Tasa 0%, Exento, Gravado e IVA); TOTAL; TIPO; ARTICULO (falta o
sobra COME-0003/COME-0004 respecto de la planilla); ANULADO/INEXISTENTE. Si la fila de la planilla no cierra
consigo misma (Tasa 0% + Exento + Gravado + IVA + Otros ≠ Total factura, p. ej. 8854, 9127, 14675, 21977,
22555), queda A CONFIRMAR y no se corrige.

### D12. Alcance de la corrección por planilla
Solo se corrigen comprobantes DESGLOSE o REDONDEO con un único renglón por categoría (uno de Tasa 0%, uno de
Gravado), sin cambiar el importe del renglón (`T`), el `TOTAL`, el artículo, el tipo ni el asiento. El script
tiene una sentencia explícita por renglón, cabecera y fila de alícuota (sin SP), con respaldo previo en
`rollback/`. Después de aplicarlo se verifica que el asiento siga cerrando por cuenta (criterio de D5). TOTAL,
TIPO, ARTICULO, A CONFIRMAR y los comprobantes con varios renglones por categoría quedan en el informe para la
contadora.

## Risks / Trade-offs

- **[Cuenta por suma]** Un comprobante con dos renglones en la misma cuenta que intercambiaron importes
  pasaría el chequeo. → No cambia el asiento por cuenta, que es lo que importa.
- **[Redondeo 16%]** `ROUND(T / 1.16, 2)` puede diferir en centavos del IVA del XML del CFDI. → Mismo
  criterio que la corrección de construcción. El renglón queda cerrado (`NETO + IVA = T`).
- **[DIOT de 10731/10940]** Los renglones pasados a 16% aparecen con IVA en el borrador y en las columnas
  de IVA de la DIOT, como los que ya estaban bien cargados. → Es el efecto buscado. Se revisa el borrador de
  octubre y noviembre después de la corrida.
- **[Construcción]** 10941 queda cubierto también por `TMP_CORREGIR_IVA_CONSTRUCCION`. → Ese SP solo toma
  renglones sin IVA y sin filas: después de una corrida de este, no encuentra nada.
- **[Planilla]** Es un export con anotaciones a mano; algunas filas no cierran consigo mismas. → Quedan A
  CONFIRMAR y no se corrigen. La corrección no cambia importes de renglón ni asientos, así que un error en la
  planilla solo afectaría el desglose de IVA, que se revierte con el respaldo.
- **[Excepción tepic-prod]** Vence ~2026-12-01. → Si la implementación pasa esa fecha, se confirma con el
  desarrollador antes de aplicar.

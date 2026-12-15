**Tarea JKmate:** #7172 -- Consulta de saldos de pasivos: ordenar grilla, agregar grilla de pagos por pasivo y exportar cargos/abonos a Excel
**Ticket JKmate:** #75219 -- Ajuste en informe de pasivos financieros

# Proposal

## Why

En plenitud-prod, `abm/consulta_saldos_pasivos` (111741710) tarda 24,4 s en buscar del 01/01/2026 al
31/10/2026 con corte 31/10/2026 (12.350 pasivos). El costo está en el `FOR SELECT` de
`PRV_GET_SALDOS_PASIVOS_CORTE` (10,0 s por pasada, y `PROC_LIST_SALDOS_PASIVOS_CORTE` lo recorre dos veces):
Firebird 3 resuelve el join partiendo de `MOVIMIENTOS_FONDOS` por fecha (332.649 movimientos en el rango) en vez
de partir de las 20 cuentas de pasivo (56.614 renglones de `DET_MOVIMIENTOS_FONDOS`). Con un `PLAN` explícito
que arranca por las cuentas, el mismo cursor tarda 4,6-5,3 s y devuelve los mismos renglones.

## What Changes

- `PRV_GET_SALDOS_PASIVOS_CORTE`: el `FOR SELECT` principal arranca por `CUENTAS_FONDOS` y lleva un `PLAN`
  explícito: `CUENTAS_FONDOS` → `DET_MOVIMIENTOS_FONDOS` por `FK_DET_MOVIMIENTOS_FONDOS2` (`COD_CUENTA`) →
  `MOVIMIENTOS_FONDOS` por `PK_MOVIMIENTOS_FONDOS` → `TIPOS_COMPROBANTES` por `PK_TIPOS_COMPROBANTES`, con
  `EMPRESAS` por `PK_EMPRESAS` y `SORT` para el `ORDER BY` actual. Firma, salida, filtros y orden sin cambios.
- `PROC_LIST_MAYOR_PASIVOS_CORTE`: deja de devolver `SALDO` (se quita de `RETURNS` y del cuerpo el acumulado).
  El Excel detallado (`BTN_EXPORTAR_MAYOR`, que exporta el dataset completo) queda con Debe y Haber, sin columna
  Saldo. Pedido del desarrollador (2026-12-11).
- Sin cambios en `PROC_LIST_SALDOS_PASIVOS_CORTE` (sigue con dos pasadas: decisión del desarrollador),
  `PROC_LIST_PAGOS_PASIVO_CORTE`, webservices ni formulario. Los dos públicos que usan el privado se aceleran
  solos.

## Capabilities

### New Capabilities
<!-- Ninguna. -->

### Modified Capabilities
- `consulta_saldos_pasivos/saldos-pasivos-fecha-corte`: se agrega un requisito de tiempo de respuesta con
  resultados idénticos para la consulta de un período amplio, y el requisito "Exportación detallada tipo mayor"
  pasa a no incluir la columna de saldo.

## Impact

**Código / formularios afectados**
- Ninguno. `JK3-ADA/Forms/111741710-consulta_saldos_pasivos/` no cambia (ni controles, ni eventos, ni
  `dependencias.json`).

**Tools MCP para el cambio estructural**
- Ninguna de estructura. `extract_ddl` (jk3-DESARROLLO) para el rollback; `firebird-desarrollo` para aplicar y
  verificar; `firebird-clientes` (`plenitud-prod`, solo lectura) para medir.

**Cambios de BD** (sin cambios de esquema; script en `db-scripts/consulta_saldos_pasivos/pendientes/`)
- `CREATE OR ALTER PROCEDURE PRV_GET_SALDOS_PASIVOS_CORTE`: mismo cuerpo con el `FROM` reordenado y el `PLAN`
  explícito. Respaldo previo en `rollback/`.
- `CREATE OR ALTER PROCEDURE PROC_LIST_MAYOR_PASIVOS_CORTE`: misma firma y mismas filas, sin el campo de salida
  `SALDO`. Respaldo previo en `rollback/`.
- Los índices que nombra el `PLAN` existen con el mismo nombre en DESARROLLO y en plenitud-prod (verificado
  2026-12-11). Un cliente sin alguno de ellos no podría compilar el SP (ver design.md, Riesgos).

**Consumidores de objetos modificados (`JKMT_DONDE_SE_USA`, 2026-12-11)**
- `PRV_GET_SALDOS_PASIVOS_CORTE`: sin consumidores registrados en JK3. Lo llaman `PROC_LIST_SALDOS_PASIVOS_CORTE`
  y `PROC_LIST_MAYOR_PASIVOS_CORTE` (riesgo MEDIO por tabla, lógica interna con la misma firma; en la práctica
  solo cambia el plan de acceso: misma salida, mismos filtros y mismo orden).
- `PROC_LIST_MAYOR_PASIVOS_CORTE` (SP y webservice): solo `abm/consulta_saldos_pasivos` `FORM_SCRIPTS`
  (`exportarExcelMayor()`, riesgo ALTO por tabla: se quita un campo de salida). No se adapta: el JS no lee
  `SALDO`, exporta el dataset con `SELECT *`; el efecto es justamente que el Excel pierde la columna.
- Delphi: `PRV_GET_SALDOS_PASIVOS_CORTE` no aparece en `_indice/sp-usos.json` ni en la búsqueda directa sobre
  `.pas`/`.dfm` (2026-12-11); `PROC_LIST_MAYOR_PASIVOS_CORTE` tampoco figura en `_indice/sp-usos.json`
  (2026-12-11; el SP se creó el 2026-12-10).

**Dependencias a declarar en `dependencias.json`**
- Ninguna.

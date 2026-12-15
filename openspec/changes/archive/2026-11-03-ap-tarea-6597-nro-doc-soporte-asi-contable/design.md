# Design

## Context

En `PROC_LIST_CONTROL_ASI_CONTABLE` hay dos versiones (ver proposal.md, What Changes):

- **DESARROLLO**: 19 salidas, `GROUP BY` por asiento/cuenta/ítem, tercero y número de comprobante
  resueltos por búsquedas.
- **Plenitud** (base `plenitud` de `firebird-clientes`, la más nueva): 25 salidas, sin agrupar,
  tercero y número de comprobante leídos de `DET_ASIENTOS.TERCERO`/`NRO_COMPROBANTE`. Esas columnas
  se mantienen con `PROC_ACT_TERCERO` y los triggers `TR_*_AU_DOCUMENTO`/`TR_PROVEEDORES_AU_CUIT`.

Todos los objetos que usa la versión Plenitud ya existen en DESARROLLO con tipos compatibles:
`DET_ASIENTOS.TERCERO` `VARCHAR(100)`, `DET_ASIENTOS.NRO_COMPROBANTE` `VARCHAR(15)`,
`TIPOS_CUENTAS.COMPORTAMIENTO` `VARCHAR(12)`, `VW_CENTROS_COSTOS` con sus cuatro columnas y
`COMPROBANTES_PROVEEDORES.NRO_DOCUMENTO_SOPORTE` `INTEGER`. El mecanismo que llena `TERCERO` no
existe en DESARROLLO.

## Goals / Non-Goals

**Goals:**
- Que el fuente de DESARROLLO sea la versión de Plenitud más `NRO_DOCUMENTO_SOPORTE`, para que la
  próxima entrega a Plenitud no le haga perder nada.

**Non-Goals:**
- Portar `PROC_ACT_TERCERO` y los triggers que llenan `DET_ASIENTOS.TERCERO`/`NRO_COMPROBANTE`
  (decisión del desarrollador).
- Corregir comportamientos heredados de la versión Plenitud (ver Risks).
- Mostrar el campo en la grilla de `mayor_contabilidad`.

## Decisions

1. **Partir del fuente de Plenitud, no del de DESARROLLO.** Pedido explícito: Plenitud tiene la
   versión más nueva. Agregar el campo sobre la versión de DESARROLLO obligaría a reconciliar las dos
   al desplegar. Alternativa descartada: solo agregar el campo a la versión de DESARROLLO.
2. **`NRO_DOCUMENTO_SOPORTE` por subselect escalar en el `SELECT` principal** (`SELECT
   CP.NRO_DOCUMENTO_SOPORTE FROM COMPROBANTES_PROVEEDORES CP WHERE CP.COD_COMPROBANTE_PROVEEDOR =
   AM.COD_COMPROBANTE_PROVEEDOR`), igual que el subselect comentado de `NRO_COMPROBANTE` en el mismo
   SP. `COD_COMPROBANTE_PROVEEDOR` es PK, así que no multiplica filas. Si `AM` no existe o su
   `COD_COMPROBANTE_PROVEEDOR` es `NULL`, da `NULL`. Alternativa: un `LEFT JOIN`. Es equivalente,
   pero suma un join a una consulta que ya tiene cinco. `PROC_LIST_CONTROL_MOV_CONTABLE` lo resuelve
   con un `SELECT ... INTO` por fila dentro del `FOR`; acá no hace falta, porque ya está el join a
   `ASIENTOS_MODULOS`.
3. **Columna nueva al final de `RETURNS`.** No cambia el orden de las existentes. Los consumidores
   que leen por nombre o con `SELECT *` siguen funcionando.
4. **Sin precompilador ni proxy por cliente.** Es un listado de lectura con firma de entrada
   estable. La diferencia de datos entre bases (`TERCERO` lleno o vacío) no es una variante de
   lógica.
5. **Contrato `RESULTADO`/`MENSAJE_ERROR`: no aplica.** Es un SP de listado (`PROC_LIST_`)
   consumido con `SELECT *`. Se mantiene sin esas columnas, como hoy en ambas bases.

## Risks / Trade-offs

- [En DESARROLLO, `CLIENTE_PROVEEDOR` y `NRO_COMPROBANTE` salen en `NULL`, porque `TERCERO` y
  `NRO_COMPROBANTE` de `DET_ASIENTOS` están vacíos] → Queda documentado en proposal.md (Impact). Las
  pruebas funcionales del campo nuevo se validan en DESARROLLO. La comparación de filas y valores
  contra la versión anterior se hace en `plenitud` como solo lectura, ejecutando el SP de Plenitud;
  no se instala nada ahí.
- [Más filas que antes en DESARROLLO (sin `GROUP BY`): la grilla de `mayor_contabilidad` y
  `LIST_SALDO_CUENTAS_3RO_ACUM` ven renglones separados] → Los totales de `DEBE`/`HABER` por cuenta no
  cambian. La task de verificación lo controla sumando antes y después.
- [Heredado de Plenitud: en la fila de saldo sin imputar, `CAT_CENTRO_COSTO`,
  `AGRUPACION_CAT_CENTRO_COSTO`, `AREA_CENTRO_COSTO` y `COND_IMPOSITIVA_CC` no se limpian y pueden
  arrastrar los del último centro de costo] → Se porta tal cual para no divergir de Plenitud. Si
  molesta, va en un change aparte para las dos bases.
- [`TIPOS_CUENTAS.COMPORTAMIENTO` es `VARCHAR(12)` en DESARROLLO y la salida es `VARCHAR(30)`] → Es
  un ensanchamiento, sin riesgo de truncado.

## Migration Plan

1. Respaldar el DDL actual en `db-scripts/mayor_contabilidad/rollback/`.
2. Aplicar el script de `pendientes/` en DESARROLLO (flujo de `jkmate-apply`).
3. Rollback: ejecutar el `CREATE OR ALTER` del respaldo. Las salidas nuevas desaparecen y no hay
   datos que migrar.
4. Para entregar a Plenitud: el mismo script es un superconjunto de su versión actual (le suma
   `NRO_DOCUMENTO_SOPORTE`). Ese despliegue va fuera de `db-scripts/`.

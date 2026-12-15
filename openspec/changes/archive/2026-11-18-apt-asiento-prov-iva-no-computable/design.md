# Design

## Context

- `GENERAR_ASIENTO_PROV` arma el asiento de un comprobante de proveedor recorriendo los renglones del
  asiento modelo (`DET_ASIENTOS_MODELOS_MODULOS`) y resolviendo cada macro (`VARIABLES.MACRO`).
- El modelo 88 ("FAC COMPRAS NO DEDUCIBLES", tipos 10731, 10939 y 10940) usa hoy `CP_DARTTOT` (Debe) y
  `CP_TOTAL` (Haber). `CP_DARTTOT` toma `DET_COMPROBANTES_PROVEEDORES.TOTAL`, que incluye el IVA y las
  retenciones del renglón.
- Comparación de `GENERAR_ASIENTO_PROV` (2026-11-17):

  | Base | Largo | Diferencias |
  |---|---|---|
  | DESARROLLO / tepic-prod | 34.908 | versión de referencia (idénticas) |
  | Honduras | 34.319 | `PROC_GET_CUENTA_X_COND_REG_PROV` de 5 parámetros (sin `ORDEN`); usa `RESUELVE_CONDICIONAL` del modelo y no el de la alícuota; no lee `DC.ORDEN` en `CP_PPPCC`/`CP_PPPCU`/`CP_DARTNET`/`CP_DARTTOT` |
  | Plenitud (copia local del 2026-08-15; `plenitud-prod` no respondió) | 34.380 | igual a Honduras + `EXECUTE PROCEDURE PROC_ACT_TERCERO (:COD_ASIENTO_MODULO)` al final |

- `PROC_GET_CUENTA_X_COND_REG_PROV`: DESARROLLO/tepic 6.138 caracteres, con `ORDEN` como 2º parámetro,
  filtro `AND DC.ORDEN = :ORDEN` y `ORDER BY D.ORDEN` sobre `ARTICULOS_REGLAS_CONDICIONALES`; Plenitud y
  Honduras 6.043, sin esas tres cosas. En las cuatro bases su único consumidor es `GENERAR_ASIENTO_PROV`.
- `PROC_ACT_TERCERO` y `DET_ASIENTOS_MODULOS.TERCERO`/`NRO_DOCUMENTO` existen en Plenitud y Honduras, no
  en DESARROLLO ni en tepic-prod.
- `ARTICULOS_REGLAS_CONDICIONALES.ORDEN` existe en DESARROLLO, tepic-prod y Honduras; falta en la copia de
  Plenitud.
- Ninguna base tiene hoy tipos con `IVA_NO_COMPUTABLE = 1`.

## Goals / Non-Goals

**Goals**
- En tipos con `IVA_NO_COMPUTABLE = 1`, el IVA de cada renglón va sumado a su neto, en la cuenta del
  gasto, y las retenciones en renglones propios.
- Un único `GENERAR_ASIENTO_PROV` (el de tepic + `PROC_ACT_TERCERO`) que migre a Plenitud y Honduras
  junto con el `PROC_GET_CUENTA_X_COND_REG_PROV` de tepic.

**Non-Goals**
- `CU_IVA_ART`, `CP_TOTIMPU`, `CP_SDETIMP`, `CP_TOTDETA` y `CP_TOTGRAV` no cambian: son macros de totales
  o de IVA por concepto que ningún modelo de tipos no deducibles usa. Un modelo de un tipo marcado no
  debe combinarlas con `CP_DARTNET`/`CP_DCONNET`.
- No hay scripts en `db-scripts/` para `PROC_ACT_TERCERO` ni para columnas. `PROC_ACT_TERCERO` lo creó el
  desarrollador a mano en DESARROLLO (copia idéntica de plenitud-prod) y su fila de auditoría (804) se adoptó
  a este change: viaja en la migración, que lo convierte en `CREATE OR ALTER` (no falla donde ya existe).
  Las columnas van como prerequisitos (D5).
- No se toca `GENERAR_ASIENTO_PROV_AGRUPADO` ni los SPs masivos.

## Decisions

### D1. La marca es `TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE`
Se lee una vez en el `SELECT` del comprobante (`COALESCE(TC.IVA_NO_COMPUTABLE, 0)` en una variable nueva
`IVA_NO_COMPUTABLE SMALLINT`). Ya existe en las cuatro bases, tiene checkbox en `abm/tipos_de_comprobantes`
y su semántica (IVA que no se acredita ni se traslada) es la de las facturas no deducibles.
*Alternativas descartadas*: `COD_CUENTA_IVA_ARTICULO` (también cambia las facturas deducibles del modelo
71, que comparten artículos) y reglas condicionales por artículo (2.855 filas que mantener en cada alta).

### D2. Neto + IVA en las macros de renglón
`CP_DARTNET` y `CP_DCONNET` calculan:
```sql
(DC.NETO + DC.NO_GRAVADO + DC.EXENTO)
  + IIF(:IVA_NO_COMPUTABLE = 1,
        COALESCE((SELECT SUM(AL.IMPORTE) FROM DET_COMPROBANTES_PROV_ALICUOTAS AL
                  WHERE AL.COD_COMPROBANTE_PROVEEDOR = DC.COD_COMPROBANTE_PROVEEDOR
                    AND AL.ORDEN_DETALLE = DC.ORDEN AND AL.ES_IVA = 1), 0),
        0)
```
La cuenta, centro de costo y regla condicional siguen resolviéndose igual (la del gasto).

### D3. Omitir el IVA en las macros de alícuotas, solo si tiene renglón
`CP_DARTIMP`, `CP_DCONIMP` y `CP_DETIMPU` agregan al `WHERE`:
```sql
AND (:IVA_NO_COMPUTABLE = 0 OR COALESCE(DC.ES_IVA, 0) = 0 OR DCP.ORDEN IS NULL)
```
`CP_DETIMPU` hace `LEFT JOIN` al detalle: una alícuota de IVA sin renglón (`DCP.ORDEN IS NULL`) no tiene
dónde sumarse, así que se sigue asentando aparte para no desbalancear. En `CP_DARTIMP`/`CP_DCONIMP` el
join es `INNER` y esa rama no aplica.

### D4. `PROC_GET_CUENTA_X_COND_REG_PROV` sin cambios de firma ni lógica
Se mantiene la versión de DESARROLLO/tepic tal cual (`ORDEN` en 2º lugar, `AND DC.ORDEN = :ORDEN`,
`ORDER BY D.ORDEN`) y solo se le agrega un comentario de encabezado que explica el SP (para qué sirve, sus
parámetros y el orden de resolución: aplicador, artículo sin alícuota, artículo con IVA y alícuota,
alícuota). Así queda registrado como modificado en la auditoría de DDL y viaja en la migración: el
`GENERAR_ASIENTO_PROV` nuevo llama con 6 parámetros y no compila contra la versión de 5 de Plenitud y
Honduras.

Orden de migración en los clientes: primero `PROC_GET_CUENTA_X_COND_REG_PROV`, después
`GENERAR_ASIENTO_PROV`, en la misma migración y seguidos. Entre los dos, el `GENERAR_ASIENTO_PROV` viejo del
cliente (5 parámetros) queda incompatible con el SP nuevo. En DESARROLLO/tepic no hay ventana: la firma no
cambia.

### D5. Columnas faltantes en clientes: prerequisitos del sistema de migraciones
Decisión del desarrollador (2026-11-17): se respeta el esquema de migraciones. La migración del change lleva
solo los SPs (`PROC_ACT_TERCERO`, `PROC_GET_CUENTA_X_COND_REG_PROV`, `GENERAR_ASIENTO_PROV`, filas 804-806
de `DB_AUDITORIA_CAMBIOS`). Las columnas que falten en un cliente se capturan, al fallar la migración ahí,
con `SPDB_EJECUTAR_PREREQUISITO(<COD_SCRIPT>, 'TABLE', '<tabla>', '<campo>', 'ALTER TABLE <tabla> ADD ...')`;
la app las sube y el Repositorio las agrega al script como `EJECUTAR_SI_NO_EXISTE`, condicionales para todo
cliente pendiente:

| Columna | Falta en | DDL del prerequisito |
|---|---|---|
| `DET_ASIENTOS_MODULOS.TERCERO` / `NRO_DOCUMENTO` | tepic-prod | `ALTER TABLE DET_ASIENTOS_MODULOS ADD TERCERO VARCHAR(100)` / `ADD NRO_DOCUMENTO VARCHAR(35)` |
| `ALICUOTAS.RESUELVE_CONDICIONAL` | plenitud-prod, Honduras | `ALTER TABLE ALICUOTAS ADD RESUELVE_CONDICIONAL T_BOOLEAN_NULL` |
| `ARTICULOS_REGLAS_CONDICIONALES.ORDEN` | ninguna base verificada (solo la copia local vieja de Plenitud) | `ALTER TABLE ARTICULOS_REGLAS_CONDICIONALES ADD ORDEN INTEGER` |

`SPDB_EJECUTAR_PREREQUISITO` exige un campo por llamada, el script ya subido y que el objeto no exista en esa
base (no sirve en DESARROLLO). La fila 803 (`ALTER TABLE DET_ASIENTOS_MODULOS`) la borró el desarrollador
para que no viaje en el cuerpo de la migración. Sin `ALICUOTAS.RESUELVE_CONDICIONAL`, `GENERAR_ASIENTO_PROV`
no compila en Plenitud/Honduras: en esos clientes la columna queda nula y las macros de alícuota no resuelven
por regla condicional hasta que se configure.

### D6. `PROC_ACT_TERCERO` al final
Se agrega después de `JKMT_CHECAR_DIST_ASIENTO`, igual que en Plenitud. El script de
`GENERAR_ASIENTO_PROV` no compila en DESARROLLO hasta que el desarrollador cree `PROC_ACT_TERCERO` y las
columnas (prerrequisito, task 1.1). Orden en la migración: prerequisitos de columnas (D5),
`PROC_ACT_TERCERO`, `PROC_GET_CUENTA_X_COND_REG_PROV`, `GENERAR_ASIENTO_PROV`.

## Configuración posterior en tepic-prod

Fuera de `db-scripts/` (que solo apunta a DESARROLLO), con ok puntual del desarrollador y después de que
los SPs lleguen a tepic-prod. Decisión del desarrollador (2026-11-17): el modelo 88 se borra y los tipos no
deducibles usan el modelo 71 (idéntico en tepic-prod y DESARROLLO: `CP_DARTNET` + `CP_DETIMPU` al Debe,
`CP_TOTAL` a la 3964 al Haber); la marca es lo que suma el IVA al gasto.
```sql
UPDATE TIPOS_COMPROBANTES SET IVA_NO_COMPUTABLE = 1, COD_ASIENTO_ASOCIADO = 71
 WHERE COD_TIPO_COMPROBANTE IN (10731, 10939, 10940);
```
Después, regenerar con el modelo 71 los 2 asientos ya generados con el 88 y recién entonces borrar el
modelo 88 (`DET_ASIENTOS_MODELOS_MODULOS` y `ASIENTOS_MODELOS_MODULOS`), una vez confirmado que ningún tipo
ni asiento lo referencia.

## Risks / Trade-offs

- **Marca compartida**: tildar `IVA_NO_COMPUTABLE` también saca el tipo del traslado de IVA y cambia su
  columna en la DIOT. Hay que confirmarlo con contabilidad antes de configurarlo en tepic-prod.
- **Plenitud verificado en prod (2026-11-17)**: `PROC_GET_CUENTA_X_COND_REG_PROV` de 5 parámetros,
  `ARTICULOS_REGLAS_CONDICIONALES.ORDEN` presente (13.925 reglas), `ALICUOTAS.RESUELVE_CONDICIONAL`
  ausente (prerequisito, D5). El modelo 75 (`CP_DARTNET` con `RESUELVE_CONDICIONAL = 1`, 23 tipos, 1.322 asientos en
  2026) pasa a resolver con `ORDER BY D.ORDEN` y el filtro por renglón: comparar asientos antes y después
  en una copia antes de migrar.
- **Migración a clientes (D4)**: `PROC_GET_CUENTA_X_COND_REG_PROV` y `GENERAR_ASIENTO_PROV` van seguidos y
  en ese orden. Sin verificar: si Firebird rechaza el `ALTER` de `PROC_GET_CUENTA_X_COND_REG_PROV` porque
  el `GENERAR_ASIENTO_PROV` viejo del cliente depende de él, habrá que dropear y recrear (o alterar primero
  `GENERAR_ASIENTO_PROV` a una versión sin la llamada). Probarlo en una copia del cliente antes de migrar.
- **Comportamiento nuevo en los clientes**: al migrar, Plenitud y Honduras pasan a usar el
  `RESUELVE_CONDICIONAL` de la alícuota y el `ORDER BY D.ORDEN` de las reglas por artículo, como tepic. Si
  tienen alícuotas con `RESUELVE_CONDICIONAL = 1` o reglas con `ORDEN` distinto, sus asientos pueden
  cambiar: revisarlo antes de migrar.

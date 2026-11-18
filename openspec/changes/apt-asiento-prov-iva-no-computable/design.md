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
- Un único `GENERAR_ASIENTO_PROV` (el de tepic + `PROC_ACT_TERCERO`) que pueda migrar a Plenitud y
  Honduras sin romper.

**Non-Goals**
- `CU_IVA_ART`, `CP_TOTIMPU`, `CP_SDETIMP`, `CP_TOTDETA` y `CP_TOTGRAV` no cambian: son macros de totales
  o de IVA por concepto que ningún modelo de tipos no deducibles usa. Un modelo de un tipo marcado no
  debe combinarlas con `CP_DARTNET`/`CP_DCONNET`.
- No se crean `PROC_ACT_TERCERO` ni las columnas de tercero: los crea el desarrollador antes, por fuera
  del sistema de migraciones.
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

### D4. `ORDEN` al final de `PROC_GET_CUENTA_X_COND_REG_PROV`, con `DEFAULT NULL`
Firebird 3 solo admite valores por defecto en los parámetros finales. La firma queda
`(COD_COMPROBANTE_PROVEEDOR, COD_ARTICULO, COD_ALICUOTA, COD_APLICADOR_REGLA, ES_IVA, ORDEN DEFAULT NULL)`:
coincide con la de 5 parámetros de Plenitud/Honduras más `ORDEN` al final. El filtro pasa a
`AND (:ORDEN IS NULL OR DC.ORDEN = :ORDEN)`. Las 8 llamadas de `GENERAR_ASIENTO_PROV` pasan `ORDEN` último.

Orden de migración en los clientes: primero `PROC_GET_CUENTA_X_COND_REG_PROV` (su `GENERAR_ASIENTO_PROV`
viejo sigue llamando con 5 parámetros, y `ORDEN` toma `NULL`), después `GENERAR_ASIENTO_PROV`. En
DESARROLLO/tepic, entre los dos scripts la llamada vieja queda desalineada (pasa `ORDEN` donde ahora va
`COD_ARTICULO`): se aplican uno detrás del otro, sin generar asientos en el medio.

### D5. `ARTICULOS_REGLAS_CONDICIONALES.ORDEN` idempotente
`EXECUTE BLOCK` que consulta `RDB$RELATION_FIELDS` y solo si falta corre
`EXECUTE STATEMENT 'ALTER TABLE ARTICULOS_REGLAS_CONDICIONALES ADD ORDEN INTEGER'`. En DESARROLLO es no-op,
así que la auditoría de DDL no lo registra: al archivar hay que sumar este bloque a la migración a mano.

### D6. `PROC_ACT_TERCERO` al final
Se agrega después de `JKMT_CHECAR_DIST_ASIENTO`, igual que en Plenitud. El script de
`GENERAR_ASIENTO_PROV` no compila en DESARROLLO hasta que el desarrollador cree `PROC_ACT_TERCERO` y las
columnas (prerrequisito, task 1.1).

## Configuración posterior en tepic-prod

Fuera de `db-scripts/` (que solo apunta a DESARROLLO), con ok puntual del desarrollador y después de que
los SPs lleguen a tepic-prod:
```sql
UPDATE TIPOS_COMPROBANTES SET IVA_NO_COMPUTABLE = 1 WHERE COD_TIPO_COMPROBANTE IN (10731, 10939, 10940);
UPDATE DET_ASIENTOS_MODELOS_MODULOS SET COD_VARIABLE = 43            -- CP_DARTTOT -> CP_DARTNET
 WHERE COD_ASIENTO_MODELO = 88 AND ORDEN = 1 AND COD_VARIABLE = 44;
INSERT INTO DET_ASIENTOS_MODELOS_MODULOS (COD_ASIENTO_MODELO, ORDEN, COD_VARIABLE, TIPO_IMPUTACION,
  NRO_CUENTA, COEFICIENTE, RESUELVE_CONDICIONAL)
VALUES (88, 3, 45, 'Debe', 'CTA 1', 1, 0);                           -- CP_DETIMPU
```
Y regenerar los 2 asientos ya generados con el modelo 88. Los `COD_VARIABLE` (43, 44, 45) son los de
tepic-prod; confirmarlos en DESARROLLO antes de probar.

## Risks / Trade-offs

- **Marca compartida**: tildar `IVA_NO_COMPUTABLE` también saca el tipo del traslado de IVA y cambia su
  columna en la DIOT. Hay que confirmarlo con contabilidad antes de configurarlo en tepic-prod.
- **Plenitud sin verificar en prod**: la comparación usó la copia local del 2026-08-15. Antes de migrar,
  revisar en `plenitud-prod` la firma de `PROC_GET_CUENTA_X_COND_REG_PROV` y la columna `ORDEN`.
- **Ventana entre scripts (D4)**: en DESARROLLO y tepic, aplicar los dos SPs seguidos.
- **Comportamiento nuevo en los clientes**: al migrar, Plenitud y Honduras pasan a usar el
  `RESUELVE_CONDICIONAL` de la alícuota y el `ORDER BY D.ORDEN` de las reglas por artículo, como tepic. Si
  tienen alícuotas con `RESUELVE_CONDICIONAL = 1` o reglas con `ORDEN` distinto, sus asientos pueden
  cambiar: revisarlo antes de migrar.

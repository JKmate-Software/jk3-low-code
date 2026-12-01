# Design

## Context

- `PROC_LISTADO_BONIFICA_CONTABLES` es un SP de listado sin formulario JK3: `JKMT_DONDE_SE_USA` no
  devuelve consumidores en DESARROLLO ni en tepic-prod y no hay reporte web con "bonifica" en el nombre.
- La versión de tepic-prod (27 salidas, `CHAR_LENGTH(RDB$PROCEDURE_SOURCE) = 8190`) difiere de la de
  DESARROLLO (23 salidas, 9274 caracteres, con bloque `CUOTAS_PERIODICAS` y `ARTICULOS_ORIGINALES`).
  Producción es la referencia: es lo que el cliente usa hoy.
- El SP ya devuelve una fila por artículo (`CONCEPTO`) en tres `FOR` sobre `DET_COMPROBANTES` + `ARTICULOS`:
  bloque 1 rama `Nota de crédito`, bloque 1 rama resto, y bloque 2.
- El subgrupo es `ARTICULOS.COD_SUBGRUPO → SUBGRUPOS.DESCRIPCION` (`VARCHAR(80)`).

## Goals / Non-Goals

**Goals:**
- DESARROLLO queda con la misma versión que producción antes de cualquier cambio funcional, para que
  el diff del change sea solo el subgrupo.
- La salida `SUBGRUPO` se agrega al final del `RETURNS`, sin tocar el orden de las salidas existentes.

**Non-Goals:**
- Factura ligada a la NC (pendiente con el cliente; change aparte).
- Corregir comportamientos heredados de prod (ej. en el bloque 1, rama no-NC, `SUBTOTAL`/`IVA` se ponen
  en 0 recién después del `FOR`, así que las filas toman los valores del comprobante anterior). Solo se
  deja anotado.
- Aplicar en tepic-prod: este change termina en DESARROLLO; el pase a producción sigue el circuito
  habitual (repositorio de migraciones).

## Decisions

1. **Dos scripts separados (sync de prod, luego subgrupo)** en vez de un único `CREATE OR ALTER` con la
   versión de prod + subgrupo. Así el primero se puede verificar contra prod sin ruido y el segundo
   tiene un diff mínimo y revisable. Alternativa descartada: un solo script; mezcla la divergencia
   heredada con el cambio pedido y hace más difícil revisar y migrar.
2. **`LEFT JOIN SUBGRUPOS` dentro de cada `FOR` de detalle** en vez de un `SELECT ... INTO :SUBGRUPO`
   aparte por fila: es set-based, no agrega consultas por fila, y un artículo sin subgrupo no pierde la
   fila (sale `NULL`). Como el `FOR ... INTO` asigna `SUBGRUPO` en cada vuelta, no quedan valores de la
   fila anterior.
3. **Tipo `VARCHAR(80)`**, igual que `SUBGRUPOS.DESCRIPCION` en tepic-prod (charset por defecto de la
   base, ISO8859_1, igual que en DESARROLLO).
4. **Sin contrato `RESULTADO`/`MENSAJE_ERROR`**: es un SP de listado existente sin validaciones propias;
   agregarlo cambiaría la firma para todos los consumidores sin aportar nada (firebird-conventions).
5. **Carpeta `db-scripts/PROC_LISTADO_BONIFICA_CONTABLES/`**: no hay formulario; sigue el precedente de
   `db-scripts/PROC_LIST_RECUPERO_IVA/` (carpeta con el nombre del SP, capability bajo
   `proc_listado_bonifica_contables/`).

## Risks / Trade-offs

- [El consumidor real del reporte, que está fuera de JK3, podría depender de la firma de DESARROLLO] →
  No aplica en la práctica: la firma de DESARROLLO no es la que corre en producción. Se confirma con el
  desarrollador desde dónde se ejecuta el reporte (pregunta abierta).
- [Prod cambia entre la propuesta y la aplicación] → el script 01 registra `CHAR_LENGTH = 8190`; la task
  lo vuelve a verificar antes de aplicar y, si cambió, se regenera el script desde la fuente nueva.
- [Literales con acento ('Nota de crédito', 'Cancelación'…)] → el script está en UTF-8 como los
  precedentes; tras aplicarlo se verifica que el filtro `t.TIPO_COMPROBANTE = 'Nota de crédito'`
  devuelva filas en DESARROLLO.

## Migration Plan

1. Respaldar la versión actual de DESARROLLO (`rollback/apt-bonificaciones-01-sync-prod-rollback.sql`).
2. Aplicar `pendientes/apt-bonificaciones-01-sync-prod.sql` en DESARROLLO y verificar.
3. Respaldar el estado resultante (`rollback/apt-bonificaciones-02-subgrupo-rollback.sql`) y aplicar
   `pendientes/apt-bonificaciones-02-subgrupo.sql`.
4. Rollback: aplicar el respaldo correspondiente en orden inverso.

## Open Questions

- ¿Desde dónde se ejecuta el Reporte de Bonificaciones (sistema de escritorio, exportación, otro)? No
  cambia el SP, pero define dónde tiene que aparecer la columna nueva para el usuario.

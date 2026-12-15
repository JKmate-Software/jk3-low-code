# Design

## Context

`consultaDeParcelas` (`111161051`) llena `GRILLA_PARCELAS` desde `BTN_BUSCAR_CLICK`. Para DUTEPIC
(precompilador `PRJ_TEPIC`, no `PRJ_SANTA_ROSA`) usa el webservice `listarConsultaParcela`
(`SELECT * FROM LIST_CONSULTA_PARCELAS(...)`) y `FuncionesGrillas.llenarGrilla`, que mapea cada
columna por `CAMPO`. La grilla tiene 13+ columnas, todas INPUT TEXT (`COD_TIPO_CONTROL` 1).

El costo vive en `COSTOS_PARCELAS` (`COD_PARCELA`, `FECHA_DESDE`, `COSTO NUMERIC(18,3)`,
`OBRA_FINALIZADA`), con índice único `UK_COSTOS_PARCELAS (COD_PARCELA, FECHA_DESDE)`.
`PROC_GET_COSTOS_PARCELAS` (formulario `costos_parcelas`) toma como vigente la fila de mayor
`FECHA_DESDE` por parcela. `LIST_CONSULTA_PARCELAS` en la base de Tepic tiene el mismo largo de
fuente que en DESARROLLO (4729), sin variante propia.

## Goals / Non-Goals

**Goals:**
- Resolver el costo en el procedure (BD-01: la lógica va en la base), sin tocar el JS.

**Non-Goals:**
- Unificar `LIST_CONSULTA_PARCELAS` con `listarConsultaParcelaAse` (rama `PRJ_SANTA_ROSA`).
- Reparar la búsqueda por inhumado (`CONTROL_FORM_112332120` → webservice
  `LIST_CONSULTA_PARCELAS_INHUM`, inexistente).

## Decisions

1. **Campos nuevos al final de `RETURNS`** (`COSTO_PARCELA NUMERIC(18,3)`,
   `FECHA_DESDE_COSTO DATE`), con nombres que no chocan con los existentes. Agregar al final y sin
   tocar parámetros es el cambio de menor riesgo para los otros consumidores (BAJO).
   Alternativa descartada: un webservice aparte por parcela o un segundo llamado desde JS y merge
   en el cliente — más llamadas y lógica en el JS.
2. **Criterio "vigente" = mayor `FECHA_DESDE`**, igual que `PROC_GET_COSTOS_PARCELAS`, para que la
   consulta coincida con lo que el usuario ve en `costos_parcelas`. No se filtra por
   `FECHA_DESDE <= CURRENT_DATE`: si se carga un costo con fecha futura, ambos formularios muestran
   el mismo valor. El índice único garantiza una sola fila por fecha, así que `FIRST 1 ... ORDER BY
   FECHA_DESDE DESC` es determinístico y usa el índice.
3. **Lectura dentro del `IF (:EXISTE = 1)`**, justo antes del `SUSPEND`, inicializando ambas
   variables en `NULL` por iteración (si no, una parcela sin costo heredaría el de la anterior).
4. **Columnas de grilla** con `agregar_columna_grilla`, INPUT TEXT (1), `EDITABLE` 0, `GRABAR` 0,
   `RESPONSIVE` `col-md-4` como las existentes. "Costo parcela" con `CLASE` `jk_Numero` (GRID-02:
   importes en grilla con `jk_Numero`, nunca `jk_Moneda`). "Costo desde" sin clase, igual que
   `FECHA_PEDIDO`.
5. **Sin cambios de JS ni de dependencias**: el `SELECT *` del webservice ya trae los campos nuevos.

## Risks / Trade-offs

- [Una lectura extra por parcela en un listado de ~30.000 filas sin filtros] → es una búsqueda por
  índice único; el procedure ya hace 4-6 lecturas similares por fila. Verificar el tiempo de una
  búsqueda sin filtros antes/después.
- [En `PRJ_SANTA_ROSA` las columnas nuevas quedan vacías] → fuera de alcance; si otro cliente lo
  pide, se extiende `listarConsultaParcelaAse`.
- ["Costo desde" se muestra en formato ISO (`2024-01-01T00:00:00`)] → aceptado por el desarrollador
  (2026-10-29) para no sumar JS; si se pide dd/mm/aaaa, se agrega un `ONPINTARCELDA` en
  `GRILLA_PARCELAS` con `moment(valor).format('DD/MM/YYYY')`, como `GRILLACREDITOS`.
- [El procedure en cada cliente se actualiza con el deploy normal] → el script de DESARROLLO no se
  corre en clientes; la versión de Tepic hoy es igual a la de DESARROLLO.

## Migration Plan

Rollback: re-ejecutar `db-scripts/consultaDeParcelas/rollback/alterar-list-consulta-parcelas-costo-rollback.sql`
y eliminar las dos columnas con `eliminar_columna_grilla`.

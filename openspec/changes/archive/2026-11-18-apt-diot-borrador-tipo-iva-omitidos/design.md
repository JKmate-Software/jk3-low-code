# Design

## Context

`PROC_EXPORTAR_DIOT_BORRADOR` arma `TIPO_IVA` por renglón en tres pasos: cuenta de traslado de la fila de
alícuota, corrección por asiento y, si el renglón no tiene IVA, 'IVA TASA 0%' / 'EXENTO'. No mira
`ARTICULOS.OMITIR_EN_DIOT`; quien lo mira es `PROC_EXPORTAR_DIOT`, que descarta esos renglones antes de
agrupar (change archivado `apt-diot-omitir-articulos`).

La versión vigente en tepic-prod (19105 caracteres, encabezado "2026-11-17 -
apt-tarea-6831-diot-comprobante-construccion") es igual a
`db-scripts/exportar_diot/aplicados/20261118-03-proc_exportar_diot_borrador_no_computable.sql`; se cotejó
contra `RDB$PROCEDURE_SOURCE` el 2026-11-18.

Artículos con `OMITIR_EN_DIOT = 1` en tepic-prod: `COMB-0003`, `IMP-0006`, `IMP-0009`, `ND-0004`, `ND-0005`.

## Goals / Non-Goals

**Goals:**
- `TIPO_IVA` NULL en los renglones de artículos omitidos, en las dos ramas que tienen artículo.

**Non-Goals:**
- Sacar los renglones omitidos del borrador ni tocar sus importes.
- Agregar una salida `OMITIR_EN_DIOT` al borrador (firma fija).
- Cambiar `PROC_EXPORTAR_DIOT`.

## Decisions

**D1. Se aplica directo en tepic-prod (excepción DIOT acordada).**
- El script se aplica con `firebird-clientes` (`base: "tepic-prod"`), con el ok puntual del desarrollador,
  y pasa a `aplicados/` con `Base: tepic-prod | Modo: firebird-clientes`. No pasa por DESARROLLO; la
  subida al repositorio de migraciones la hace el desarrollador al terminar los cambios de DIOT.

**D2. Se lee `A.OMITIR_EN_DIOT` en el mismo `SELECT` de cada rama y se anula `TIPO_IVA` al final.**
- Variable nueva `V_OMITIR_EN_DIOT`, cargada desde el `LEFT JOIN ARTICULOS A` que ya existe (sin join ni
  consulta extra). En la rama de crédito va en el `FOR SELECT` interno de renglones.
- Después del bloque "Renglón sin IVA" y antes de `PORC_IVA`: `IF (:V_OMITIR_EN_DIOT = 1) THEN TIPO_IVA = NULL;`.
  Ir al final evita tocar los tres pasos existentes y deja la regla en un solo lugar por rama.
- "Vacío" = NULL (no ''), igual que hoy en los renglones sin tipo: así el exportador muestra la celda vacía
  y cualquier comparación existente (`IS DISTINCT FROM`) se comporta igual.
- `PRV_ACT_CTAS_PROV_ALI` se sigue ejecutando también para estos renglones: no se cambia ese efecto.
- Alternativa descartada: saltear la búsqueda de cuenta de traslado para omitidos. Ahorra poco y mezcla la
  regla con la lógica existente.

**D3. Comisiones bancarias sin cambios.**
- La tercera rama no tiene artículo (`ARTICULO` NULL), así que no aplica.

## Risks / Trade-offs

- [`PROC_EXPORTAR_DIOT` usa `TIPO_IVA` para separar el IVA no identificado] → Ya excluye los renglones
  omitidos antes del `GROUP BY`; task 2.2 compara su salida antes/después.
- [Divergencia tepic-prod ↔ DESARROLLO] → Esperable durante la excepción DIOT (D1).
- [Sin `JKMT_DONDE_SE_USA` en tepic-prod] → Consumidores relevados por `RDB$DEPENDENCIES` y por el uso
  conocido en `abm/exportador_excel`; la firma no cambia.

## Migration Plan

1. Verificar que la versión vigente sigue igual al rollback (task 1.1).
2. Aplicar `pendientes/01-...` en tepic-prod y verificar (grupo 2).
3. Rollback: aplicar `rollback/tepic-prod-01-proc_exportar_diot_borrador_tipo_iva_omitidos-rollback.sql`.

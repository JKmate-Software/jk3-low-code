# Design

## Context

`PROC_EXPORTAR_DIOT` agrupa por proveedor los renglones de `PROC_EXPORTAR_DIOT_BORRADOR`, y el borrador
ya devuelve el código de artículo en la columna `ARTICULO`. Los artículos de IEPS (`COMB-0003`,
`IMP-0009`) tienen IVA 0, así que hoy suman a la base sin IVA del proveedor y terminan en la columna 50
(exento), o en la 52 si el proveedor es no objeto de IVA. Los 7 proveedores afectados en octubre de
2026 liquidan IVA, así que en ese mes solo cambia la columna 50.

La versión vigente de `PROC_EXPORTAR_DIOT` en tepic-prod es la del change archivado
`ap-diot-tasa-cero-no-objeto` (2026-11-16), igual a
`db-scripts/exportar_diot/aplicados/20261116-04-proc_exportar_diot_no_objeto_por_categoria.sql`.

## Goals / Non-Goals

**Goals:**
- Que el usuario pueda excluir artículos puntuales de la DIOT con un flag por artículo.
- Que el borrador siga mostrando todos los renglones para control.

**Non-Goals:**
- Una UI para marcar el flag: el checkbox del ABM de Artículos va en otro change. Por ahora la marca
  se carga con el script 02.
- Mostrar el flag en la salida del borrador.
- Cambiar `PROC_EXPORTAR_DIOT_BORRADOR`.

## Decisions

**D1. Se aplica directo en tepic-prod (excepción acordada).**
- Los tres scripts se aplican en tepic-prod con `firebird-clientes` (`base: "tepic-prod"`), una
  sentencia por llamada y con el ok puntual del desarrollador sobre el grupo.
- No pasan por DESARROLLO, aunque `db-scripts/README.md` diga que esos scripts no se aplican en bases
  de cliente. El motivo: el desarrollador está iterando las SPs de DIOT y no quiere sumar versiones
  intermedias al sistema de migraciones.
- Al terminar (en unas dos semanas), el desarrollador sube todo al repositorio de migraciones y desde
  ahí se propaga a desarrollo. Este change no ofrece esa subida.
- Al registrar cada script en `aplicados/`, el encabezado dice `Base: tepic-prod | Modo: firebird-clientes`.

**D2. El filtro va solo en `PROC_EXPORTAR_DIOT`, con `NOT EXISTS` sobre `ARTICULOS`.**
- Se agrega
  `AND NOT EXISTS(SELECT 1 FROM ARTICULOS A WHERE A.COD_ARTICULO = B.ARTICULO AND A.OMITIR_EN_DIOT = 1)`
  al `WHERE` del `FOR SELECT` sobre el borrador, antes del `GROUP BY`. Así la exclusión vale para
  todas las columnas (valor de actos, IVA, retenciones, exento, tasa 0, no objeto) sin tocar el
  reparto.
- Los renglones con `ARTICULO` NULL (comisiones) no matchean y siguen entrando.
- `ARTICULO` sale de `A.COD_ARTICULO` en el borrador, que es la PK de `ARTICULOS`: el `NOT EXISTS` va
  por índice.
- Alternativa descartada: filtrar en el borrador. Sacaría los renglones del control del usuario, que es
  justamente lo que se quiere conservar.

**D3. Flag en `ARTICULOS` y no una lista fija en la SP.**
- Ya hay dos artículos y puede haber más. El flag deja la decisión en manos del operador (vía el ABM
  del change siguiente) sin volver a tocar la SP.
- Se usa el dominio `T_BOOLEAN_NULL`, que ya existe en tepic-prod: NULL equivale a "se informa", así
  que no hace falta default ni backfill.

**D4. La exclusión es por renglón, no por factura.**
- Un renglón omitido no suma en ningún lado.
- Si todos los renglones de un proveedor en el período quedan omitidos, el proveedor no sale (lo
  confirmó el desarrollador). Hoy no hay facturas compuestas solo por artículos omitidos.

## Risks / Trade-offs

- **Divergencia temporal tepic-prod ↔ DESARROLLO** en `ARTICULOS` y `PROC_EXPORTAR_DIOT`, hasta que el
  desarrollador suba los cambios al repositorio de migraciones. Mientras tanto, una migración de
  `PROC_EXPORTAR_DIOT` que venga de dev pisaría el filtro. Mitigación: el desarrollador concentra los
  cambios de DIOT en tepic-prod durante esta ventana.
- **Sin `JKMT_DONDE_SE_USA`** (no existe en ninguna de las dos bases): los consumidores salen de
  `RDB$DEPENDENCIES`, que no ve los webservices ni los formularios. Como la firma no cambia, el riesgo
  es solo de importes (MEDIO).
- **Rollback**: si se revierte el script 03, el `DROP` de la columna tiene que ir después, porque
  `PROC_EXPORTAR_DIOT` depende de ella.

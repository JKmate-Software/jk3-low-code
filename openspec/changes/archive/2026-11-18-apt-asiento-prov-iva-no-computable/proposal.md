# Proposal

## Why

En tepic-prod, el asiento del comprobante de proveedor 0-0000-00009999 (tipo "Factura Gastos No
Deducible", modelo 88) asentó cada artículo por su `TOTAL`: el IVA no deducible quedó sumado al gasto,
como se busca, pero la retención (ISR RESICO -2,5) también quedó adentro del gasto en lugar de ir a su
cuenta. Ninguna macro de `GENERAR_ASIENTO_PROV` asienta "neto + IVA" por renglón dejando las
retenciones aparte, y resolverlo con configuración (`COD_CUENTA_IVA_ARTICULO` o reglas condicionales por
artículo) afectaba también a las facturas deducibles del modelo 71 o exigía miles de filas a mantener.

## What Changes

- `GENERAR_ASIENTO_PROV` lee `TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE` del tipo del comprobante. Con la
  marca en 1:
  - `CP_DARTNET` y `CP_DCONNET` suman al importe de cada renglón (neto + no gravado + exento) el IVA de
    ese renglón (`DET_COMPROBANTES_PROV_ALICUOTAS` con `ES_IVA = 1` y el mismo `ORDEN_DETALLE`).
  - `CP_DARTIMP`, `CP_DCONIMP` y `CP_DETIMPU` omiten las alícuotas `ES_IVA = 1` que pertenecen a un
    renglón del detalle; las retenciones y percepciones (`ES_IVA = 0`) se siguen asentando en renglones
    aparte.
  - Sin la marca (todos los tipos hoy, en todas las bases) el asiento no cambia.
- `GENERAR_ASIENTO_PROV` llama a `PROC_ACT_TERCERO(:COD_ASIENTO_MODULO)` al terminar, como ya hace la
  versión de Plenitud. `PROC_ACT_TERCERO` y las columnas `DET_ASIENTOS_MODULOS.TERCERO` /
  `NRO_DOCUMENTO` los crea el desarrollador a mano en DESARROLLO (copia de Plenitud). `PROC_ACT_TERCERO` se
  adopta a este change y viaja en la migración; las columnas, como prerequisito en tepic-prod.
- `PROC_GET_CUENTA_X_COND_REG_PROV`: misma firma y lógica que en DESARROLLO/tepic (`ORDEN` en 2º lugar);
  solo se le agrega un comentario de encabezado que lo explica, para que quede registrado como modificado
  y viaje en la migración junto con `GENERAR_ASIENTO_PROV`. Plenitud y Honduras tienen la versión de 5
  parámetros, con la que el `GENERAR_ASIENTO_PROV` nuevo no compila.
- Las columnas que los SPs necesitan y falten en un cliente (`ALICUOTAS.RESUELVE_CONDICIONAL` en Plenitud
  y Honduras, las de tercero en tepic-prod) se agregan como prerequisitos del sistema de migraciones
  (`SPDB_EJECUTAR_PREREQUISITO`), no con scripts del change.

## Capabilities

### New Capabilities
- `comprobantes_proveedores/asiento-iva-no-computable`: cómo se asienta el IVA de los comprobantes de
  proveedores de tipos con IVA no computable (sumado al gasto de cada renglón, retenciones aparte).

### Modified Capabilities
<!-- ninguna -->

## Impact

- **Código / formularios**: sin cambios de formularios ni eventos. El asiento lo generan los procesos que
  ya llaman a `GENERAR_ASIENTO_PROV` (carga de comprobantes de proveedores, generador de asientos de
  compras, masivos).
- **Tools MCP de estructura**: ninguna.
- **Base de datos** (scripts en `db-scripts/comprobantes_proveedores/`):
  - `PROC_ACT_TERCERO`: creado a mano, adoptado al change (la migración lo pasa a `CREATE OR ALTER`).
  - Columnas faltantes en clientes: prerequisitos al migrar (`design.md`, D5).
  - `PROC_GET_CUENTA_X_COND_REG_PROV`: `CREATE OR ALTER`, solo comentario de encabezado.
  - `GENERAR_ASIENTO_PROV`: `CREATE OR ALTER`, misma firma.
- **Consumidores** (`JKMT_DONDE_SE_USA` + `RDB$DEPENDENCIES` en DESARROLLO):
  - `PROC_GET_CUENTA_X_COND_REG_PROV` (sin cambio de firma ni de lógica en DESARROLLO): solo
    `GENERAR_ASIENTO_PROV`. `JKMT_DONDE_SE_USA` no devuelve webservices ni formularios. En los clientes
    con la versión de 5 parámetros sí cambia la firma: ver `design.md`, D4.
  - `GENERAR_ASIENTO_PROV` (riesgo MEDIO, solo lógica interna): `GENERAR_ASIENTO_PROV_AGRUPADO` (webservice
    homónimo usado por `abm/ordenescompra`), `PROC_GENERAR_ASIENTOS_MASIVOS`,
    `PROC_GENERAR_ASIENTOS_MASIVOS1`, `PROC_GEN_ASIENTOSCOMPRAS_MASIVO`, `PROC_GEN_ASNTSCMPS_MASS_CAM`,
    `PROC_GEN_ORDEN_COMPRAS_MAS`, `PROC_GEN_ORDEN_COMPRAS_MAS2`. Sin tipos con la marca, su resultado no
    cambia.
- **Otros usos de `IVA_NO_COMPUTABLE`**: al tildarlo en un tipo, ese tipo también queda fuera del traslado
  de IVA de compras (`traslados_iva_compras`) y la DIOT pendiente lo informa en `P_COL_16`/`P_COL_38`
  (`db-scripts/exportar_diot/pendientes/04-...`).
- **Configuración en tepic-prod** (después de migrar, fuera de `db-scripts/`): tildar la marca en los
  tipos 10731, 10939 y 10940, pasarlos al modelo 71 y borrar el modelo 88 (ver `design.md`).
- **Dependencias nuevas en `dependencias.json`**: ninguna.

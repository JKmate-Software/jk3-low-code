**Tarea JKmate:** #6606 -- Pesificar reparto por catalogo y propagar moneda en conversion llamada-servicio

## Why

Desde `fl-pesificar-cobertura-convenio-entidad` (archivado 2026-11-03), una cobertura puede tener
`COBERTURA.COD_MONEDA`. Con eso, `COBERTURAS_ARTICULOS_FACTURAR.MONTO` queda en esa moneda (ej. UF),
pero `DESCUENTO` sigue en moneda local.

`LIST_COBERTURA_ART_A_FACTURAR` arma las líneas de la factura de una cobertura de entidad. Cuando la
cobertura tiene varios artículos configurados, reparte el monto cubierto entre ellos en proporción a
`CF.MONTO - CF.DESCUENTO`. Esa resta mezcla UF con pesos. Con moneda, más de un artículo y algún
descuento, las líneas salen mal repartidas: un artículo puede desaparecer y otro superar el total
cubierto.

## What Changes

- `LIST_COBERTURA_ART_A_FACTURAR`, solo en la rama "detalle por cobertura" con varios artículos
  (`CASO` `1W`): el peso de cada artículo pasa a calcularse en moneda local,
  `(CF.MONTO * cotización) - CF.DESCUENTO`, tanto en `SUMA_DETALLE` como en `MONTO_DETALLE`.
  - La cotización es la vigente hoy (`DATOS_MONEDA`) de `COBERTURA.COD_MONEDA`.
  - Si la cobertura no tiene moneda o tiene la local, el cálculo queda igual que hoy.
  - No cambia la firma ni los campos de salida.
- Fuera de alcance:
  - **Propagar `COD_MONEDA`/`COTIZACION` en `PROC_LLAMADA_A_SERVICIO_SEP`** (objetivo 2 de la tarea).
    Esas columnas de `SERVICIO_SEPELIO_ENTIDADES` son solo traza:
    - ningún SP las lee;
    - `PROC_RECOTIZAR_ART_COBERTURA` recalcula `MONTO_CUBRE` al facturar sin actualizar `COTIZACION`;
    - el reparto no las necesita.

    Se descarta para no tocar un procedure crítico sin beneficio funcional. Decisión del desarrollador,
    2026-12-09.
  - El caso de un solo artículo (`CASO` `1Q`), que ya usa `SEPENT_MONTO_CUBRE` directo.
  - La rama por artículos del servicio (`CASO` `2E`) y la de agregados de entidad (`CASO` `3`).
  - `PROC_INSERT_COBERTURA_X_CODIGO`, `PROC_INS_COB_LLAMADA_COMPL` y `PROC_RECOTIZAR_ART_COBERTURA`.
  - Clientes con `COBSINART=1`.

## Capabilities

### New Capabilities
- `facturacion_serv_sepelio/reparto-cobertura-entre-articulos`: cómo se reparte el monto cubierto de
  una cobertura de entidad entre los artículos configurados en `COBERTURAS_ARTICULOS_FACTURAR` al
  facturarla.

### Modified Capabilities
- Ninguna.

## Impact

**Código/formularios afectados** (sin cambios de estructura ni de JS):
- `JK3-ADA/Forms/1000110353-facturacion_serv_sepelio/`: consume `LIST_COBERTURA_ART_A_FACTURAR` a
  través de `PROC_CREAR_FACT_DE_COBERTURA` y `PROC_VALIDAR_FACT_DE_COBERTURA`. No está montado en esta
  instancia, y no hace falta tomarlo porque no se toca.

**Tools MCP para el cambio estructural**: ninguna.

**Cambios de BD** (script en `db-scripts/`, se aplica con confirmación explícita del desarrollador):
- `CREATE OR ALTER PROCEDURE LIST_COBERTURA_ART_A_FACTURAR`:
  `db-scripts/facturacion_serv_sepelio/pendientes/list-cobertura-art-a-facturar-peso-pesificado.sql`.
- Sin cambios de esquema.

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**: ninguna.

**Impacto de modificar un procedure existente** (`JKMT_DONDE_SE_USA`, más `RDB$DEPENDENCIES` para los
consumidores SP):
- `LIST_COBERTURA_ART_A_FACTURAR`: ningún webservice lo llama directo. Lo usan dos SPs:
  - `PROC_CREAR_FACT_DE_COBERTURA`, que llaman los webservices `crearFacturaCoberturaFormFactSepelio`,
    `crearFacturaCoberturaFormFactSepelioART` y `crearFacturaCoberturaFormFactSepelioFuturo` desde
    `abm/facturacion_serv_sepelio`. **Riesgo MEDIO**: cambia solo lógica interna, con la misma firma.
  - `PROC_VALIDAR_FACT_DE_COBERTURA`: `JKMT_DONDE_SE_USA` no le encuentra consumidores JK3.
    **Riesgo MEDIO**, por el mismo motivo.

**Tarea JKmate:** #6885 -- Completar formulario de Artículos con campos nuevos de ARTICULOS (OMITIR_EN_DIOT)

# Proposal

## Why

`ARTICULOS.OMITIR_EN_DIOT` (agregada el 17/11/2026 en tepic-prod por el trabajo DIOT) decide qué
artículos excluye `PROC_EXPORTAR_DIOT`, pero hoy solo se puede cargar por SQL (COMB-0003 e IMP-0009
se marcaron a mano). El usuario necesita marcarlo desde el formulario de Artículos. De paso se
revisaron las demás columnas de `ARTICULOS` sin control: en tepic-prod solo dos tienen datos y lógica
que las lee (`COD_CENTRO_COSTO_EXTERNO` y `COD_CUENTA_DESCUENTO`), y hoy no se pueden ver ni editar.

## What Changes

- Checkbox **Omitir en DIOT** (`OMITIR_EN_DIOT`) en la solapa *Información Contable* del formulario
  `1111111731-articulos`. Depende de que la columna llegue a DESARROLLO con la migración del trabajo
  DIOT (~01/12/2026); hasta entonces esa parte queda bloqueada.
- Desplegable **Centro Costo Externo** (`COD_CENTRO_COSTO_EXTERNO`) en *Información Contable*, junto
  a *Centro Costo* y *Centro Costo Interno*.
- Desplegable **Cuenta Descuento** (`COD_CUENTA_DESCUENTO`) en la sub-solapa *Cuentas Ventas*.
- Las demás columnas candidatas de la tarea (`NO_CONTROLA_STOCK`, `DISTRIBUYE_COSTO`,
  `RECIBO_DISTRIBUCION_COSTO`, `PORCENTAJE_COMISION_2`, `LIQUIDA_JEFE_GRUPO`,
  `REQUIERE_HORA_TRABAJO`, `HORA_DESDE`/`HORA_HASTA`, `X_DEFECTO_TURNO`, `CODIGO_ENTERO`) **no se
  agregan**: en tepic-prod están vacías en los 38.953 artículos y son de otras verticales.

## Capabilities

### New Capabilities
- `articulos/configuracion-contable-impositiva`: campos contables e impositivos del artículo que el
  usuario carga en el formulario y que leen procesos externos al ABM (exportación DIOT, asientos
  por centro de costo, cuenta de descuento).

### Modified Capabilities
<!-- ninguna: las specs existentes de articulos (bienes-uso, condicion-impuesto-alicuotas,
     duplicar-articulo, historial-precios-compras, importe-base-comision) no cambian -->

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1111111731-articulos/` (`abm/articulos`, tabla
  `ARTICULOS`). Los controles nuevos se graban por el binding estándar del ABM (`CAMPO`); no se
  tocan eventos.
- **Tools MCP:** `crear_control` (3 controles), `mover_control` si el orden queda mal,
  `compilar_y_previsualizar`.
- **BD:** sin cambios de esquema en este change. `ARTICULOS.OMITIR_EN_DIOT` la crea el script
  `db-scripts/exportar_diot/aplicados/20261117-01-articulos_omitir_en_diot.sql` (ya aplicado en
  tepic-prod) y llega a DESARROLLO por el repositorio de migraciones; este change no la aplica.
- **Lectores de los campos (sin cambios):** `PROC_EXPORTAR_DIOT` / `PROC_EXPORTAR_DIOT_BORRADOR`
  (`OMITIR_EN_DIOT`), `PROC_SERVICIOS_PROV_SERV` / `PROC_INSERTAR_ARTICULOS`
  (`COD_CENTRO_COSTO_EXTERNO`), `PROC_GET_CUENTA_X_COND_REGLA` (`COD_CUENTA_DESCUENTO`: si el artículo
  la tiene, se usa como cuenta de descuento antes que las reglas condicionales).
- **Dependencias nuevas en `dependencias.json`:** ninguna (los desplegables usan los mismos SPs que
  *Centro Costo* y *Cuenta Venta 3*: `PROC_GET_CENTROS_COSTOS` y `PROC_GET_CUENTAS`).

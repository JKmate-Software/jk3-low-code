**Tarea JKmate:** #6701 -- Equipo de vendedores: ajustar el front del formulario a la estructura de la tabla EQUIPO_VENDEDORES

## Why

El ABM "Equipo de Vendedores JK3" (`abm/EquipoVendedores`, proceso 1008010185) no refleja la estructura
de la tabla `EQUIPO_VENDEDORES` definida en la tarea #6701 (cliente Ramón Oviedo Emprendimientos
Mercantiles S.A.): faltan campos (`LEG`, `COD_CAT_VENDEDORX_DEF`, `CANT_CUOTAS_ADELANTADAS`), la
obligatoriedad de `COD_JEFE_EQUIPO` no coincide con la tabla y hay límites de longitud que no
corresponden (`OBSERVACION` cortada a 80 caracteres siendo un BLOB de texto). Además, en DESARROLLO la
tabla todavía no tiene `COD_CAT_VENDEDORX_DEF` ni `CANT_CUOTAS_ADELANTADAS`, y como el ABM graba
directo sobre `NOMBRE_TABLA` según el `CAMPO` de cada control, no se pueden agregar esos controles sin
antes crear las columnas.

## What Changes

- **BD**: agregar a `EQUIPO_VENDEDORES` las columnas `COD_CAT_VENDEDORX_DEF T_CLAVE_UNICA` y
  `CANT_CUOTAS_ADELANTADAS INTEGER` (nullable), según el DDL de la tarea.
- **Controles nuevos**:
  - `txtleg` "Legajo" (INPUT TEXT, `CAMPO` `LEG`, `LONGITUD` 20, opcional).
  - `ddlcod_cat_vendedor` "Categoría de vendedor por defecto" (SELECT AJAX, `CAMPO`
    `COD_CAT_VENDEDORX_DEF`, `DATASET` sobre `PROC_GET_CAT_VENDEDORES`, opcional).
  - `txtcant_cuotas_adelantadas` "Cant. cuotas adelantadas" (INPUT INT, `CAMPO`
    `CANT_CUOTAS_ADELANTADAS`, opcional).
- **Controles modificados**:
  - `txtnombre` (`DESCRIPCION`): `LONGITUD` 50.
  - `ddlcod_jefe` (`COD_JEFE_EQUIPO`): deja de ser obligatorio (`REQUERIDO` 0).
  - `ddlcod_gerencia`: título "Gerencía" → "Gerencia".
- **Evento `FORM_SCRIPTS`**: se quitan los `maxlength` por JS (`txtnombre` pasa a `LONGITUD` del
  control; `txtobservacion` no tiene límite por ser BLOB de texto).
- Sin cambios: `COD_EQUIPO` (PK, sin control), `ddlcod_sucursal` (obligatorio), `ddlcod_empresa`,
  `txtfecha_baja`, `txtfecha_vigencia` (conserva el título "Fecha Vigencia" por decisión del
  desarrollador), `txtobservacion` (TEXTAREA).

## Capabilities

### New Capabilities
- `EquipoVendedores/abm-equipo-vendedores`: campos, tipos, obligatoriedad, longitudes y lookups del
  ABM de equipos de vendedores, alineados con la tabla `EQUIPO_VENDEDORES`.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1008010185-EquipoVendedores/` (ABM, `NOMBRE_TABLA`
  `EQUIPO_VENDEDORES`); evento `eventos/1008010185-FORM_SCRIPTS.js`.
- **Tools MCP**: `crear_control` (3 controles), `modificar_control` (`txtnombre`, `ddlcod_jefe`,
  `ddlcod_gerencia`), `compilar_y_previsualizar`. El evento `FORM_SCRIPTS` ya existe: se edita su
  `.js`.
- **BD**: `ALTER TABLE EQUIPO_VENDEDORES` (2 columnas nuevas nullable), script en
  `db-scripts/EquipoVendedores/pendientes/equipo-vendedores-cat-y-cuotas.sql`. No modifica SPs,
  webservices, browsers ni reportes existentes (no aplica `JKMT_DONDE_SE_USA`). Columnas nullable: no
  afectan los `INSERT` existentes de otros procesos que escriben en la tabla.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json` (el `DATASET` del SELECT AJAX
  llama al SP directamente, igual que `ddlcod_jefe` con `PROC_GET_VENDEDORES`).
- **Fuera de alcance**: los `DATASET` de `ddlcod_gerencia`, `ddlcod_empresa` y `ddlcod_sucursal` hacen
  `SELECT` directo sobre tablas en vez de un SP (contra CTRL-01/BD-01); se señala pero no se cambia en
  este change.

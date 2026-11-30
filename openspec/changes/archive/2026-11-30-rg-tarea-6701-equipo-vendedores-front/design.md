## Context

`abm/EquipoVendedores` (1008010185) es un ABM genérico: `form.json` tiene `NOMBRE_TABLA`
`EQUIPO_VENDEDORES` y la plataforma inserta/actualiza la tabla según el `CAMPO` de cada control, sin SP
propio de grabación. Todos los controles de datos cuelgan del DIV `CONTROL_FORM_10080901`; hay otros
dos DIV (`10080905`, `10080902`) vacíos. Eventos: `FORM_SCRIPTS` (vacía los selects y fija
`maxlength`) y `FORM_ONAFTERDELETERECORD` (`console.log`).

## Goals / Non-Goals

**Goals:** que el formulario grabe todas las columnas del DDL de la tarea sin errores.

**Non-Goals:** cambiar los `DATASET` con `SELECT` directo de `ddlcod_gerencia`, `ddlcod_empresa` y
`ddlcod_sucursal` a SPs; reorganizar el layout ni usar los DIV vacíos; tocar
`FORM_ONAFTERDELETERECORD`.

## Decisions

1. **ALTER antes que controles.** Al ser ABM genérico, un control con `CAMPO` inexistente rompe el
   alta/modificación. El script de BD se aplica primero; los controles de esas columnas se crean
   después.
2. **Lookup `PROC_GET_CAT_VENDEDORES`, no `PROC_GET_CAT_VEND_ACTIV`.** Las dos devuelven
   `COD_CAT_VENDEDOR`/`CATEGORIA`. La que filtra activas podría dejar sin descripción a un equipo que
   ya tenga asignada una categoría dada de baja. Se usa la de todas, con `DATASET`
   `SELECT COD_CAT_VENDEDOR, CATEGORIA FROM PROC_GET_CAT_VENDEDORES` (mismo patrón que `ddlcod_jefe`
   con `PROC_GET_VENDEDORES`), conforme CTRL-01/BD-01.
3. **`CANT_CUOTAS_ADELANTADAS` como INPUT INT (24) sin `jk_Numero`.** Es una cantidad entera:
   excepción de CTRL-03.
4. **Longitud por `LONGITUD`, no por JS.** `txtnombre` pasa a `LONGITUD` 50 y se quita el
   `maxlength` de `FORM_SCRIPTS`; `txtleg` se crea con `LONGITUD` 20. El `maxlength` 80 de
   `txtobservacion` se quita: 80 es el tamaño de segmento del BLOB, no un máximo. Las líneas se
   comentan con fecha y change, no se borran (convención JK3).
5. **Ubicación.** Los tres controles nuevos van en `CONTROL_FORM_10080901` con `RESPONSIVE`
   `col-md-12`, como el resto: `txtleg` después de `txtnombre`, `ddlcod_cat_vendedor` después de
   `ddlcod_sucursal`, `txtcant_cuotas_adelantadas` antes de `txtobservacion`.
6. **`FORM_SCRIPTS` también vacía `ddlcod_cat_vendedor`** al cargar, igual que los demás SELECT AJAX.

## Risks / Trade-offs

- [El ALTER no tiene atomicidad y otros procesos insertan en `EQUIPO_VENDEDORES`] → columnas nullable
  sin `DEFAULT`, los `INSERT` existentes no cambian.
- [`PROC_GET_CAT_VENDEDORES` lista categorías inactivas] → aceptado (decisión 2).
- [Llevar el cambio al cliente] → el DDL debe subirse a ClienteFlutterMigraciones al archivar
  (`jkmate-archive`).

## Migration Plan

1. Aplicar `db-scripts/EquipoVendedores/pendientes/equipo-vendedores-cat-y-cuotas.sql` en DESARROLLO
   (con ok del desarrollador).
2. Controles y evento; compilar.
3. Rollback: `ALTER TABLE EQUIPO_VENDEDORES DROP COD_CAT_VENDEDORX_DEF, DROP CANT_CUOTAS_ADELANTADAS`
   (en el encabezado del script) y `eliminar_control` de los tres controles nuevos.

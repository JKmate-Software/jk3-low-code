# Design

## Context

Estado actual de `abm/ENTIDADES` (1111111503), visto en `form.json`:

- TABCONTAINER raíz `4516`. Dentro, la solapa `container_sepelios` (100012283, "Adicionales Servicios
  Sepelio") tiene un TABCONTAINER `CONTROL_FORM_100012284` con las pestañas "Formatos Cartas",
  "Gastos" (`CONTROL_FORM_100012286`), "Categoria Descuento" y "Acciones".
- "Gastos" contiene los DATAGRID `CONTROL_FORM_4487` (cod 4486, `ENTIDADES_GASTOS_LUGAR`) y
  `CONTROL_FORM_4489` (cod 4488, `ENTIDADES_GASTOS_MOVILES`, con eventos
  `CONTROL_FORM_4489_ANTESAGREGARFILAFORM`/`_DESPUESAGREGARFILAFORM`).
- `datos_cementerios` (100843556, ORDEN 18) tiene el check `CONTROL_FORM_4451`
  (`ES_CEMENTERIO_PROPIO`, ORDEN 1) y un HTMLBOX de estilos `CONTROL_FORM_100843560` (ORDEN 4) que ya
  define `.col-int`/`.col-select`, las clases de las columnas de esas grillas.
- `configurarFormularioxMacro` (`FORM_SCRIPTS`): la rama `CEMENTERI` muestra `#TAB_datos_cementerios`
  y `#TAB_datos_reg_civil` y oculta `#TAB_container_sepelios`. `#TAB_datos_reg_civil` no existe en el
  formulario. Las demás ramas ya ocultan `datos_reg_civil`; `configurarFormEstandar` no.
- `ENTIDADES_GASTOS_REG_CIVIL`: PK (`COD_ENTIDAD`, `COD_GASTO`, `COD_ENT_REG_CIVIL`), FKs a
  `ENTIDADES` (dos veces) y `GASTOS`. `COD_ENTIDAD` es el cementerio: lo confirma
  `TMP_INSERT_GASREGCIVIL_CEMENTER`, que copia las filas de un cementerio modelo a todos los
  cementerios. `COD_ENT_REG_CIVIL` es la entidad registro civil.
- Las tres tablas están vacías en DESARROLLO.

## Goals / Non-Goals

**Goals:**
- Que las tres grillas de gastos queden accesibles cuando el ABM se abre para cementerios, sin
  duplicar DATAGRID sobre la misma tabla.

**Non-Goals:**
- Corregir el tipo de las columnas numéricas de las grillas que se mueven (PORCENTAJE 22 sin
  `jk_Numero`): solo se señala (ver proposal, Impact).
- Agregar una rama `REG_CIVIL` a `configurarFormularioxMacro` o cambiar qué ven las macros sin rama.
- Cambiar los datasets SQL directos de las columnas existentes (`SELECT ... FROM GASTOS`,
  `... FROM LUGARES_INHUMACIONES`).

## Decisions

1. **Mover, no recrear, las grillas 4487 y 4489** (`mover_control` a los PANEL nuevos). Así se
   conservan columnas, datasets, IDs (`CONTROL_GRID_4486_*`/`4488_*`) y eventos. Se descartó crear
   DATAGRID nuevos porque dejaría dos grillas por tabla en el mismo ABM (doble grabación) y obligaría
   a rehacer los eventos. Lo decidió el desarrollador.
2. **PANEL (11) por grilla**, `col-md-12`, títulos "Gastos según lugar" y "Gastos según móviles",
   dentro de `datos_cementerios`, ubicados después del check (`mover_control` si `crear_control` los
   deja después del HTMLBOX; el HTMLBOX no se ve, así que el orden visible no cambia).
3. **Eliminar la solapa vacía `CONTROL_FORM_100012286`** con `eliminar_control`, una vez que ya no
   tiene hijos. Lo decidió el desarrollador.
4. **Reactivar la solapa existente `datos_reg_civil`** (100843555, TABPANEL inactivo en `4516`, antes
   "Gastos por Registro Civil"), con título "Gastos según registro civil", ubicada inmediatamente
   después de `datos_cementerios`. Como estaba inactiva, no aparecía en `form.json`. Crear otra
   solapa con el mismo ID no aplica el ID (la tool no lo guarda): se probó y se eliminó.
   Quedan inactivos sin tocar los restos de intentos anteriores: grillas 100843557/100843558
   (`datos_cementerios`), 100843559 (`datos_reg_civil`) y la solapa `container_gastos` (4530). Con ese ID, la rama `CEMENTERI`
   ya existente la muestra y las otras ramas ya la ocultan: el único JS a tocar es
   `configurarFormEstandar`. Se descartó un PANEL dentro de `datos_cementerios`: el desarrollador
   pidió una solapa.
5. **Reusar el DATAGRID inactivo 4490** (`CONTROL_FORM_4491`, `TABLA_ASOCIADA`
   `ENTIDADES_GASTOS_REG_CIVIL`, `ACTIVO` 0), que estaba en la solapa "Gastos" de sepelios y no
   figuraba en `form.json` por estar inactivo. Se encontró al implementar. Se mueve a la solapa
   nueva, se activa (`ACTIVO` 1) y se ajustan sus columnas existentes (lo decidió el desarrollador; se
   descartó crear uno nuevo y borrar el 4490 junto con la solapa):
   - `COD_ENTIDAD` (col. 1): queda como está (oculta, `CLAVE_PRIMARIA_ABM` 1).
   - `COD_GASTO`, "Gasto" (col. 2): `DATASET` pasa a
     `SELECT DESCRIPCION, COD_GASTO FROM PROC_GET_GASTOS ORDER BY DESCRIPCION`.
   - `COD_ENT_REG_CIVIL` (col. 3): título "Registro civil" y `DATASET`
     `SELECT NOMBRE, COD_ENTIDAD FROM PROC_GET_ENTIDAD_X_MACRO('REG_CIVIL') ORDER BY NOMBRE` (hoy lista
     todas las entidades).
   - `MONTO` (col. 4): de PORCENTAJE (22) a INPUT TEXT (1) con `CLASE` `jk_Numero` (GRID-02).
   - `POR_REINTEGRO`, `POR_CUENTAYORDEN` (cols. 5 y 6): `REQUERIDO` de 1 a 0, como en las grillas
     4486/4488 (un check requerido obligaba a tildarlo; se vio en la prueba).

   `modificar_columna_grilla` aplica `DATASET` con `PROC_UPD_COL_GRILLA_DATASET_U`, que deja en `NULL`
   los campos de dataset que no se le pasen: `DATASET`, `CAMPO_CLAVE_DATASET`, `CAMPO_DESC_DATASET` y
   `CAMPO_FILTRO` van siempre juntos en la misma llamada. Sin `CAMPO_FILTRO`, el buscador de la
   columna devuelve vacío.

   Los datasets van contra SPs existentes (CTRL-01/BD-01), sin crear SPs nuevos. `CAMPO_FILTRO`
   (`"A"`) se conserva y se verifica que la búsqueda al tipear funcione sobre un SP. Si no funciona,
   se ajusta antes de cerrar la tarea.
6. **JS**: en `configurarFormEstandar` se agrega `$("#TAB_datos_reg_civil").parent().hide();` junto a
   la línea de `#TAB_datos_cementerios`, editando el `.js` existente con el código completo y
   releyéndolo después.

## Risks / Trade-offs

- [Macros sin rama (`REG_CIVIL`, apertura desde `FORM_ONLOADRECORD` sin macro de sesión) ven todas
  las solapas, incluidas las nuevas] → comportamiento previo, fuera de alcance, documentado en el
  proposal.
- [`mover_control` entre contenedores de distinto nivel podría no conservar los eventos de 4488] →
  verificar en `form.json` que `CONTROL_FORM_4489` sigue teniendo `EVENTOS` 2000/2003 después de
  compilar.
- [El DATAGRID nuevo sin evento de alta: `COD_ENTIDAD` lo completa la plataforma por
  `CLAVE_PRIMARIA_ABM`, igual que en las grillas existentes] → se verifica grabando una fila en
  DESARROLLO.
- [`PROC_GET_ENTIDAD_X_MACRO` no filtra entidades dadas de baja] → mismo criterio que el resto de
  los usos del SP; no se cambia.

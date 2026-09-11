**Tarea JKmate:** #5961 -- Ordenar salidas por categoria y responsive vertical - salidasFuneraria

## Why

La pantalla "Salidas de hoy" del formulario `1125813951-salidasFuneraria` (control tipo TV, pensado
para un monitor) mezcla en un mismo listado las salidas de tipo Traslado y de tipo Instalación
ordenadas solo por hora, y su layout (grid de 5 columnas con anchos fijos, paddings y tipografía
grandes) está pensado únicamente para orientación horizontal. Ahora se necesita instalar el mismo
listado en un monitor vertical, donde hoy las columnas se recortan y no entran.

## What Changes

- El procedure `PROC_GET_SALIDAS_FUN_DIA` pasa a ordenar el resultado agrupando primero por
  `TIPO_SALIDA` (Traslado antes que Instalación, orden no alfabético vía `CASE`) y dentro de cada
  grupo por `HORA_SALIDA` ascendente, en vez de ordenar solo por `HORA_SALIDA` (`ORDER BY 1 ASC`
  actual).
- El bloque HTML/CSS del control `CONTROL_FORM_11258207` (`#salidasFunTV`) del formulario agrega un
  media query para orientación vertical/viewport angosto que redefine `--sf-grid-cols`, paddings y
  tamaños de fuente para que las 5 columnas (Hora, Extinto, Vehículo/Empleado, Origen—Destino, Tipo)
  entren completas sin recortarse, sin alterar el layout horizontal/TV existente.
- No cambia el contenido de los datos mostrados (mismas columnas, mismos textos) ni la lógica de
  negocio de qué servicios son Traslado vs Instalación.

## Capabilities

### New Capabilities
- `salidas_funeraria/listado-salidas-dia-agrupado-responsive`: comportamiento de orden (agrupado por
  categoría) y de layout responsive (horizontal/TV y vertical) del listado "Salidas de hoy".

### Modified Capabilities

(ninguna — no existe spec previa para este formulario)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/1125813951-salidasFuneraria/dependencias/webservices/PROC_GET_SALIDAS_FUN_DIA.md`
    → procedure `PROC_GET_SALIDAS_FUN_DIA` (webservice DATASET_SQL homónimo, categoría 1000, sin
    parámetro de token): cambia el `ORDER BY` final (línea 99 del doc de dependencia, hoy
    `ORDER BY 1 ASC`).
  - `JK3-ADA/Forms/1125813951-salidasFuneraria/form.json` / `form.html`: control
    `CONTROL_FORM_11258207` (bloque `<style>#salidasFunTV</style>` + HTML del listado).
  - `JK3-ADA/Forms/1125813951-salidasFuneraria/eventos/1125813951-FORM_SCRIPTS.js`: no requiere
    cambios de lógica (funciones `sfCargarSalidas`/`sfPintarFilas`/`sfArmarFilaVehiculos`/
    `sfBadgeClase` ya consumen el resultado tal cual lo entrega el procedure) — se revisa igual en
    `design.md` por si el nuevo orden requiere algún ajuste menor de pintado.
- **Tools MCP para el cambio estructural**: `modificar_control` sobre `CONTROL_FORM_11258207` para
  actualizar el HTML/CSS del bloque `#salidasFunTV`. No se crean/eliminan controles ni columnas de
  grilla.
- **Cambios de BD**: sí — modificación del `ORDER BY` de `PROC_GET_SALIDAS_FUN_DIA` (procedure
  existente, sin cambio de firma: mismos parámetros de entrada y mismas columnas de salida). Sigue
  el protocolo de `db-scripts/`: script en
  `db-scripts/salidasFuneraria/pendientes/<nombre>.sql`, confirmación explícita del desarrollador y
  recién entonces aplicación (`aplicados/` con prefijo de fecha).
- **Dependencias nuevas a declarar en dependencias.json**: ninguna — `PROC_GET_SALIDAS_FUN_DIA` ya
  está declarado en `dependencias/dependencias.json` de este formulario.

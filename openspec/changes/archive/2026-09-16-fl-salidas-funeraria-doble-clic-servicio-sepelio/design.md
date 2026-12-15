## Context

`abm/salidasFuneraria` y `abm/salidasFunerariaInstalacion` son formularios independientes en el IDE
JK3, cada uno con su propio `FORM_SCRIPTS.js` (no hay módulo JS compartido entre formularios
low-code). Ambos renderizan sus filas a mano sobre `#sfFilas`/`.sf-fila` (patrón "pantalla TV") y
recargan el contenido periódicamente (`setInterval(sfCargarSalidas, ...)`) y al navegar de día
(`#sfNavAnterior`/`#sfNavSiguiente`), por lo que los nodos `.sf-fila` se destruyen y recrean en cada
refresco. Ver proposal.md - Why para la motivación de negocio.

## Goals / Non-Goals

**Goals:**
- Reproducir en ambos formularios, sin alterar su comportamiento actual, la misma lógica de
  navegación a `consulta_serv_sepelio` que ya usa `abm/funeraria_calendario_cierre`
  (`consultarServicio()`), sin tocar ese formulario ni `consulta_serv_sepelio`.

**Non-Goals:**
- No se extrae `consultarServicio()`/`servicioSepelio()` a un módulo JS compartido entre
  formularios — el IDE JK3 no tiene ese mecanismo; se duplica la función en cada
  `FORM_SCRIPTS.js` que la necesita, igual que ya está duplicada implícitamente entre
  `funeraria_calendario_cierre` y las dos pantallas de salidas.
- No se cambia el mecanismo de refresco/polling de ninguna de las dos pantallas.

## Decisions

- **Listener delegado, no delegación por nodo**: el `dblclick` se registra una sola vez sobre
  `#sfFilas` con selector delegado `.sf-fila` (`$("#sfFilas").on("dblclick", ".sf-fila", ...)`),
  igual que ya hacen los listeners existentes de `#sfNavAnterior`/`#sfNavSiguiente`. Alternativa
  descartada: re-bindear el listener dentro de `sfPintarFilas` cada vez que se recrean las filas —
  funciona, pero es más frágil (fácil de olvidar en un refresco futuro) y redundante frente a la
  delegación, que ya cubre el caso de filas recreadas sin más código.
- **`COD_SERVICIO_SEPELIO` como data-attribute, no como columna visible**: se agrega
  `data-cod-servicio-sepelio` al mismo `<div class="sf-fila-grid sf-fila">` que ya lleva
  `data-tipo-salida`/`data-hora-salida`, siguiendo el patrón existente. No se muestra en la UI
  (coincide con "Fuera de alcance" de proposal.md).
- **Reutilizar `Get_Serv_Sep_Fecha` + clave de sesión `FILTRO_SS` tal cual**: se copia la lógica de
  `consultarServicio()` de `funeraria_calendario_cierre` sin modificarla (mismo webservice, mismo
  armado del array de filtros, misma clave de sesión), porque `consulta_serv_sepelio` ya sabe leer
  ese contrato — cambiarlo requeriría tocar `consulta_serv_sepelio`, fuera de alcance.
- **Duplicar el ajuste de columna en ambos SPs por separado**: `PROC_GET_SALIDAS_FUN_DIA` y
  `PROC_GET_SALIDAS_FUN_DIA_INST` son procedures independientes (distinto origen de datos: sala de
  velatorio vs. instalación) — se agrega `COD_SERVICIO_SEPELIO` al `SELECT`/`RETURNS` de cada uno
  por separado, no hay lógica común que factorizar.

## Risks / Trade-offs

- [Duplicar `consultarServicio()`/`servicioSepelio()` en dos `FORM_SCRIPTS.js` más (ya existe una
  copia en `funeraria_calendario_cierre`)] → Si en el futuro cambia el contrato de
  `Get_Serv_Sep_Fecha` o la clave `FILTRO_SS`, hay que actualizar las tres copias. Mitigación: nombrar
  las funciones igual en los tres formularios (`consultarServicio`/`servicioSepelio`) para que un
  `grep` futuro las encuentre todas juntas; no se justifica una abstracción compartida para este
  alcance.
- [Agregar `COD_SERVICIO_SEPELIO` a un SP ya usado en producción] → Riesgo BAJO según
  `JKMT_DONDE_SE_USA` (agregar columna de salida no rompe a los únicos consumidores,
  `abm/salidasFuneraria` y `abm/salidasFunerariaInstalacion` respectivamente), pero igual requiere
  script en `db-scripts/salidas_funeraria/pendientes/` y confirmación del developer antes de
  aplicarse (regla dura del repo).

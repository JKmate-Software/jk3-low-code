**Tarea JKmate:** #6023 -- Doble clic en salidasFuneraria abre consulta_serv_sepelio filtrado

## Why

En las pantallas "TV" de salidas del día (abm/salidasFuneraria y abm/salidasFunerariaInstalacion) el
operador que quiere ver el detalle de un servicio de sepelio no tiene forma de llegar a
abm/consulta_serv_sepelio sin salir de la pantalla y buscarlo a mano. abm/funeraria_calendario_cierre
ya resuelve este mismo problema con un botón que abre consulta_serv_sepelio filtrado por el servicio
de la fila; las pantallas de salidas del día deberían ofrecer el mismo atajo, vía doble clic sobre la
fila, ya que no son grillas JK3 estándar (son HTMLBOX renderizados a mano) y no tienen lugar para un
botón por fila.

## What Changes

- Agregar la columna `COD_SERVICIO_SEPELIO` al SELECT de `PROC_GET_SALIDAS_FUN_DIA` y de
  `PROC_GET_SALIDAS_FUN_DIA_INST`, para que cada fila del resultado incluya el código de servicio de
  sepelio necesario para filtrar `consulta_serv_sepelio`.
- En `abm/salidasFuneraria` (función `sfPintarFilas`, `eventos/1125813951-FORM_SCRIPTS.js`): guardar
  `COD_SERVICIO_SEPELIO` como data-attribute en cada `.sf-fila` y agregar un listener de doble clic
  delegado sobre `#sfFilas` que reutilice la lógica de `consultarServicio()` de
  `abm/funeraria_calendario_cierre` (consultar `Get_Serv_Sep_Fecha`, armar el array de filtros, guardarlo
  en sesión bajo `FILTRO_SS` y recién en el callback de guardado abrir `/abm/consulta_serv_sepelio` en
  una pestaña nueva).
- Mismo tratamiento en `abm/salidasFunerariaInstalacion` (`eventos/1125813954-FORM_SCRIPTS.js`), que
  usa el mismo patrón `#sfFilas`/`.sf-fila` y hoy tampoco expone `COD_SERVICIO_SEPELIO`.
- Linkear el webservice `Get_Serv_Sep_Fecha` a `abm/salidasFuneraria` y a
  `abm/salidasFunerariaInstalacion` (hoy no está declarado en el `dependencias.json` de ninguno de los
  dos).

## Capabilities

### New Capabilities
- `salidas_funeraria/navegacion-doble-clic-servicio-sepelio`: doble clic sobre una fila de la lista de
  salidas del día de abm/salidasFuneraria abre abm/consulta_serv_sepelio filtrado por el servicio de
  sepelio de esa fila.
- `salidas_funeraria_instalacion/navegacion-doble-clic-servicio-sepelio`: mismo comportamiento en
  abm/salidasFunerariaInstalacion.

### Modified Capabilities
(ninguna — no se está modificando el comportamiento observable ya especificado de
`salidas_funeraria/listado-salidas-dia-agrupado-responsive` ni de las demás capabilities existentes de
ese formulario; `COD_SERVICIO_SEPELIO` es un dato interno, nunca visible en la UI)

## Impact

- **Código/formularios afectados**:
  - `JK3-ADA/Forms/1125813951-salidasFuneraria/eventos/1125813951-FORM_SCRIPTS.js` (función
    `sfPintarFilas`, nuevo listener de doble clic delegado sobre `#sfFilas`).
  - `JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion/eventos/1125813954-FORM_SCRIPTS.js` (mismo
    ajuste).
  - Sin cambios en `abm/funeraria_calendario_cierre` (solo se reutiliza su patrón) ni en
    `abm/consulta_serv_sepelio` (se abre con `window.open`, no se edita).
- **Tools MCP para el cambio estructural**: ninguna — el único cambio de estructura de formulario es
  editar código JS de un evento ya existente (`crear_evento_*` no aplica), y linkear un webservice ya
  existente (`linkear_webservice_formulario`, con confirmación previa del developer por tabla, según
  protocolo de dependencias faltantes).
- **Cambios de BD**: sí — `PROC_GET_SALIDAS_FUN_DIA` y `PROC_GET_SALIDAS_FUN_DIA_INST` agregan la
  columna `COD_SERVICIO_SEPELIO` a su `RETURNS`/`SELECT`. Es una modificación de un SP existente
  (agregar campo de resultado): se escribe como script en
  `db-scripts/salidas_funeraria/pendientes/` (ver tasks.md) y espera confirmación explícita del
  developer antes de ejecutarse.
  - Impacto medido con `JKMT_DONDE_SE_USA`: `PROC_GET_SALIDAS_FUN_DIA` solo lo consume
    `abm/salidasFuneraria` (riesgo BAJO — agregar columna de salida, no rompe consumidores
    existentes); `PROC_GET_SALIDAS_FUN_DIA_INST` solo lo consume
    `abm/salidasFunerariaInstalacion` (riesgo BAJO, mismo motivo). No aparecieron otros
    webservices/browsers/reportes/controles consumidores.
- **Dependencias nuevas a declarar en `dependencias.json`**: `Get_Serv_Sep_Fecha` en
  `abm/salidasFuneraria` y en `abm/salidasFunerariaInstalacion`.

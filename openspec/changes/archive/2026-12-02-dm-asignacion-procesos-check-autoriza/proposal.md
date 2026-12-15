**Ticket JKmate:** #75576 -- Error al hacerle una remisión a una OC

## Why

En "Asignacion Procesos a Usuarios" (`abm/asignacion_procesos_usuarios`) el check "Autoriza" (que graba
`ESTACIONES_PROCESO_EJECUTA.AUTORIZA_AUTOMATICO`) no es confiable: al guardar puede quedar marcado en un proceso
distinto del tildado, y al consultar no refleja lo que hay en la base. Durante el ticket #75576 (Plenitud) se marcó
"autoriza automático" a MDAVID en Orden de compra / Medellín y la ficha lo mostró sin tildar al filtrar por el usuario,
aunque en la base estaba en 1. Como la ficha borra y vuelve a grabar según lo que muestra, un guardado sobre una
consulta mal mostrada puede pisar la marca sin que el usuario lo note.

Además, la grilla de procesos pagina de a 10 filas: en plenitud-test los procesos del circuito de compras (Orden Compra
Masiva, Orden de compra, Remisión y Recepción) están en la página 2, y con HPOSADA consultado aparecen sin tildar aunque
están en 1; al guardar, los checks que no están en pantalla se leen como no tildados.

## What Changes

- **Guardar**: el valor de "Autoriza" de cada proceso seleccionado se toma del check de ese mismo proceso (hoy se toma
  por la posición dentro de los seleccionados y puede caer en otro proceso).
- **Consultar**: cada proceso se selecciona una sola vez y su check "Autoriza" aparece tildado solo si todas las
  estaciones consultadas de ese proceso tienen `AUTORIZA_AUTOMATICO = 1` (criterio "todas las sucursales").
- **Aviso**: si un usuario tiene un proceso con "autoriza automático" en algunas de las sucursales consultadas y en
  otras no, al consultar se muestra un único mensaje informativo que lista esos casos (usuario, proceso, sucursales
  marcadas) y advierte que al guardar el check se aplica a todas las sucursales seleccionadas.
- **Todas las filas**: el valor de "Autoriza" de cada proceso se conserva aunque el proceso esté en otra página de la
  grilla o lo oculte el buscador: al consultar se ve tildado al entrar a esa página, y al guardar se graba lo marcado
  aunque no esté visible. La grilla sigue paginada de a 10.
- **Indicador de carga al guardar**: al presionar Guardar se muestra el control "Pantalla de cargando" del formulario
  (tipo 38, ID `spinner`, nuevo) hasta que termina el proceso (las validaciones previas no lo muestran).

Sin cambios en la forma de guardar (sigue borrando según los filtros de arriba y regrabando usuario × sucursal ×
proceso) ni en el modelo de un check por proceso.

## Capabilities

### New Capabilities
- `asignacion_procesos_usuarios`: consulta y asignación de estaciones de proceso a usuarios por sucursal, incluido el
  check "Autoriza" (`AUTORIZA_AUTOMATICO`).

### Modified Capabilities
<!-- Ninguna: no hay spec previo del formulario en openspec/specs/. -->

## Impact

- **Código/formulario**: `JK3-ADA/Forms/1002011568-asignacion_procesos_usuarios/eventos/1002011568-FORM_SCRIPTS.js`
  (evento de formulario `SCRIPT`, ya existente): funciones `ActualizarGrillas`, `SeleccionarItemsEnGrilla` y
  `obtenerDatosSelsGrilla`, y `eventos/1002011568-100201465-GUARDAR_CLICK.js` (click de `GUARDAR`, ya existente). Se
  editan los `.js` de eventos existentes; no se crean eventos.
- **Tools MCP (estructura)**: `crear_control` para el control "Pantalla de cargando" (`COD_TIPO_CONTROL` 38, `ID`
  `spinner`); después `compilar_y_previsualizar` y verificación de `form.json`/`form.html`.
- **BD**: sin cambios de esquema ni de SPs. Usa los webservices existentes `listUsuariosProcesosFormAsigProcUsua`
  (`LIST_USUARIOS_PROCESOS`) e `insertEstProcesoEjecutaFormAsigProcUsua` (`PROC_INSERT_EST_PROCESO_EJECUTA`) sin
  modificarlos.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`.
- **Despliegue**: el mismo código está en plenitud-prod; el cliente Plenitud recibe la corrección en un pase posterior.

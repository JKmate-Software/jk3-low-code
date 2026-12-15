## Context

Ver `proposal.md` - Why. Datos ya disponibles en el cliente: `PROC_GET_MANUALES_USUARIO` (llamado
desde `cargarMisManuales()` en `1125813953-FORM_SCRIPTS.js`) ya devuelve `COD_AYUDA_ASISTIDA_JK3`
por fila (columna #7 del procedure), pero `agruparManualesConModulosYAyudas()` hoy lo descarta:
solo propaga `NOMBRE_AYUDA` y `COMPLETADO` al armar el modelo que consume `armarHtmlAyuda()`.

Investigando el formulario `1119813972-agregarayuda` (`/abm/agregarayuda`, usado hoy por
desarrolladores para armar el contenido de una ayuda asistida) se identificó un modo
"EJECUCION" ya existente en su JS (`ptipo` leído de `RequestJKMT.Query.get("tipo")`): con
`?tipo=EJECUCION&id=<COD_AYUDA_ASISTIDA_JK3>&nombre=<NOMBRE>`, ese formulario oculta los
controles de edición y muestra el listado de pasos (`GRID_STEP`) en modo solo-lectura, donde
cada paso hace `parent.intozz.goToStep(...)` para avanzar un wizard tipo intro.js que vive en la
ventana padre. Esto confirma que `agregarayuda` se carga como iframe lateral
(`frame_auyudaderecha`) junto a la pantalla del proceso ya abierto (`COD_PROCESO_SISTEMA_INICIO`,
que devuelve el webservice `Get_Ayuda_ASIS_xCOD` dado un `COD_AYUDA_ASISTIDA_JK3`).

## Goals / Non-Goals

**Goals:**
- Al hacer click en "Abrir"/"Repasar", reproducir esa misma experiencia (abrir
  `COD_PROCESO_SISTEMA_INICIO` con el wizard `intozz` corriendo y el iframe de pasos en modo
  EJECUCION) para el `COD_AYUDA_ASISTIDA_JK3` de la fila clickeada.
- Documentar el mecanismo encontrado para que las próximas tareas de "Mis Manuales" (filtros,
  marcado de progreso, "Seguí por acá") lo puedan reutilizar sin re-investigar desde cero.

**Non-Goals:**
- No se toca ningún stored procedure ni la estructura de `PROC_GET_MANUALES_USUARIO` -- el dato
  que falta ya está disponible, solo no se propaga en JS.
- No se habilita ningún otro botón fijo del formulario (filtros, "Marcar como leído", tarjeta
  "Seguí por acá").
- No se registra progreso (`PROC_INS_PROGRESO_AYUDA`) como parte de este change -- abrir la
  ayuda no marca nada como completado; eso queda para una tarea posterior.

## Decisions

- **Propagar `COD_AYUDA_ASISTIDA_JK3` hasta el HTML de cada fila** (`agruparManualesConModulosYAyudas`
  y `armarHtmlAyuda`), como atributo `data-cod-ayuda-asistida` en el elemento del texto de
  acción, en vez de mantener un mapa paralelo -- sigue el mismo patrón que `data-manual`/
  `data-ayuda` ya usados en el HTML de esta vista, y evita tener que buscar el dato en la
  respuesta original del webservice al momento del click.
- **Punto exacto de disparo**: el listener de click se ata solo al `<span class="mm-ayuda-accion">`
  (texto "Abrir"/"Repasar"), no a toda `.mm-ayuda-fila` -- consistente con el requirement
  modificado (`specs/mis_manuales/panel-visual-progreso`) y con que el resto de la fila
  explícitamente sigue sin acción.

## Open Questions

- **Mecanismo exacto para disparar la ejecución dado solo un `COD_AYUDA_ASISTIDA_JK3`** (sin
  pasar antes por el combo de selección de `agregarayuda`, que hoy es el único punto de entrada
  visto en código): se identificó el modo `EJECUCION` de `agregarayuda` y su dependencia de
  `parent.intozz` + `frame_auyudaderecha`, pero no se encontró todavía en el código de los
  formularios de este checkout el disparador global (ícono de ayuda de un proceso) que hoy
  inicializa `intozz` y abre ese iframe -- es probablemente código core de la plataforma
  (shell/menú), fuera de `JK3-ADA/Forms/`. Esto no cambia el alcance ni los criterios de
  aceptación (que siguen siendo "el click abre la ayuda asistida real, misma experiencia que
  hoy"), así que se resuelve durante `apply` como primera tarea de investigación (ver
  `tasks.md`), reutilizando lo que se encuentre en vez de reinventar un mecanismo nuevo.

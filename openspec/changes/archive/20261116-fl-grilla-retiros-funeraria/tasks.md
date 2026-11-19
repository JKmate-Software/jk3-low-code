## 1. Base de datos

- [x] 1.1 Escribir el script completo de `PROC_GET_RETIROS_EMPLEADO` (ver design.md - Decisions) en
  `db-scripts/retirosFuneraria/pendientes/20261113-proc-get-retiros-empleado.sql`, con `CREATE OR
  ALTER` y encabezado de SP según `convenciones-jkmate:firebird-conventions` (Nombre/Descripción/
  Última modificación). Objeto nuevo: sin script de rollback necesario (no toca nada existente).
- [x] 1.2 Confirmar con el desarrollador y ejecutar el script en DESARROLLO (flujo de "Seguridad de
  datos" de `CLAUDE.md` / `jkmate-apply`), moviéndolo a `aplicados/` tras ejecutarse.

## 2. Webservice

- [x] 2.1 Crear el webservice sobre `PROC_GET_RETIROS_EMPLEADO` con
  `crear_webservice_desde_procedure` y linkearlo a `abm/retirosFuneraria`
  (`1125813957-retirosFuneraria`). Webservice `PROC_GET_RETIROS_EMPLEADO` (código 1125872), linkeado.

## 3. Formulario — grilla

- [x] 3.1 Crear la grilla principal como SELGRID (`COD_TIPO_CONTROL` 20, GRID-01 de
  `docs/convenciones/preferencias-formularios.md`) con `crear_control`. Control `gridRetirosAsignados`
  (ID 11258288).
- [x] 3.2 Agregar las columnas con `agregar_columna_grilla`, en este orden: botón SERVICIO, Fecha
  hora retiro, Fallecido, Chofer / Acompañante, Lugar retiro.
- [x] 3.3 Confirmar en `skills/esquema-eventos.json` del formulario qué evento de columna de grilla
  corresponde a un click de botón (`relaciones_controles` para `COD_TIPO_CONTROL` 20) antes de
  crear el evento. **Corregido tras probarlo en runtime**: `onPintarCelda` de columna (4000) nunca
  se ejecuta para una grilla — `cFuncionesGrillas.js` (`inicializarData`) busca
  `window[<ID_GRILLA>.toUpperCase() + "_ONPINTARCELDA"]` (por grilla, no por columna), así que el
  botón armado por esa vía nunca se pintaba. Mecanismo real, confirmado contra
  `abm/encuestasConfSerFut` (columna `ACCIONES_HTML`): columna con `EDITABLE: 1`, `MACRO:
  "HTMLBOX"`, `TIPO_CONTROL_HTML: "DIV"` (seteados con `modificar_columna_grilla`, sobreviven a
  `compilar_y_previsualizar`), que hace que el contenedor de la grilla quede con
  `data-EDICION_COMPLETA="1"` automáticamente y renderice el `HTML_CONTROL` de la columna en cada
  fila. El contenido de `HTML_CONTROL` en sí **no se puede setear por MCP** (`modificar_columna_grilla`
  lo acepta pero `compilar_y_previsualizar` lo pisa por un panel vacío, probado con un marcador de
  texto) — lo cargó el desarrollador a mano en el HTMLBOX desde el IDE. El `onPintarCelda` viejo
  quedó inerte (`return valor;`), igual que los stubs sin uso del formulario de referencia.
- [x] 3.4 Pedirle al desarrollador el nombre/ID real del formulario de observaciones del retiro
  (placeholder hasta entonces: `TBD_FORM_OBSERVACIONES_RETIRO`), y con eso crear el evento de click
  del botón SERVICIO (`crear_evento_columna_grilla`) que lo abre pasándole `COD_SERVICIO_SEPELIO`.
  Formulario confirmado: `abm/observacionesRetiroExtinto`, que lee `COD_SERVICIO_SEPELIO` por
  querystring real (no por sesión). `abrirObservacionesRetiro` en `FORM_SCRIPTS` arma
  `/abm/observacionesRetiroExtinto?COD_SERVICIO_SEPELIO=<valor>` con `URLSearchParams` (estilo ya
  usado en `1000110352-consulta_serv_sepelio/eventos/...FORM_SCRIPTS.js:1755-1762`) y abre con
  `window.open(..., "_blank")`, sin pasar por `WebserviceJKMT.Sesion.guardar`. **Firma ajustada en
  3.3** (ver nota de arriba): recibe `objeto` (el botón clickeado, `this`), no el valor directo —
  resuelve la fila con `FuncionesGrillas.obtenerFila("gridRetirosAsignados", idx)`. Recompilado y
  releído en frío el `.js` de `eventos/` tras cada edit.
- [x] 3.5 Crear el evento `onLoad` del formulario (`crear_evento_formulario`) que lee
  `_usuario.COD_EMPLEADO`, invoca el webservice de 2.1 con `WebserviceJKMT.Ejecutar` y llena la
  grilla con `FuncionesGrillas.llenarGrilla`.
- [x] 3.6 `compilar_y_previsualizar` y verificar en frío `form.json`/`form.html` (releer el archivo,
  buscando los IDs puntuales creados) antes de dar la tanda por terminada. Compilación OK; grilla,
  5 columnas y ambos eventos de formulario (`onLoad`, `SCRIPTS`) confirmados en `form.json`/
  `form.html`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Agregar `abm/retirosFuneraria` (`codProcesoSistema` 1125813957) a
  `playwright/formularios.json` para que lo cubra el ritual smoke genérico
  (`playwright/specs/_smoke.spec.js`) — no hace falta spec puntual, el formulario no requiere pasos
  previos (solapas, modales) que el genérico no pueda inferir.
- [x] 4.2 Correr `npm test -- -g "retirosFuneraria"` (toolchain de DESARROLLO, nunca `npm install`
  dentro de `playwright/` — ver `playwright/README.md`) y confirmar que abre sin errores nuevos de
  consola (ignorando el "google is not defined" preexistente de la plantilla compartida). Corrido
  desde el path real de DESARROLLO (`.../jk3-low-code/jk3-low-code`) con `--project=PLENITEST`: el
  formulario abre, la grilla renderiza las 5 columnas esperadas (`Servicio`, `Fecha hora retiro`,
  `Fallecido`, `Chofer / Acompañante`, `Lugar retiro`); el único error de consola es el
  "google is not defined" preexistente. El usuario de test no tiene `_usuario.COD_EMPLEADO`
  (muestra el `BSNotify` de error esperado para ese caso) — no es un control del ritual smoke, se
  confirma con un empleado real en la verificación manual (5.1).

## 5. Verificación manual

- [x] 5.1 Loguearse como un empleado con retiros de extinto asignados en DESARROLLO y confirmar que
  la grilla se puebla sola al abrir el formulario, con las 5 columnas mostrando el dato correcto
  (confirmación del desarrollador, con captura si es posible). Confirmado por el desarrollador
  ("quedó todo ok"), 2026-11-16.
- [x] 5.2 Confirmar que el botón SERVICIO abre el formulario de observaciones con el
  `COD_SERVICIO_SEPELIO` correcto. Confirmado por el desarrollador ("quedó todo ok"), 2026-11-16.

## 6. Ajustes post-implementación (feedback directo del desarrollador, 2026-11-16)

- [x] 6.1 Formatear `Fecha hora retiro` como `DD/MM/YYYY HH:mm` (venía sin formatear). Agregado
  `formatearFechaHoraRetiro` en `FORM_SCRIPTS` (mismo patrón que `formatearFechaCierre` de
  `1125813956-encuestasConfSerFut/eventos/...FORM_SCRIPTS.js`), aplicado sobre `FECHA_HORA_RETIRO`
  en el `.map()` del `onLoad` antes de `FuncionesGrillas.llenarGrilla`.
- [x] 6.2 Ícono del botón SERVICIO: reemplazado el texto "Servicio" por
  `<span class="icon-user-round-check text-primary"></span>` (mismo ícono que
  `abrirServicioSepelio` en `encuestasConfSerFut`), cargado a mano por el desarrollador en el
  HTMLBOX desde el IDE. Confirmado en `form.html` tras recompilar.
- [x] 6.3 Filtrar la grilla a los retiros coordinados para el día actual (no histórico). Reemplaza
  la decisión original de `design.md` ("sin filtrar por fecha"). `PROC_GET_RETIROS_EMPLEADO`
  modificado con `AND S.FECHA_HORA_RETIRO >= CURRENT_DATE AND S.FECHA_HORA_RETIRO < CURRENT_DATE +
  1`. Confirmado con el desarrollador, aplicado en DESARROLLO vía `firebird-desarrollo`
  (`db-scripts/retirosFuneraria/aplicados/20261116-proc-get-retiros-empleado-solo-hoy.sql`),
  respaldo en `db-scripts/retirosFuneraria/rollback/20261116-proc-get-retiros-empleado-rollback.sql`.

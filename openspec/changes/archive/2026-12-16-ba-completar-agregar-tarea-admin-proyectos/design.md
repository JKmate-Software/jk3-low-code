## Context

Ver `proposal.md` - Why. Estado actual relevante (confirmado leyendo `form.json` y
`eventos/1002011598-FORM_SCRIPTS.js` del formulario montado):

- `agregarFilaGrilla(id)` (línea ~295 de `FORM_SCRIPTS.js`) arma el objeto `row` con
  `COD_PROYECTO`, `COD_TAREA`, `COD_ACTIVIDAD`, `MODULO`, `COD_AREA_PROYECTO`,
  `COD_PROCESO_PROYECTO`, `FECHA_INICIO`, `FECHA_FIN`, `PORCENT_AVANCE`, `ENTORNO`,
  `COD_USUARIO_RESPONSABLE_JK`, `COD_USUARIO_RESPONSABLE_EMP` y `SPRINT` — pero nunca
  `COD_SPRINT`, que sí espera la grilla para la columna SPRINT si se convierte a SELECTDATASET.
- Columnas MODULO (`CONTROL_GRID_100201966_1`) y SPRINT (`CONTROL_GRID_100201966_10`):
  `COD_TIPO_CONTROL` 6 (STATIC), sin `DATASET`. El resto de columnas de catálogo de la misma
  grilla (Area `_16`, Proceso `_3`, Tarea `_4`, Actividad `_5`, Usuario Resp JK `_8`/EMP `_9`) ya
  son `COD_TIPO_CONTROL` 17 (SELECTDATASET) con `DATASET` propio y `CAMPO_FILTRO: "A"` — ninguna
  filtra por proyecto, son catálogos globales con autocompletado.
- ENTORNO (`CONTROL_GRID_100201966_7`) ya es SELECTDATASET sobre
  `select * from PROC_GET_DOMINIO('ENTORNOS_PROCESOS')` (clave/desc `CADENA`). Funciona para filas
  cargadas desde `getTareasXProyectosFormAdminProy` (que arma `"CADENA;CADENA"` en
  `llenarGrillaTareas`), pero `agregarFilaGrilla` le asigna `";"` (vacío) a la fila nueva.
- FECHA_INICIO (`CONTROL_GRID_100201966_14`) y FECHA_FIN (`_15`) son `COD_TIPO_CONTROL` 18
  (INPUT DATE, legacy). La convención vigente del IDE (`jk3-javascript-conventions`) es usar
  `COD_TIPO_CONTROL` 27 (INPUT DATE2, picker moderno) para cualquier campo de fecha nuevo o
  corregido - el warning `Requested unknown parameter 'COL_100201966_14'` apunta justo a esta
  columna.
- El origen de la ambigüedad de "dos funciones de alta" no está resuelto: no se encontró en
  `form.json` ninguna propiedad de `GRILLA_TAREAS` (`COD_PROCESO_SISTEMA_CONTROL` 100201966,
  `COD_TIPO_CONTROL` 20 SELGRID) que habilite/deshabilite el botón nativo de alta del framework
  (`FuncionesGrillas.agregarFilaGrilla`) — es un comportamiento por defecto del framework para
  grillas editables (`GRABAR: 1` en las columnas), no una opción declarada.

## Goals / Non-Goals

**Goals:**
- Que la fila nueva de `GRILLA_TAREAS` no dispare warnings de DataTables.
- Que MODULO y SPRINT sean editables por selección, consistente con el resto de columnas de
  catálogo de la misma grilla.
- Que ENTORNO funcione también en una fila recién agregada.
- Dejar una sola función de alta vigente.

**Non-Goals:**
- No se toca `PROC_GET_TAREAS_ACTIV_X_PRJ` ni ningún otro SP: fuera de alcance según
  `proposal.md`. (Se deja constancia en Risks de que este SP no selecciona `SPRINT` en su cuerpo
  pese a declararlo en `RETURNS` — columna de catálogo sale siempre vacía al cargar; es un bug
  aparte, no de esta tarea.)
- No se migran FECHA_INICIO/FECHA_FIN de otras grillas del formulario (GRILLA_SPRINT, etc.), solo
  las de `GRILLA_TAREAS` si la migración a tipo 27 resuelve el warning.
- No se decide el "para qué" de negocio de cada columna más allá de lo que ya describe el
  formulario; esto es una corrección de UI/UX de grilla, no un cambio de reglas de negocio.

## Decisions

1. **MODULO y SPRINT → SELECTDATASET (tipo 17)**, mismo patrón que Area/Proceso/Tarea/Actividad de
   la misma grilla: `CAMPO_FILTRO: "A"`, sin filtro por proyecto (catálogo completo con
   autocompletado al tipear), `GRABAR: 1`.
   - MODULO: `DATASET = "SELECT M.NOMBRE_MODULO, M.COD_MODULO FROM MODULOS_MODELOS M ORDER BY M.NOMBRE_MODULO"`,
     `CAMPO_CLAVE_DATASET = COD_MODULO`, `CAMPO_DESC_DATASET = NOMBRE_MODULO`. Tabla confirmada
     por el subquery de `PROC_GET_TAREAS_ACTIV_X_PRJ` (`MODULOS_MODELOS`).
   - SPRINT: `DATASET = "SELECT P.DESCRIPCION, P.COD_SPRINT FROM PROYECTOS_SPRINTS P ORDER BY P.DESCRIPCION"`,
     `CAMPO_CLAVE_DATASET = COD_SPRINT`, `CAMPO_DESC_DATASET = DESCRIPCION`. Mismas tabla/campos que
     usa `PROC_GET_SPRINT_X_PROYECTO` (dependencia `getSprintXProyectoFormAdminProy`), sin el
     filtro por proyecto (no corresponde a nivel columna de grilla, igual que el resto de catálogos
     de esta grilla).
   - Alternativa descartada: filtrar SPRINT por el proyecto seleccionado en el formulario. Se
     descarta porque ninguna otra columna de catálogo de esta grilla lo hace y agregaría una
     dependencia cruzada (columna de grilla necesitando un valor de otro control) que el mecanismo
     de `DATASET` estático no soporta sin una columna dependiente — fuera del alcance acotado.

2. **`agregarFilaGrilla(id)` completa el objeto `row` con todos los campos que las columnas
   SELECTDATASET necesitan**, en el formato `"codigo;descripcion"` que ya usa el resto del código
   (`llenarGrillaTareas`, `agregarFilaSubGrilla`): agrega `row.COD_SPRINT = ";"` (vacío, editable
   luego) y corrige `row.ENTORNO` para que, igual que las demás columnas de catálogo nuevas, quede
   en un estado que el selector pueda abrir y completar (confirmar en implementación si alcanza con
   `";"` una vez el resto de columnas ya sea SELECTDATASET, o si hace falta otro ajuste puntual del
   framework para filas agregadas inline).

3. **FECHA_INICIO y FECHA_FIN → `COD_TIPO_CONTROL` 27 (INPUT DATE2)**, siguiendo la convención
   vigente del IDE para cualquier control de fecha corregido. Es la hipótesis principal para el
   warning de DataTables sobre `COL_100201966_14`, porque es la única columna de la grilla con un
   macro de fecha legacy (tipo 18) en vez del vigente (tipo 27); si el warning persiste tras el
   cambio de tipo, corresponde investigar más a fondo cómo `FuncionesGrillas.agregarFilaInline`
   arma el `data` de esa celda antes de intentar otro fix.

4. **Una sola función de alta vigente: la global `agregarFilaGrilla(id)` de `FORM_SCRIPTS.js`**, que
   pasa por `BrowserDependencias` (obliga a elegir una tarea/actividad real del catálogo). Se
   descarta el alta nativa del framework porque permite agregar una fila vacía sin pasar por el
   browser, lo que dejaría tareas-actividades sin asociar a un catálogo válido. Implementación:
   buscar en runtime (form compilado) o con el equipo de framework si existe una propiedad de grilla
   para ocultar el botón nativo de alta; si no existe, ocultarlo vía CSS/JS acotado al ID
   `GRILLA_TAREAS` en el mismo evento `FORM_SCRIPTS.js`.

## Risks / Trade-offs

- [Cambiar FECHA_INICIO/FECHA_FIN a tipo 27 no es la causa real del warning] → **Confirmado en
  implementación**: se probó el cambio de `COD_TIPO_CONTROL` 18 → 27 sobre `CONTROL_GRID_100201966_14`
  y `_15`, y se verificó en `form.html` (tras `compilar_y_previsualizar`) que el compilador NO genera
  un template distinto para una columna de grilla tipo 27 — el `HTML_CONTROL` compilado quedó
  idéntico, con `"MACRO":"DATE"` igual que con tipo 18 (no existe, en ningún formulario montado en
  esta instancia, un precedente de columna de grilla con tipo 27 que confirme un macro DATE2
  distinto para `DATAGRID`/`SELGRID`). El warning de DataTables y el bug de texto sin escapar
  (`&comilla;&comilla;` visible en el editor inline de la celda Fecha Fin, confirmado por captura del
  desarrollador) son un problema preexistente de cómo `FuncionesGrillas.agregarFilaInline`/DataTables
  arma el HTML de esa celda (el template de `MACRO:"DATE"` incluye un `<div>` anidado + `<script>`
  para el botón de calendario, y el framework no sustituye `&comilla;` por comillas reales al
  insertarlo inline) — es un bug del framework (fuera de este repo), no de la configuración de la
  columna. **Se revirtió el tipo a 18** (valor original) porque el cambio no tenía efecto real y
  mantenerlo en 27 sería engañoso. Queda fuera de alcance de este change arreglar el bug de
  templating del framework.
- [No existe una propiedad de grilla para ocultar el botón nativo de alta] → Documentar la
  limitación y resolver con un ocultamiento acotado por CSS/JS en el evento del formulario, dejando
  comentario con fecha y autor según convención del repo.
- [`PROC_GET_TAREAS_ACTIV_X_PRJ` nunca selecciona SPRINT pese a declararlo en `RETURNS`] → Fuera de
  alcance (ver Non-Goals); mencionarlo en el comentario técnico de la tarea para que quede
  registrado, sin tocar el SP en este change.

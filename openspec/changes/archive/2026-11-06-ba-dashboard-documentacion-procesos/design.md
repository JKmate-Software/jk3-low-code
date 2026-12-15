## Context

`abm/dashboardDocumentacionProcesos` existe pero está vacío (ver `proposal.md` - Why). Hay dos
formularios ya implementados que sirven como referencia visual exacta y no se modifican en este
change: `dashboardDesarrollo` (stat cards) y `misTicketsInterno` (toggle de vistas + grilla con borde
de color por prioridad). El único dato real de este change es la grilla de la vista "Prioridad por
tickets"; todo lo demás queda mockeado (ver `proposal.md` - What Changes).

## Goals / Non-Goals

**Goals:**
- Dejar el formulario maquetado y navegable con sus dos vistas, reutilizando componentes/estilos ya
  existentes en el sistema (sin reimplementarlos).
- Que la única grilla con datos reales (vista "Prioridad por tickets") quede alimentada por un SP y un
  webservice nuevos, con tendencia calculada en el SP.

**Non-Goals:**
- No se diseña el modelo de datos de la vista "Consultar documentación" ni de los stat cards/paneles
  mock — esos procedures quedan para una tarea futura (ver `proposal.md` - Fuera de alcance de la
  tarea JKmate #6664).
- No se resuelve en este change qué constituye "consulta de uso" a nivel de negocio más allá de lo
  que el SP debe devolver ya calculado.

## Decisions

- **Nombre del procedure**: `PROC_GET_PROCESOS_DASHD` (23 caracteres, dentro del límite de 31 de
  Firebird 3). A pedido explícito del desarrollador, se usa el prefijo `PROC_GET_` + sufijo `DASHD`
  (Dashboard Documentación) en vez de `PROC_LIST_` (excepción puntual a `firebird-conventions`,
  acordada como convención propia de esta familia de objetos — misma convención a seguir para el
  resto de procedures/webservices de este formulario). Un único parámetro `P_DUMMY INTEGER` (sin uso
  real, solo para cumplir el requisito de al menos un parámetro de entrada), con el período de 30
  días fijo dentro del SP.
- **Contrato de retorno del procedure**: es un SP invocado directamente por el webservice (app
  externa), así que expone el contrato estándar `RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(500)`
  además del dataset de filas, según `firebird-conventions`.
- **Tendencia calculada en el SP, no en el JS**: ya fijado como criterio de aceptación de la tarea;
  el SP compara el conteo de tickets de los últimos 30 días contra el período de 30 días anterior y
  devuelve un indicador de tendencia (p. ej. `TENDENCIA` con valores `SUBE`/`BAJA`/`IGUAL`), evitando
  lógica de negocio en el frontend.
- **Webservice**: se genera con la tool MCP `crear_webservice_desde_procedure` pasando
  `nombreProcedure: "PROC_GET_PROCESOS_DASHD"` — la tool es idempotente y linkea al formulario en
  la misma llamada (`jk3-javascript-conventions`). El nombre del webservice queda igual al del SP
  (sin prefijo adicional), por convención. Se consume desde el evento de carga de la grilla con
  `WebserviceJKMT.Ejecutar()`, nunca `fetch`/`$.ajax` directo.
- **Frontend de la grilla**: se reutiliza `FuncionesGrillas.llenarGrilla(id, data)` para volcar la
  respuesta del webservice, y el evento `ONPINTARCELDA` (terminando con `return valor;`) para resolver
  los badges de documentación/prioridad y el ícono de tendencia (`lucide-react`) por fila, replicando
  el mecanismo de borde de color por prioridad ya implementado en `misTicketsInterno`.
- **Toggle de vistas**: se replica el markup/clases de botón activo/inactivo de `misTicketsInterno`
  (mostrar/ocultar los contenedores de cada vista con jQuery, sin recarga de página), en vez de crear
  un componente de toggle nuevo.
- **Datos mock**: hardcodeados directamente en el HTML/JS del formulario (constantes o arrays
  literales en `SCRIPT`), sin tabla ni webservice de por medio — acorde a que están fuera de alcance
  de esta tarea.

## Risks / Trade-offs

- [El SP de tendencia requiere definir con precisión qué cuenta como "período anterior" (30 días
  previos a los últimos 30, con los mismos límites que usa el resto del sistema de tickets)] → Antes
  de escribir el `.sql`, revisar cómo calculan ventanas de 30 días los procedures existentes de
  `dashboard_desarrollo`/`misTicketsInterno` para no introducir un criterio de fecha distinto.
- [Los datos mock de hoy (stat cards, paneles, vista 2) van a quedar "congelados" hasta la tarea
  futura que los reemplace por datos reales] → Aceptado explícitamente por el alcance de la tarea
  JKmate #6664; dejar comentado en el código mock qué procedure futuro lo va a reemplazar, para
  facilitar esa tarea.
- [El script de BD no puede aplicarse sin confirmación del desarrollador, lo que bloquea probar la
  grilla real hasta esa confirmación] → Mitigado por el flujo normal del repo: el `.sql` queda en
  `db-scripts/dashboardDocumentacionProcesos/pendientes/` desde el principio del `apply`, para no
  perder tiempo de revisión.

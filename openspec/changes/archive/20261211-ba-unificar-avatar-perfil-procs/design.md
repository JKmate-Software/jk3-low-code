## Context

Ver `proposal.md` -- "Why" para la motivación. Contexto técnico relevante para el cómo:

- `construirAvatarUsuario(tamano, fondo, nombreUsuario)` ya existe en la Plantilla "Portal de
  Tickets" (`plantilla.js`), agregada por el change archivado `ba-avatar-usuario-unificado-plantilla`.
  Su contrato ya resuelve la prioridad imagen > color+iniciales: si `fondo` es una URL de imagen,
  renderiza `<img>`; si es un color hexadecimal (válido o no), pinta el color; si es nulo/vacío,
  usa el color default `#3B82F6`. Este change no toca esa función, solo cambia qué valor le pasan
  los formularios consumidores.
- El campo real que contiene la URL de la foto de perfil es `USUARIOS.FOTO_USUARIO` (BLOB SUB_TYPE
  0, pero el valor almacenado es texto -- una URL como
  `http://telemedicina.jakemate.net:19091/api/Files/attachments/perfiles/<hash>.png`), no
  `USUARIOS.FOTO` (campo separado, BLOB SUB_TYPE TEXT, sin dato cargado en los usuarios
  auditados). `PROC_GET_PERFIL_USUARIO_ACTUAL` ya expone `FOTO_USUARIO` y es la referencia de
  contrato a replicar en los demás procedures.
- Los 9 procedures a modificar obtienen `COLOR_PERFIL_JK` haciendo `JOIN`/referencia directa a
  `USUARIOS` (confirmado leyendo el DDL de `PROC_GET_HITOS_TICKET_PORTAL`: alias `U`, columna
  `U.COLOR_PERFIL_JK`) -- agregar `U.FOTO_USUARIO` es una proyección adicional sobre el mismo join
  ya existente, no requiere nuevos joins.

## Goals / Non-Goals

**Goals:**
- Que todo lugar que hoy arma un avatar a partir de `COLOR_PERFIL_JK` reciba también
  `FOTO_USUARIO` y lo priorice, sin duplicar la lógica de "imagen vs color+iniciales" (esa lógica
  ya vive una sola vez en `construirAvatarUsuario`).
- Mantener el contrato de cada procedure retrocompatible: `FOTO_USUARIO` se agrega al final de la
  cláusula `RETURNS`, columnas y parámetros existentes no cambian de nombre, tipo ni posición
  relativa entre sí.

**Non-Goals:**
- No se toca `PROC_GET_PERFIL_USUARIO_ACTUAL` (ya tiene `FOTO_USUARIO`) ni `PRV_ASIG_COLOR_PERFIL_JK`
  (generador de color, no expone avatar).
- No se cambia el contrato ni la implementación de `construirAvatarUsuario` -- ya soporta lo que
  este change necesita.
- No se agrega capability/spec formal para `abm/pruebaAdjuntos` (formulario interno de
  prueba/desarrollo, sin usuarios reales) ni para `PROC_GET_USUARIO_JK3`/`PROC_GET_COLOR_PERFIL_USUARIO`
  (sin consumidor JS detectado) -- se actualizan igual por consistencia pero no definen
  comportamiento observable nuevo.

## Decisions

**Agregar `FOTO_USUARIO` al final de `RETURNS`, nunca reordenar columnas existentes.** Algunos
consumidores (ver `JKMT_DONDE_SE_USA`) podrían depender de un `SELECT`/mapeo posicional en vez de
por nombre de columna -- agregar al final minimiza el riesgo de romper un consumidor no auditado
exhaustivamente. Alternativa descartada: insertar `FOTO_USUARIO` justo al lado de
`COLOR_PERFIL_JK` por prolijidad -- se prioriza seguridad sobre estética del contrato.

**Reusar `construirAvatarUsuario` tal cual, sin crear una función nueva por formulario.** Ya es el
punto único de la lógica imagen-vs-color (ver change `ba-avatar-usuario-unificado-plantilla`).
Formularios que no cargan la Plantilla "Portal de Tickets" (si los hubiera entre los 9 afectados)
deben confirmarse al implementar; si alguno no la carga, se evalúa en esa tarea puntual si conviene
exponerla globalmente o repetir localmente la misma lógica mínima (imagen si hay URL, si no
color+iniciales) -- no se asume de antemano.

**Excluir `PRV_ASIG_COLOR_PERFIL_JK` del alcance pese a estar en la lista de candidatos de la
tarea.** Su DDL confirma que es un generador de un color nuevo (paleta fija + selección del color
menos usado), no un procedure de lectura para pintar un avatar existente -- no tiene foto que
devolver. Alternativa descartada: agregarle igual un parámetro `FOTO_USUARIO` de salida nulo "por
las dudas" -- se descarta por no aportar valor y violar YAGNI.

## Risks / Trade-offs

[Un procedure modificado es consumido por un formulario no mapeado por `JKMT_DONDE_SE_USA` (es
búsqueda de texto, no dependencia estructural garantizada, y solo ve la última versión de cada
evento)] → Al implementar cada `CREATE OR ALTER PROCEDURE`, confirmar que `FOTO_USUARIO` queda al
final de `RETURNS` (ver Decisión anterior) para que un consumidor posicional no mapeado no se
rompa con un dataset `Table` que ya tiene sus columnas conocidas en las mismas posiciones.

[Varios formularios comparten los mismos 9 procedures -- un bug en un procedure impacta a todos sus
consumidores a la vez] → Cada script de `db-scripts/.../pendientes/` se prueba contra al menos un
consumidor real de ese procedure antes de dar la tarea por cerrada (ver `tasks.md`, Testing).

[Ubicación del script SQL en `db-scripts/<NombreFormulario>/pendientes/` ambigua porque cada
procedure modificado tiene múltiples formularios consumidores] → Ver `tasks.md`: se deja marcado
explícitamente como pendiente de definir con el desarrollador en el momento de aplicar el change,
en vez de asumir un formulario dueño.

## Open Questions

- Si alguno de los 9 formularios afectados no carga hoy la Plantilla "Portal de Tickets" (y por lo
  tanto no tiene `construirAvatarUsuario` disponible en `window`), definir en esa tarea puntual si
  conviene cargarla o replicar la lógica mínima localmente -- no cambia el alcance de este change,
  solo el detalle de implementación de esa tarea.

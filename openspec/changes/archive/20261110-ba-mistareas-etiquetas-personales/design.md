## Context

Ver `proposal.md` - Why. `abm/misTareas` (`JK3-ADA/Forms/170421183-misTareas/`) no tiene ningún
mecanismo de persistencia por usuario hoy — todo lo que persiste la tabla de asignaciones es
compartido entre desarrolladores. La paleta de colores ya centralizada vive en `plantilla.css` de la
Plantilla "Portal de Tickets" (`badge-critica`, `badge-ambar`, `badge-azul`, `badge-amarillo`,
`badge-rojo`, `badge-verde`, `badge-morado`), documentada en
`docs/centralizacion-colores-badges-stat-cards.md`.

## Goals / Non-Goals

**Goals:**
- Definir el modelo de datos mínimo para etiquetas personales por usuario.
- Definir el naming de tabla/SPs siguiendo `firebird-conventions`.
- Definir el contrato de los 3 webservices nuevos.

**Non-Goals:**
- No se diseña ningún mecanismo de asignación etiqueta↔tarea (fuera de alcance, ver proposal).
- No se migra el mecanismo de color existente (`badge()`/`statCard()`) — solo se agregan clases
  utilitarias nuevas (`.texto-*`) que lo complementan.

## Decisions

### Modelo de datos: tabla dedicada `ETIQUETAS_PERSONALES`
Se opta por una tabla dedicada en vez de un tipo genérico `TIPO_ETIQUETAS` compartido, porque el
alcance es explícitamente personal/no compartido (ver proposal - Fuera de alcance) y no hay ningún
catálogo de "tipo" preexistente que reutilizar — una tabla propia evita acoplar esta feature a un
mecanismo genérico que no existe todavía y que tendría que diseñarse desde cero igual.

Columnas:
- `COD_ETIQUETAS_PERSONALES` (`INTEGER`, PK, generador `GEN_ETIQUETAS_PERSONALES`)
- `COD_USUARIO` (`INTEGER`, FK a `USUARIOS`, not null) — dueño de la etiqueta
- `NOMBRE` (`VARCHAR(100)`, not null)
- `COLOR` (`VARCHAR(20)`, nullable) — uno de los 7 valores de clase badge vigentes
  (`critica`/`ambar`/`azul`/`amarillo`/`rojo`/`verde`/`morado`) o `NULL` si se creó sin color
- `FECHA_ALTA` (`TIMESTAMP`, not null)

Constraints: `PK_ETIQUETAS_PERSONALES`, `FK_ETIQUETAS_PERSONALES_USUARIOS`.

El script de creación va a `db-scripts/misTareas/pendientes/crear-etiquetas-personales.sql`, a la
espera de confirmación explícita del desarrollador (ver `CLAUDE.md` - Seguridad de datos).

### Stored procedures y webservices
Siguiendo prefijos de `firebird-conventions` (listado = `PROC_LIST_`, alta = `PROC_INS_`, baja =
`PROC_DEL_`) y que el nombre del webservice es idéntico al del SP que expone
(`jk3-javascript-conventions`):

| SP (público, contrato RESULTADO/MENSAJE_ERROR) | Webservice | Parámetros |
|---|---|---|
| `PROC_LIST_ETIQUETAS_PERSONALES` | `PROC_LIST_ETIQUETAS_PERSONALES` | `P_COD_USUARIO` |
| `PROC_INS_ETIQUETA_PERSONAL` | `PROC_INS_ETIQUETA_PERSONAL` | `P_COD_USUARIO`, `P_NOMBRE`, `P_COLOR` (opcional, omitido si no se seleccionó color) |
| `PROC_DEL_ETIQUETA_PERSONAL` | `PROC_DEL_ETIQUETA_PERSONAL` | `P_COD_USUARIO`, `P_COD_ETIQUETAS_PERSONALES` |

`PROC_DEL_ETIQUETA_PERSONAL` valida que la etiqueta pertenezca a `P_COD_USUARIO` antes de eliminarla
(devuelve `RESULTADO = 0` si no es el dueño), para no depender únicamente del filtro del lado JS.

Los 3 SPs se dan de alta directo (no delegan en privado `PRV_*`) porque son operaciones simples de una
sola tabla, sin lógica de negocio adicional que justifique separar público/privado.

Creación vía tool MCP `crear_webservice_desde_procedure` (idempotente, linkea al formulario en la
misma llamada) una vez que el script de BD esté aplicado.

### Controles del formulario
- Botón "Etiquetas" nuevo en la barra superior (mismo contenedor que filtros/refrescar), tipo
  control botón existente en `esquema-controles.json`.
- Modal nuevo (clase `modal-md`, título default sin subtítulo -- se descartó durante la
  implementación, ver tasks.md 3.2) con: input texto (nombre), fila de 8 controles de color (7
  colores + "sin color" preseleccionado, implementados como elementos
  HTML dentro de un control contenedor/HTML custom, ya que no hay un tipo de control nativo
  "selector de color" en el catálogo — se arma con marcado `[MARCADOR]` + `.replace()` según
  convención JS), botón "Crear etiqueta", contenedor de listado de badges.
- Eventos nuevos vía `crear_evento_control`: click del botón "Etiquetas" (abre modal + dispara
  listado), click "Crear etiqueta" (valida nombre, invoca alta), click "x" de cada badge (invoca
  baja). Todas las invocaciones vía `WebserviceJKMT.Ejecutar()`.
- Anchos de los controles nuevos vía `RESPONSIVE` (clases Bootstrap), nunca estilos en línea.

### Clases `.text-*` en plantilla.css
Se agregan/corrigen como reglas CSS planas (`color: <mismo-hex-que-la-propiedad-color-del-badge>`,
NO el `background`) junto a las reglas `.badge-*` existentes. `.text-critica` y `.text-morado` ya
existían (consumidas por `ESTILOS_PRIORIDAD` en `plantilla.js`) con un valor distinto al `color` de
su badge — se corrigen a este valor en vez de crear un prefijo `.texto-*` separado (decisión tomada
en la sesión de implementación, ver Open Questions). `.text-ambar` ya estaba referenciada por
`ESTILOS_PRIORIDAD.MEDIA` pero nunca definida — se completa acá. No se toca el helper `badge()`/
`statCard()` ni sus consumidores existentes.

## Risks / Trade-offs

- **[Riesgo] Confusión de nomenclatura `.texto-critica` vs. `.text-critica` ya existente** → antes de
  implementar, confirmar con el desarrollador si conviene unificar prefijo o si conviven ambos (ya
  señalado como pendiente en la tarea JKmate #6727 origen de este change).
- **[Riesgo] Plantilla "Portal de Tickets" no tomada en el checkout de esta instancia** → verificar
  antes de editar `plantilla.css`; si no está tomada, tomarla primero (mismo esquema de checkout por
  desarrollador que `Forms/`).
- **[Trade-off] Tabla dedicada en vez de tipo genérico** → más simple de dar de alta ahora, pero si en
  el futuro aparece un mecanismo genérico de "tipos configurables", esta tabla quedaría como caso
  aislado; aceptable porque no hay ese mecanismo hoy y diseñarlo preventivamente excede el alcance de
  esta tarea.

## Open Questions

- Unificación de prefijo `.texto-*`/`.text-*` para el caso "critica" (ver Risks) — no bloquea el
  diseño ni el breakdown de tareas, se resuelve como parte de la tarea de CSS en `tasks.md`.

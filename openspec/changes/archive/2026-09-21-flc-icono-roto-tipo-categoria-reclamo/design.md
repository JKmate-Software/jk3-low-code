## Context

Ver `proposal.md` - Why. Las 3 funciones (`crearListadoTiposReclamos`,
`crearListadoCategoriasReclamos`, `crearListadoSubCategoriasReclamos`, mismo archivo
`eventos/1002011566-FORM_SCRIPTS.js`) arman cada tarjeta con la misma estructura de dos columnas
dentro de `card-body > row`: `col-md-2` con el `<img>` del ícono, `col-md-10` con el título/texto.
Hoy el `<img>` siempre se emite, con `src` apuntando a `ABMForm.webservice + "/" + icono` — si
`icono` es `null`/`undefined`, la URL queda rota y el navegador dibuja el ícono de "imagen no
encontrada" dentro del mismo `col-md-2`.

## Goals / Non-Goals

**Goals:**
- Que ninguna de las 3 funciones emita un `<img>` con `src` roto cuando `ICONO` no tiene valor.
- Mantener el layout de la tarjeta (proporción `col-md-2`/`col-md-10`, `row`) sin cambios cuando el
  ícono falta, para no introducir un salto visual entre tarjetas con y sin ícono en la misma grilla.

**Non-Goals:**
- No se agrega ningún ícono placeholder genérico — el objetivo es no mostrar nada, no reemplazar por
  otra imagen.
- No se toca ningún procedure ni webservice — `ICONO` ya llega correctamente en las 3 funciones (ver
  proposal.md - Why).
- No se toca el guard ya existente de `OBSERVACIONES` (`flc-observaciones-tipo-reclamo`, ya
  archivado) ni el layout general de las cards (`flc`/`dm-ingreso-reclamo-cards-margen-icono`, ya
  archivado).

## Decisions

### 1. Omitir solo el `<img>`, no la columna `col-md-2` que lo contiene

Cuando `ICONO` no tiene valor, la tarjeta sigue emitiendo el `<div class='col-md-2'>...</div>` (o
`col-md-2 col-2` en categoría/subcategoría) vacío, en vez de quitar la columna completa.

**Alternativa descartada**: no emitir la columna `col-md-2` en absoluto cuando no hay ícono, dejando
que `col-md-10` (con el título) ocupe el resto disponible. Se descarta porque Bootstrap no
redistribuye columnas hermanas dinámicamente por la sola ausencia de una de ellas — `col-md-10` sigue
ocupando el 83% fijo del row, así que quitar `col-md-2` solo deja un vacío de esas 2 columnas sin
ganancia de espacio, y además hace que el título arranque en una posición horizontal distinta según
si esa tarjeta tiene ícono o no, dentro de la misma fila de 3 tarjetas — inconsistente visualmente.
Mantener la columna vacía preserva la alineación uniforme del título en las 3 tarjetas de una fila,
tengan o no ícono.

### 2. Mismo guard en las 3 funciones: `let icono = resultados[i].ICONO;` seguido de un condicional al
   armar el HTML, no una función helper compartida

Cada función arma su propio guard en línea (`if (icono) { ... }` o construyendo el bloque `<img>`
condicionalmente antes del `.append`), replicando el patrón, en vez de extraer una función
`crearBloqueIcono(icono)` reusada por las 3.

**Alternativa descartada**: factorizar una función helper única para las 3. Se descarta por
consistencia con el resto del archivo — el guard de `OBSERVACIONES` (`flc-observaciones-tipo-reclamo`)
tampoco se factorizó pese a repetirse en 3 funciones, y esas 3 funciones ya tienen estructuras HTML
ligeramente distintas entre sí (`col-md-2` vs `col-md-2 col-2`, distintos wrappers) — una única
función helper tendría que parametrizar esas diferencias sin ganar claridad real para un cambio de 3
líneas por función.

## Risks / Trade-offs

- [Dejar la columna `col-md-2` vacía en vez de quitarla dedica espacio en blanco a una tarjeta sin
  ícono] → Mitigación: es el trade-off elegido a propósito (Decision 1) para mantener alineación
  consistente entre tarjetas de una misma fila; el espacio en blanco es preferible a un layout que
  salta según haya o no ícono.

## Context

Formulario `abm/misTareas` (170421183). El color de una etiqueta personal se guarda hoy en
`ETIQUETAS_TAREAS.COLOR` (`VARCHAR(20)`) como nombre de clase CSS (`"amarillo"`, `"violeta"`, etc.),
y el webservice `PROC_INS_ETIQUETA_TAREAS` recibe ese mismo valor en `P_COLOR` (también
`VARCHAR(20)`, confirmado por `RDB$PROCEDURE_PARAMETERS`). Ambos campos ya tienen longitud
suficiente para un hex `#rrggbb` (7 caracteres) o `#rgb` (4 caracteres): **no hace falta ningún
script de ALTER en `db-scripts/`** para este cambio — ver proposal.md § Impact.

Todo el render de color hoy depende de clases CSS predefinidas (`badge-<color>`/`text-<color>`) de
`plantilla.css`, una por cada uno de los 7 colores fijos. Este diseño reemplaza ese mecanismo por
estilo inline calculado en el cliente a partir de un hex libre. Ver proposal.md § Why/What Changes
y el spec delta para el contrato de comportamiento exacto.

Restricción dura del repo (`jk3-javascript-conventions`): **prohibido CDN/librerías externas** en
JS de eventos JK3. Cualquier color picker debe construirse con lo ya disponible en la plataforma
(jQuery + Bootstrap, ya cargados por la plantilla) y HTML/CSS/canvas nativo — no se puede traer una
librería de terceros (ej. iro.js, Pickr) vía `<script src>` externo.

## Goals / Non-Goals

**Goals:**
- Reemplazar el selector de 7 colores fijos por un picker hex libre, construido sin dependencias
  externas, reutilizando Bootstrap (popover) y jQuery ya presentes en la plantilla.
- Centralizar la derivación de color de texto en una única función JS para evitar que los 5+
  puntos de render diverjan en el cálculo.

**Non-Goals:**
- No se migra el dato histórico de etiquetas con nombre de color (fuera de alcance, ver
  proposal.md § Fuera de alcance).
- No se implementa control de opacidad/alpha ni selector de paletas guardadas/recientes.
- No se cambia el picker de color de ningún otro formulario.

## Decisions

### 1. Picker construido a mano (canvas + barra de hue), no librería de terceros
**Decisión**: implementar el cuadro de saturación/luminosidad con un `<canvas>` (gradiente
dibujado con `CanvasRenderingContext2D`, actualizado solo al cambiar el hue) y la barra de hue con
un gradiente CSS `linear-gradient` sobre los 6 colores puros del espectro HSL, ambos con manejo de
`mousedown`/`mousemove` vía jQuery para posicionar el selector.
**Alternativa descartada**: librería JS de color picker (iro.js, Pickr, etc.) — requiere CDN o
bundlear el archivo fuente dentro del evento, ninguna de las dos opciones es viable bajo la
convención "prohibido CDN/librerías externas" de `jk3-javascript-conventions`, y el componente
nativo (`<input type="color">`) no ofrece el layout de cuadro sat/luz + barra hue pedido ni control
sobre el popover de Bootstrap.

### 2. Popover de Bootstrap (no modal aparte) como contenedor del picker
**Decisión**: usar `$(elemento).popover({html: true, content: ...})` de Bootstrap, ya cargado por
la plantilla, con el contenido del picker inyectado como HTML (patrón `[MARCADOR]` + `.replace()`
ya usado en el resto del archivo de eventos).
**Alternativa descartada**: modal nuevo — el criterio de aceptación pide explícitamente un popover,
y agregar un modal duplicaría el patrón de overlay ya cubierto por `#modal-select-etiqueta`/
`#modal-etiquetas`.

### 3. Derivación de color de texto: función compartida en HSL con umbral de luminancia relativa
**Decisión**: una función `derivarColorTextoEtiqueta(hexFondo)` (declarada una sola vez en
`SCRIPT`, junto al resto de funciones camelCase del archivo) que:
1. Convierte el hex de fondo a HSL.
2. Calcula la luminancia relativa (fórmula WCAG simplificada, sin exigir cumplimiento WCAG formal —
   ver proposal.md § Fuera de alcance) para decidir si el fondo es "claro" u "oscuro" (umbral
   `L_relativa > 0.5`).
3. Devuelve un hex con el mismo H/S del fondo, pero con L desplazada ±35 puntos porcentuales
   (clampeado a [10, 90]) en la dirección opuesta a la del fondo, para garantizar contraste visible
   sin quedar en blanco/negro puro (se mantiene "la misma gama" pedida en la tarea).
**Alternativa descartada**: simplemente devolver negro/blanco fijo según luminancia (patrón común
de "texto sobre fondo") — se descarta porque el criterio de aceptación pide explícitamente que el
texto quede "en la misma gama de color" que el fondo, no un contraste genérico blanco/negro.

### 4. Reemplazo de clase por estilo inline en todos los puntos de render
**Decisión**: cada punto de render con chip de fondo propio (`renderizarEtiquetasPersonales`,
`renderizarEtiquetasDetalleTarea`, `cargarGrillaSelEtiqueta`, `cargarGrillaSelEtiquetasFiltro`) arma
`style="background-color: <hex>; color: <hex-derivado> !important"` (el `!important` es necesario:
`.badge { color: ... !important }` de `plantilla.css` gana por sobre un `style` inline sin
`!important`) en vez de `badge-<color>`/`text-<color>`, llamando siempre a la misma función del
punto 3. La kanban-card es la única excepción: no tiene ningún chip de fondo detrás del texto, así
que usa directo `style="color: <hex-fondo>"` (el hex elegido por el usuario, sin derivar) — derivar
ahí un color "de contraste" no tiene sentido porque no hay fondo del que contrastar.
**Alternativa descartada**: mantener las clases `.text-<color>` y generar una clase dinámica nueva
por cada hex (`<style>` inyectado por etiqueta) — más complejo, contamina el DOM con `<style>` por
cada render, y no aporta nada frente al estilo inline directo.

## Risks / Trade-offs

- **[Riesgo] Canvas no se redibuja correctamente si el popover se abre/cierra varias veces sin
  recrear el elemento** → Mitigación: destruir y recrear el `<canvas>` (o invalidar su contexto) en
  cada apertura del popover, nunca reutilizar un contexto de un popover previamente cerrado.
- **[Riesgo] El umbral fijo de contraste (±35 puntos de L) puede no ser suficiente en el extremo
  medio de la escala de luminosidad (fondos de L≈50%)** → Mitigación: no se pide cumplir WCAG al
  pixel (ver proposal.md § Fuera de alcance); validar visualmente con 3-4 colores de L medio
  (ej. `#808080`, `#6b6b6b`) antes de dar la tarea por terminada.
- **[Riesgo] Reemplazar `badge-<color>` por estilo inline en 5+ puntos distintos del mismo archivo
  de eventos aumenta el riesgo de que alguno quede con la clase vieja** → Mitigación: tasks.md lista
  cada punto de render explícitamente (incluido el/los eventos de Kanban con comentario
  `ba-mistareas-etiquetas-kanban`), y el criterio de aceptación de la tarea exige relevarlos todos
  antes de cerrarla.

## Migration Plan

No aplica migración de datos (ver proposal.md § Fuera de alcance). Cambio de un solo formulario,
sin script de BD pendiente (columna y parámetro ya tienen longitud suficiente). Despliegue:
`compilar_y_previsualizar` tras cada tanda de cambios de estructura/eventos, sin pasos de rollback
más allá de revertir el `.js` de eventos si algo queda mal (no hay cambio de esquema que revertir).

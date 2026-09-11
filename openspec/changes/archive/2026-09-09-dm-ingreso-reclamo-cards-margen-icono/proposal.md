**Ticket JKmate:** sin ticket asociado — surge de una exploración directa (jkmate-explore)

## Why

En `abm/ingreso_reclamo`, los recuadros ("cards") de tipos/categorías/subcategorías de reclamo se
renderizan sin margen lateral ni superior entre sí, y las cards de subcategoría no muestran ícono
porque el procedure que las alimenta no trae ese dato. Ambos problemas fueron detectados y
diagnosticados en una exploración previa sobre el mismo formulario y afectan la misma zona visual
(el asistente de selección de categoría), por lo que se resuelven juntos.

## What Changes

- Agregar espaciado lateral y superior entre las cards de tipos/categorías/subcategorías de reclamo,
  usando gutters de Bootstrap sobre el contenedor `#asistente` en vez de margen individual por card
  (para no romper la cuenta de grilla de 3 cards por fila, `col-md-4` × 3 = 12).
- Agregar la columna `ICONO` al procedure `PROC_GET_CAT_MEN_XORIXTIPXPADRE` para que las cards de
  subcategoría muestren su ícono (hoy `resultados[i].ICONO` llega `undefined` porque el procedure no
  la selecciona, aunque la tabla `CAT_MENSAJE` sí la tiene).
- **Fuera de alcance, a propósito**: el mismo gap de ícono existe también en
  `PROC_GET_CAT_MENS_X_ORI_TIP` (categorías) y `PROC_GET_TIPO_CAT_MENSAJE_X_COD` (tipos, contra
  `TIPOS_CATEGORIAS_MENSAJES`). Detectado en la misma exploración, pero el desarrollador pidió
  explícitamente no tocarlos en este change — queda anotado como conocido para un change futuro.

## Capabilities

### New Capabilities
- `ingreso_reclamo/espaciado-tarjetas-categorias`: espaciado lateral y superior entre las cards de
  tipo/categoría/subcategoría de reclamo en el asistente de selección.
- `ingreso_reclamo/icono-subcategorias`: las cards de subcategoría de reclamo muestran el ícono de la
  subcategoría.

### Modified Capabilities
(ninguna — no hay capabilities existentes registradas para este formulario)

## Impact

**Código/formulario afectado:**
- `JK3-ADA/Forms/1002011566-ingreso_reclamo/eventos/1002011566-FORM_SCRIPTS.js` — sin cambios de
  código para el espaciado (se resuelve vía clase del control contenedor); sin cambios para el ícono
  (`crearListadoSubCategoriasReclamos` ya lee `resultados[i].ICONO`, solo falta que el dato llegue).
- Control HTMLBOX `100201423` (`#listado_reclamos`, contiene `<div id="asistente" class="row">`) del
  mismo formulario — cambia la clase del contenedor `#asistente` para agregar gutters Bootstrap.

**Tools MCP para el cambio estructural:**
- `modificar_control` sobre el control `100201423` para cambiar `class="row"` a `class="row <gutter
  classes>"`.
- `compilar_y_previsualizar` después del cambio de control, protocolo obligatorio de este repo.

**Cambios de BD:**
- `PROC_GET_CAT_MEN_XORIXTIPXPADRE` (procedure ya existente, modificado): agregar `C.ICONO` al
  `SELECT`, al `INTO` y declarar `ICONO VARCHAR(300)` en el `RETURNS`. Cambio aditivo (agrega columna
  de resultado), no quita ni renombra ni cambia tipo de ningún parámetro/columna existente.
- Sin cambios de esquema en `CAT_MENSAJE` — la columna `ICONO VARCHAR(300)` ya existe en la tabla.

**Impacto en consumidores existentes de `PROC_GET_CAT_MEN_XORIXTIPXPADRE`** (medido con
`JKMT_DONDE_SE_USA`, búsqueda de texto sobre código guardado — evidencia fuerte, no garantía
estructural):

| Consumidor | Riesgo | Motivo |
|---|---|---|
| `abm/ingreso_reclamo` — webservice `getSubCategoriasFormReclamos` (`FORM_SCRIPTS`) | BAJO | Es el consumidor objetivo de este change; agregar columna no rompe el `SELECT *` existente. |
| `abm/sac` — control `ddlSubCateIni` (dropdown ligado directo al procedure) | BAJO | Agregar columna de resultado no afecta un control que consume por posición/nombre de las columnas ya existentes. |
| `abm/sac` — control `ddlSubCateAct` | BAJO | Idem anterior. |
| `abm/turnos_asignar` — control `ddlSubCat` | BAJO | Idem anterior. |
| `abm/turnos_asignar` — control `ddlSubCatO` | BAJO | Idem anterior. |

Los cuatro consumidores fuera de `ingreso_reclamo` no fueron mencionados por el desarrollador ni
forman parte del pedido original, pero quedan documentados porque comparten el procedure modificado
(regla del repo: sumar a Impact todo consumidor detectado, no solo el alcance pedido). Al ser un
agregado puro de columna (riesgo BAJO en todos los casos), no cambia su comportamiento actual.

**Dependencias nuevas a declarar en `dependencias.json`:** ninguna — no se agrega ningún
webservice/browser/reporte nuevo, y `getSubCategoriasFormReclamos` ya está declarado en
`JK3-ADA/Forms/1002011566-ingreso_reclamo/dependencias/dependencias.json`.

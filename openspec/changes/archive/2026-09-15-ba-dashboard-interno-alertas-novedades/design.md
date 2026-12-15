## Context

Ver `proposal.md` - Why / What Changes para la motivación. Este documento cubre las decisiones
técnicas necesarias para implementar las 3 capabilities (`remocion-proximas-acciones`,
`alertas-operativas-reales`, `novedades-audiencia-administrador`) sobre
`170421174-dashboardTicketsInterno`.

Estado actual relevante (relevado del form real):
- El form tiene 5 controles a nivel raíz. El último, `CONTROL_FORM_17042132` (`DIV`, `RESPONSIVE:
  col-12`), está vacío y sin controles hijos hoy.
- `CONTROL_FORM_17042120` ("Proximas acciones") vive dentro de `CONTROL_FORM_17042338` (`col-12
  col-xl-8`, columna principal de dos), junto a "Actividad reciente" (`CONTROL_FORM_17042128`).
- En `dashboardTicketsCliente`, el control de novedades (`CONTROL_FORM_1704231`) es un HTMLBOX a
  **nivel raíz** con `RESPONSIVE: col-12` (ancho completo), no dentro de las columnas del layout de
  dos paneles.

## Goals / Non-Goals

**Goals:**
- Definir un único SP nuevo para las 3 alertas operativas, agrupado igual que
  `PROC_GET_DASH_TICKETS_INICIO` (varios contadores en una sola fila de retorno), para evitar 3
  round-trips de red en el `onLoad`.
- Definir dónde ubicar el nuevo control de "Novedades" sin reacomodar el resto del layout.
- Dejar explícita la decisión sobre `PROC_GET_TICKETS_ADMIN_PORTAL` (webservice que queda sin uso en
  este form tras eliminar "Próximas acciones").

**Non-Goals:**
- No se diseña ningún ABM de gestión de artículos (`ARTICULOS_HELPDESK`) - ver "Fuera de alcance" en
  `proposal.md`.
- No se optimiza ni se toca el cálculo de las otras estadísticas ya existentes del dashboard
  (stat cards, "Pendientes por responsable", "Distribución por prioridad", "Actividad reciente").
- No se persiste ningún historial de alertas operativas (se recalculan en cada `onLoad`, sin tabla
  de estado propia).

## Decisions

### 1. Un solo SP nuevo, `PROC_GET_ALERTAS_OPERATIVAS`, sin parámetros
Devuelve una sola fila con 3 columnas (`COMENTARIOS_SIN_RESPONDER`, `TAREAS_PENDIENTES_CIERRE`,
`TICKETS_RESUELTOS_HOY`), tipo `INTEGER` cada una. Mismo patrón que `PROC_GET_DASH_TICKETS_INICIO`
(que ya agrupa 7 contadores del mismo dominio de tickets en un solo SP/una sola llamada).
Nombre: 28 caracteres, dentro del límite de 31 (`firebird-conventions`). Webservice: mismo nombre
(`PROC_GET_ALERTAS_OPERATIVAS`), sin parámetros de entrada.

**Alternativa considerada**: 3 SPs separados (uno por alerta). Descartada por generar 3 llamadas a
`WebserviceJKMT.Ejecutar` en el `onLoad` en vez de 1, sin ningún beneficio de reuso (ninguna de las
3 alertas se consulta desde otro lugar del sistema hoy).

Criterio de cada contador (a validar contra el script SQL real antes de aplicarlo, ver
`tasks.md`):
- `COMENTARIOS_SIN_RESPONDER`: cantidad de tickets con `ESTADOS_RECLAMOS.FINALIZADO = 0` y estado
  no cancelado, donde el mensaje más reciente en `DET_RECLAMOS_CLIENTES`/`MENSAJES_CLIENTES`
  proviene del cliente (mismo patrón de "último mensaje por ticket" que usa `PROC_GET_PEND_X_RESP` y
  `PROC_GET_DASH_TICKETS_INICIO` con la subquery `NOT EXISTS (... D2.FECHA_ORDEN > D.FECHA_ORDEN
  ...)`).
- `TAREAS_PENDIENTES_CIERRE`: `COUNT(*) FROM ASIGNACION_JK3 WHERE ESTADO_ASIGNACION <>
  'FINALIZADA'`, sin filtrar por desarrollador (alcance de todo el equipo, confirmado con el
  usuario).
- `TICKETS_RESUELTOS_HOY`: tickets cuyo estado actual (último `DET_RECLAMOS_CLIENTES` por
  `COD_RECLAMO`, mismo patrón "último mensaje" que `PROC_GET_PEND_X_RESP`) resuelve a
  `ESTADOS_RECLAMOS.FINALIZADO = 1` (o `RESULTADOS_RECLAMOS.CERRADO = 1`), y cuyo `FECHA_ORDEN` cae
  en el día de hoy (`CURRENT_DATE`). **Mismo criterio exacto que `PROC_GET_DASH_DES_RESUMEN`**
  (`db-scripts/dashboardDesarrollo/aplicados/20260914-PROC_GET_DASH_DES_RESUMEN.sql`, creado el
  mismo día para el concepto análogo "tickets cerrados hoy" en `dashboardDesarrollo`) — no excluye
  cancelados, consistente con ese precedente.
  **Decisión confirmada con el desarrollador**: se descarta la noción de "pendiente de confirmación
  del cliente" — no existe en el esquema real (verificado contra `RECLAMOS`, `RESULTADOS_RECLAMOS`,
  `ESTADOS_RECLAMOS`, `DET_RECLAMOS_CLIENTES` y `MENSAJES_CLIENTES` vía `extract_ddl`/
  `query_database`: no hay ninguna columna ni resultado que distinga "resuelto" de "confirmado por
  el cliente", los dos únicos resultados que finalizan un ticket son `RESULTADO_RECLAMO = 5`
  ("FINALIZADO OK") y `102` ("CERRADO"), ambos con el mismo significado de cierre). La alerta pasa a
  llamarse simplemente "N tickets resueltos hoy", sin subtítulo.

### 2. El control de "Novedades" va en `CONTROL_FORM_17042132` (el DIV raíz vacío), no en el lugar de "Próximas acciones"
`CONTROL_FORM_17042132` ya es un `DIV` a nivel raíz con `RESPONSIVE: col-12`, exactamente el mismo
nivel y ancho que usa `CONTROL_FORM_1704231` en `dashboardTicketsCliente`. Usarlo evita crear un
control contenedor nuevo (se agrega el HTMLBOX de novedades como hijo de
`CONTROL_FORM_17042132`) y mantiene el carrusel a ancho completo, en vez de encajarlo en la columna
de `col-xl-8` que deja libre "Próximas acciones" (que quedaría con un ancho angosto, distinto al
que tiene en el portal de clientes).

**Alternativa considerada**: ubicar "Novedades" donde estaba "Próximas acciones"
(`CONTROL_FORM_17042338`). Descartada porque ahí el carrusel quedaría a `col-xl-8` en vez de ancho
completo, inconsistente con cómo se ve en `dashboardTicketsCliente`.

### 3. Reuso directo de `carrouselNovedades` y de `HD_GET_TODOS_ARTICULOS`
Se copia la función `carrouselNovedades` de `dashboardTicketsCliente` a
`170421174-FORM_SCRIPTS.js` tal cual (mismos ids `carrusel-noticias`/`contador`, ya que conviven en
formularios distintos, no en la misma página), y se linkea `HD_GET_TODOS_ARTICULOS` como dependencia
nueva de `dashboardTicketsInterno`, invocándolo con `I_AUDIENCIA: 1` en vez de `0`. No se modifica el
SP `HD_GET_TODOS_ARTICULOS` (ya soporta el valor `1` sin cambios, confirmado por su DDL:
`A.AUDIENCIA IN (:I_AUDIENCIA, 2)`).

### 4. Deslinkear `PROC_GET_TICKETS_ADMIN_PORTAL` del formulario
Tras eliminar "Próximas acciones", este webservice queda sin ningún uso dentro de
`dashboardTicketsInterno`. Se deslinkea la dependencia del formulario (se quita de
`dependencias/dependencias.json` vía la tool MCP correspondiente) pero **no se borra el webservice ni
el SP** - puede seguir usándose desde otro formulario y no hay evidencia de que sea exclusivo de
este form.

### 5. Reacomodo final del layout tras la verificación visual (decisión tomada durante la implementación)
Al revisar el resultado compilado, el desarrollador pidió un reacomodo del cuerpo del dashboard
(por debajo de las tarjetas de estadísticas) distinto al de la Decisión 2 original:

1. Tarjetas de estadísticas (`CONTROL_FORM_17042119`) - sin cambios.
2. "Novedades" (`CONTROL_FORM_17042132`) - pasa a ir **arriba** de los 4 paneles siguientes (antes
   quedaba al final de todo el formulario), a `col-12` (ancho completo), sin cambios en su
   contenido.
3. Los 4 paneles que antes vivían anidados en un wrapper de 2 columnas
   (`CONTROL_FORM_17042131` → `CONTROL_FORM_17042338` col-xl-8 con "Actividad reciente", y
   `CONTROL_FORM_17042333` col-xl-4 con "Pendientes por responsable"/"Alertas
   operativas"/"Distribución de tickets por prioridad" apilados) pasan a ser **hijos directos de la
   raíz**, cada uno con su propio ancho Bootstrap, formando 2 filas de a 12 columnas:
   - `CONTROL_FORM_17042128` "Actividad reciente": `col-12 col-md-8`
   - `CONTROL_FORM_17042129` "Pendientes por responsable": `col-12 col-md-4`
   - `CONTROL_FORM_17042130` "Alertas operativas": `col-12 col-md-6`
   - `CONTROL_FORM_17042269` "Distribución de tickets por prioridad": `col-12 col-md-6`

   Los 4 mantienen su tipo `PANEL` y estilo de card (título + borde) tal como se ven hoy -
   confirmado explícitamente con el desarrollador que "sin los paneles" se refería a sacar el
   wrapper intermedio de 2 columnas, no a quitarles el estilo de card a los bloques individuales.
4. Los DIVs `CONTROL_FORM_17042131` (wrapper de 2 columnas) y sus hijos intermedios
   `CONTROL_FORM_17042333`/`CONTROL_FORM_17042338` quedan vacíos tras mover los 4 paneles, y se
   eliminan (`eliminar_control` sobre `17042131`, que borra en cascada los 2 DIVs intermedios ya
   vacíos).

**Hallazgo de herramienta durante la implementación**: `mover_control` con `nuevoControlAnteriorId`
inserta el control movido **antes** de la referencia, no después como sugiere su descripción ("el
control que quedará justo antes") - hay que anclar la cadena de movimientos en sentido inverso
(fijar primero el último elemento del orden deseado y encadenar los `mover_control` siguientes
"antes" de él) para no invertir el orden final.

## Risks / Trade-offs

- **[Riesgo, resuelto] La columna "confirmación del cliente" para `TICKETS_RESUELTOS_HOY` no estaba
  confirmada contra el esquema real** → Verificado (`extract_ddl`/`query_database` sobre
  `RECLAMOS`/`RESULTADOS_RECLAMOS`/`ESTADOS_RECLAMOS`/`DET_RECLAMOS_CLIENTES`/`MENSAJES_CLIENTES`):
  no existe tal columna. El desarrollador confirmó descartar la noción de "confirmación del
  cliente" — la alerta pasa a ser simplemente "tickets resueltos (=`FINALIZADO`) hoy" (ver Decisión
  1).
- **[Riesgo] `PROC_GET_TICKETS_ADMIN_PORTAL` podría estar en uso desde otro formulario no
  relevado en esta instancia** → Mitigación: antes de deslinkear, correr `JKMT_DONDE_SE_USA` con
  `PROCEDIMIENTO_IN` sobre este SP (igual que se hace para SPs modificados) y confirmar con el
  desarrollador si aparece algún consumidor además de este form.
- **[Trade-off] Un solo SP agrupado para las 3 alertas** simplifica la llamada, pero acopla las 3
  métricas: si en el futuro se necesita cachear o refrescar una alerta con más frecuencia que las
  otras dos, habría que separarlas. Se acepta el acoplamiento porque hoy las 3 se calculan y
  refrescan juntas en cada `onLoad`, sin necesidad de refresco independiente.

## Migration Plan

1. Escribir el script del SP `PROC_GET_ALERTAS_OPERATIVAS` en
   `db-scripts/dashboardTicketsInterno/pendientes/` y esperar confirmación explícita del
   desarrollador antes de ejecutarlo (regla dura del repo, `CLAUDE.md`).
2. Una vez aplicado el SP, dar de alta el webservice con `crear_webservice_desde_procedure` (linkea
   al formulario en la misma llamada).
3. Eliminar `CONTROL_FORM_17042120` y su subárbol con `eliminar_control`.
4. Crear el control HTMLBOX de "Novedades" como hijo de `CONTROL_FORM_17042132` con
   `crear_control`.
5. Linkear `HD_GET_TODOS_ARTICULOS` al formulario (con confirmación explícita previa, mostrando
   tabla de lo detectado).
6. Editar `170421174-FORM_ONLOAD.js` y `170421174-FORM_SCRIPTS.js` directo (eventos ya existentes).
7. `compilar_y_previsualizar` y verificar `form.json`/`form.html` con lectura fresca.
8. Evaluar deslinkear `PROC_GET_TICKETS_ADMIN_PORTAL` (ver Decisión 4 y su riesgo asociado).

No aplica rollback de datos (no hay `INSERT`/DDL de tablas, solo un SP de solo lectura); el rollback
de UI es revertir los cambios de control/evento vía las mismas tools MCP.

## Open Questions

(ninguna - los criterios de cálculo de las 3 alertas y la ubicación del control de novedades ya
quedaron resueltos arriba; lo único pendiente de verificar, el nombre exacto de la columna de
"confirmación del cliente", está tratado como riesgo con mitigación concreta, no como pregunta
abierta que cambie el alcance.)

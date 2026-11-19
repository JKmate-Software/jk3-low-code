## 1. Preparación

- [x] 1.1 Confirmar que `abm/misTicketsInterno` (COD_PROCESO_SISTEMA 170421179) sigue en inspección
  en este checkout (`tomar_formulario_inspeccion` si hiciera falta) y releer `form.json` en frío
  para confirmar que los IDs relevados en el proposal/design (`CONTROL_FORM_17042217`,
  `CONTROL_FORM_17042223` y sus hijos, `select-responsable`, `CONTROL_FORM_1704278`,
  `chk_modo_reducido`, `CONTROL_GRID_17042216_14`/`_5`) siguen existiendo tal cual — nadie más los
  tocó desde el relevamiento de este change.

## 2. Bandejas de trabajo: cards nuevas (D1, D2)

- [x] 2.1 En `eventos/170421179-FORM_SCRIPTS.js`: agregar las constantes `BANDEJAS_TRABAJO` y
  `BANDEJAS_CERRADOS` (mapeo card→`COD_RESULTADO_RECLAMO`, ver design.md D1) y el estado
  `bandejaActiva`/`mostrarCerrados` que reemplaza a `estadosFiltroActivos`/`colasFiltroActivas`.
- [x] 2.2 Reescribir `CONTROL_FORM_17042217` (hoy HTML fijo de 5 cards semanales) vía
  `modificar_control`: nuevo `TEXTO` con el markup de las 6 cards (8 en total, 2 cuando
  `mostrarCerrados`), manteniendo clases/estilos Bootstrap ya usados por el formulario (`card`,
  `stat-card`, `--card-accent`), sin copiar el diseño del mockup de referencia.
- [x] 2.3 En `FORM_SCRIPTS.js`: función que recalcula cantidad + alerta "N sin movimiento +7 días"
  por card a partir del mismo array que ya trae `cargarTickets()`, aplicada después de cualquier
  cambio de filtro (Responsable, Cliente, Prioridad, etc.) para que las cantidades coincidan con la
  grilla.
- [x] 2.4 Wire de click en cada card: `bandejaActiva = <card>` + marcar seleccionada; segundo click o
  botón "Ver todas" limpia `bandejaActiva`. Actualizar el predicado de `cargarTickets()` para filtrar
  por `bandejaActiva` cuando no es `null`.
- [x] 2.5 `compilar_y_previsualizar` y verificar en frío `form.json`/`form.html` (buscar
  `CONTROL_FORM_17042217` y confirmar el nuevo markup).

## 3. Eliminar mecanismo de badges y switch viejo (parte del punto 2 del pedido)

- [x] 3.1 `eliminar_control` sobre `badge-presupuesto-pendiente`, `badges-estado-dinamicos`
  (`#contenedor-badges-estado`), `BTN_CANCELADO_FINALIZADO` y `SWITCH_TODO_NINGUNO` (hijos de
  `CONTROL_FORM_17042223`).
- [x] 3.2 En `FORM_SCRIPTS.js`: quitar el código muerto asociado (`pintarBadges`,
  `ESTADOS_BADGE_DEFAULT`, los handlers de `SWITCH_TODO_NINGUNO`/`BTN_CANCELADO_FINALIZADO`) —
  conservar `cumpleColaTrabajo`/lo que siga usando la lógica de bandejas. `PROC_GET_ESTADOS_FILTRO`
  queda sin invocarse desde este formulario; no deslinkear la dependencia sin pedido explícito (igual
  que se dejó `PROC_GET_COLAS_TRABAJO_TICKETS` sin uso en la tarea 6.2 de
  `flc-estados-accionables-tickets`) — solo dejarlo anotado en el resumen final.
- [x] 3.3 `compilar_y_previsualizar` y verificar en frío que `CONTROL_FORM_17042223` quedó vacío o
  se elimina si no le queda ningún hijo útil (confirmar con `form.json` antes de decidir).

## 4. Selector "Mostrar: Abiertos | Cerrados"

- [x] 4.1 `crear_control` para el selector Abiertos/Cerrados (mismo patrón de control que ya usa el
  formulario para switches/botones existentes), ubicado donde estaba `BTN_CANCELADO_FINALIZADO`.
- [x] 4.2 En `FORM_SCRIPTS.js`: wire del selector a `mostrarCerrados`, limpiando `bandejaActiva` en
  cada cambio; `cargarTickets()` filtra por estado `FINALIZADO`/`CANCELADO` sí/no según
  `mostrarCerrados` antes de aplicar `bandejaActiva`. En Cerrados, orden por fecha de cierre más
  reciente.
- [x] 4.3 `compilar_y_previsualizar` y verificar en frío.

## 5. Panel "Más filtros" (D3)

- [x] 5.1 `crear_control` para el contenedor nuevo con el `<div class="collapse">` y el botón
  "Más filtros", como hijo de `CONTROL_FORM_17042222`.
- [x] 5.2 `mover_control` de `select-prioridad`, `select-tipo`, `select_agendado_a`,
  `filtro-fecha-desde`, `filtro-fecha-hasta`, `filtro-fecha-agenda` y `CONTROL_FORM_1704278` al nuevo
  contenedor.
- [x] 5.3 En `FORM_SCRIPTS.js`: agregar la opción "Más tiempo sin movimiento primero" a
  `CONTROL_FORM_1704278` y usarla como default cuando `mostrarCerrados = false`; contador de filtros
  ocultos activos actualizando el texto del botón ("Más filtros (N)").
- [x] 5.4 `compilar_y_previsualizar` y verificar en frío.

## 6. Responsable, Nro de ticket y Vista ampliada (D4)

- [x] 6.1 `modificar_control` sobre `select-responsable`: valor inicial "Todo el equipo" en vez del
  usuario logueado (revisar `eventos/170421179-FORM_ONLOAD.js` si el default se setea ahí).
- [x] 6.2 Revisar `eventos/170421179-17042320-INPUT_NRO_TICKET_KEYPRESS.js` y `_KEYUP.js`: confirmar
  o ajustar que un número exacto de ticket abre el ticket directamente.
- [x] 6.3 Invertir la semántica de `chk_modo_reducido` en `FORM_SCRIPTS.js` (pasa a representar
  "Vista ampliada", lógica invertida respecto a `modoReducido` actual), actualizar su `TITULO`/label
  vía `modificar_control`, forzar estado apagado en `FORM_ONLOAD` (sin leer ningún storage) y
  `mover_control` arriba de `GRID_MISTICKETS`.
- [x] 6.4 `compilar_y_previsualizar` y verificar en frío.

## 7. Columna "Próxima acción · Estado" (D5, D6)

- [x] 7.1 `modificar_control` sobre `CONTROL_GRID_17042216_14`: `TITULO` → "Próxima acción · Estado".
- [x] 7.2 En `eventos/170421179-17042216-GRID_MISTICKETS_ONPINTARCELDA.js` (o el archivo que resuelva
  esa columna): armar el HTML con el badge de acción (coloreado según bandeja, función nueva
  `getEstiloBandeja(codResultado)`, sin tocar `getEstiloEstado`) arriba y el estado en texto chico
  gris debajo. Confirmar que termina con `return valor;` (convención de `ONPINTARCELDA`).
- [x] 7.3 `eliminar_columna_grilla` sobre `CONTROL_GRID_17042216_5` (columna ESTADO).
- [x] 7.4 Releer el `form.html` compilado y recalcular el índice de columna que usa
  `.order([[10, direccion]])` en `FORM_SCRIPTS.js` (línea ~587) — no asumir el índice, contar las
  columnas reales tras eliminar `_5`.
- [x] 7.5 `compilar_y_previsualizar` y verificar en frío (confirmar que `CONTROL_GRID_17042216_5` ya
  no aparece y que `_14` tiene el nuevo título).

## 8. Formato de valores vacíos (D7)

- [x] 8.1 En `armarFilasGrilla()` (`FORM_SCRIPTS.js`): cambiar `claseSinAsignar`/`estiloSinAsignar`
  de azul+"SIN ASIGNAR" a gris+"—" para Prioridad, Cliente, Tipo sistema y Agenda.
- [x] 8.2 Agregar rama específica para Responsable vacío → "Sin responsable" en rojo (no "—").
- [x] 8.3 `compilar_y_previsualizar` y verificar en frío.

## 9. Verificación manual

- [ ] 9.1 Confirmar con el desarrollador (captura o descripción explícita) el comportamiento de
  click/selección/deselección de una card y del botón "Ver todas".
- [ ] 9.2 Confirmar que las cantidades de las cards coinciden con la grilla al filtrar por
  Responsable o Cliente.
- [ ] 9.3 Confirmar el panel "Más filtros" (apertura, contador de filtros ocultos activos) y el
  switch "Vista ampliada" (apagado al recargar la pantalla, sin persistencia).
- [ ] 9.4 Confirmar visualmente los valores vacíos ("—" gris, "Sin responsable" rojo) y la columna
  "Próxima acción · Estado" (badge por bandeja + estado en texto chico gris).

## 11. Ajustes post-feedback del desarrollador (2026-10-21)

- [x] 11.1 Estilo de card activa (borde + fondo tintado según familia de la bandeja) — se había
  perdido al reescribir `CONTROL_FORM_17042217` (la regla `.stat-card-filtro-activo` vivía en el
  `<style>` de las stat-cards viejas, eliminado junto con ellas). Reagregado en
  `#estilo-bandejas-trabajo`.
- [x] 11.2 Selector Abiertos/Cerrados: reemplazadas las clases Bootstrap `btn-outline-secondary`
  (fondo negro al activarse) por clases propias (`selector-mostrar-grupo`/`selector-mostrar-btn`,
  pill gris claro con blanco en la opción activa).
- [x] 11.3 "Vista ampliada" reubicado de control raíz aislado a la misma fila que `BTN_LIMPIAR` y el
  selector Abiertos/Cerrados (dentro de `CONTROL_FORM_17042223`); además restaurado el look de
  switch deslizante (el compilador aplica la `CLASE` "custom-switch" al `<input>` en vez de al
  `<div>` padre, se replicó el CSS de Bootstrap 4 `.custom-switch` manualmente scopeado por ID).
- [x] 11.4 Cards generales en vez de respetar Responsable/Cliente/Prioridad — ver D8 design.md:
  `PROC_GET_CONTEO_BANDEJAS` (`db-scripts/misTicketsInterno/aplicados/20261021-conteo-bandejas-trabajo-tickets.sql`,
  optimizado en `20261021-optimizar-conteo-bandejas-plan.sql`), webservice linkeado
  (`crear_webservice_desde_procedure`), `cargarConteoBandejas()` nuevo en `FORM_SCRIPTS.js`.
- [x] 11.5 Reordenadas las columnas de `GRID_MISTICKETS` vía `modificar_columna_grilla`
  (propiedad `POSICION`, no `ORDEN`): NRO · ASUNTO · CLIENTE · Próxima acción · Estado ·
  RESPONSABLE · TIPO · PRIORIDAD · ULTIMA AGENDA · ACTUALIZADO · ACCIONES. La columna PRESUPUESTO
  (`CONTROL_GRID_17042216_13`), que no entraba en el nuevo orden pedido, se dejó oculta
  (`OCULTA: 1`) en vez de eliminarla.
- [x] 11.6 Ajuste visual de la columna "Próxima acción · Estado" (`armarFilasGrilla` en
  `FORM_SCRIPTS.js`): el badge ya no se estira al ancho de la celda (`align-self:flex-start`,
  `width:auto`), padding `3px 10px`, `border-radius:50rem` (pill), `font-size:12px`,
  `font-weight:600`; el estado debajo con 4px de separación, `font-size:12px`, gris `#6B7280`,
  ambos alineados a la izquierda (nuevas clases `.celda-proxima-accion`/`.badge-proxima-accion`/
  `.estado-proxima-accion` en `#estilo-bandejas-trabajo`). Se agregó `formatoOracion()` para
  mostrar RESULTADO y ESTADO en formato oración ("Nuevo", "En trámite") en vez de mayúsculas —
  solo para mostrar: `el.ESTADO`/`el.COD_RESULTADO_RECLAMO` crudos, usados por `getEstiloEstado`
  y el filtro Abiertos/Cerrados de `cargarTickets`, no se tocan.
- [x] 11.7 Cambiado el default de "Ordenar por" en Abiertos (ajuste post-feedback 2026-10-22: "no me
  gusta que el orden por defecto sea el más antiguo"): se agregó la opción "Última actualización más
  reciente" (value="6") a `CONTROL_FORM_1704278` y pasó a ser el default cuando `mostrarCerrados =
  false`, reemplazando a "Más tiempo sin movimiento primero" (value="5", que sigue disponible en el
  select). En `cargarTickets()`, el branch de orden descendente por `FECHA_ULTIMA_ACTUALIZACION`
  (antes exclusivo de Cerrados) ahora también cubre `ordenSeleccionado === '6'`.
- [x] 11.8 Bug reportado por el desarrollador ("le pongo última actualización más reciente y me trae
  un ticket de hace 8 años que nadie actualizó"): `PROC_GET_TICKETS_ADMIN_PORTAL` hace
  `SELECT FIRST (:P_CANTIDAD) ... ORDER BY D.FECHA_ORDEN ASC/DESC` según `P_ORDEN_DESC` — el corte de
  `P_CANTIDAD=1000` se aplica en el servidor, ANTES de llegar al cliente. Con 1265 tickets abiertos en
  DESARROLLO (> 1000), la opción '6' mandaba `P_ORDEN_DESC=0` (ascendente) — el backend traía los 1000
  MÁS VIEJOS por `FECHA_ORDEN` (= `FECHA_ULTIMA_ACTUALIZACION`), y el sort descendente de
  `cargarTickets()` solo podía reordenar DENTRO de ese lote ya viejo, nunca ver los 265 tickets
  realmente más recientes. Fix: `P_ORDEN_DESC` para '6' pasa a `1` (`FORM_SCRIPTS.js`, línea del
  cálculo de `P_ORDEN_DESC`), igual que '1'/'3', para que el recorte de 1000 filas tome las más
  recientes primero.

## 10. Testing automatizado (Playwright)

- [ ] 10.1 `abm/misTicketsInterno` ya está en `playwright/formularios.json` — el spec genérico
  `playwright/specs/_smoke.spec.js` lo cubre (abre el formulario y responde sus controles) sin
  necesidad de un spec dedicado, porque ningún punto de este change agrega un paso previo (solapa,
  modal) que el genérico no pueda inferir. Correr `npm test -- -g "misTicketsInterno"` después de
  compilar para confirmar que el smoke sigue en verde — recordar que un verde no valida el
  comportamiento de negocio de las cards/filtros (eso lo cubre la sección 9).

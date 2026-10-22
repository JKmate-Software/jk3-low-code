## Context

`abm/misTicketsInterno` filtra hoy en el cliente (`cargarTickets()` trae hasta 1000 filas de
`PROC_GET_TICKETS_ADMIN_PORTAL`, que ya devuelve `COD_RESULTADO_RECLAMO` crudo — no texto, ver
`flc-estados-accionables-tickets` tarea 6.1) y arma la grilla con **DataTables** sobre
`#GRID_MISTICKETS table` (`$('#GRID_MISTICKETS table').DataTable()`, con un botón de orden fijo a la
columna de índice 10, `.order([[10, direccion]])`).

El filtro por estado/resultado vive hoy en dos `Set` globales (`estadosFiltroActivos`,
`colasFiltroActivas`, `FORM_SCRIPTS.js` ~L130) alimentados por los badges de
`#contenedor-badges-estado` y por `SWITCH_TODO_NINGUNO`/`BTN_CANCELADO_FINALIZADO`. Las 5 cards
actuales (`CONTROL_FORM_17042217`) son HTML fijo con métricas semanales, sin relación con esos Sets.
El color de cada badge de ESTADO sale de `getEstiloEstado(...)` (línea ~869), pensado para texto de
ESTADO, no para agrupar por bandeja de resultado.

Ver `proposal.md` para el motivo y el alcance completo; este documento cubre solo el cómo.

## Goals / Non-Goals

**Goals:**
- Reemplazar el modelo de filtro de dos `Set` (estado + cola) por un modelo de un solo filtro
  excluyente: `bandejaActiva` (una de las 6/2 bandejas, o `null` = todas) + `mostrarCerrados`
  (booleano).
- Reusar `PROC_GET_TICKETS_ADMIN_PORTAL` y `cargarTickets()` tal cual existen — las cards y la
  grilla leen del mismo array ya traído, ninguna hace su propia llamada a webservice.
- Mantener DataTables como motor de la grilla (no se reemplaza por otra librería).

**Non-Goals:**
- No se toca el catálogo `RESULTADOS_RECLAMOS`/`ESTADOS_RECLAMOS` (ya completo).
- No se persiste "Vista ampliada" entre sesiones (decisión explícita del desarrollador).
- No se migra `PROC_GET_TICKETS_ADMIN_PORTAL` a filtrar server-side — sigue trayendo hasta 1000 filas
  y filtrando en el cliente, igual que hoy.

## Decisions

**D1 — Mapeo card→resultado como tabla JS literal, por código.**
```js
const BANDEJAS_TRABAJO = {
  PARA_REVISAR:        { titulo: 'Para revisar',         resultados: [11] },
  PARA_PRESUPUESTAR:   { titulo: 'Para presupuestar',     resultados: [18, 13] },
  PARA_AGENDAR:        { titulo: 'Para agendar',          resultados: [12] },
  EN_GESTION:          { titulo: 'En gestión',            resultados: [14] },
  A_FACTURAR:          { titulo: 'A facturar',             resultados: [15] },
  ESPERANDO_CLIENTE:   { titulo: 'Esperando al cliente',  resultados: [8, 19, 17], gris: true },
};
const BANDEJAS_CERRADOS = {
  FINALIZADOS: { titulo: 'Finalizados', resultados: [5, 16] },
  CANCELADOS:  { titulo: 'Cancelados',  resultados: [100, 7] },
};
```
Alternativa descartada: traer el mapeo desde una nueva tabla/SP. Se descarta porque el catálogo ya
es estable (consolidado por `flc-reordenar-estados-acciones-tickets`) y agregar una tabla solo para
esto violaría "no tocar el modelo de datos" del alcance sin necesidad real — si el catálogo vuelve a
cambiar, se edita esta constante.

**D2 — Reemplazar `estadosFiltroActivos`/`colasFiltroActivas` por `bandejaActiva` + `mostrarCerrados`.**
Se elimina el bloque de Sets y toda la lógica de "badge acumulable" (líneas ~130-530 de
`FORM_SCRIPTS.js`: `ESTADOS_BADGE_DEFAULT`, `pintarBadges`, `cumpleColaTrabajo` se adapta, no se
borra — sigue resolviendo si un ticket pertenece a una bandeja). `cargarTickets()` filtra por
`mostrarCerrados` primero (estado `FINALIZADO`/`CANCELADO` sí/no) y, si `bandejaActiva` no es `null`,
por pertenencia a esa bandeja. Cambiar `mostrarCerrados` limpia `bandejaActiva` (regla del punto 2
del pedido).

**D3 — Panel "Más filtros": nuevo contenedor + Bootstrap collapse, controles existentes reubicados.**
Se crea un control contenedor nuevo (`COD_TIPO_CONTROL` 10, como `CONTROL_FORM_17042223`) con un
`<div class="collapse">` (Bootstrap 5, ya usado en el formulario vía `data-bs-toggle` en las cards) y
un botón que lo togglea. Los controles `select-prioridad`, `select-tipo`, `select_agendado_a`,
`filtro-fecha-desde`, `filtro-fecha-hasta`, `filtro-fecha-agenda` y `CONTROL_FORM_1704278` (Ordenar
por) se **reubican** dentro con `mover_control` — no se recrean. Alternativa descartada: ocultar con
`display:none` sin reparentar. Se descarta porque el layout `RESPONSIVE` (CLAUDE.md) asume que el
contenedor padre controla el grid de columnas; mezclar visibilidad por CSS con el grid de
`CONTROL_FORM_17042222` complica el `col-md-3` de cada uno al colapsar/expandir.

**D4 — "Vista ampliada": mismo control `chk_modo_reducido`, semántica invertida solo en JS.**
No se crea un control nuevo ni se renombra el `ID` (evita reescribir sus 2 eventos ya existentes,
`CHANGE` y el uso de `.is(':checked')` en `armarFilasGrilla`/`renderizarGrillaTickets`). Se invierte
la condición (`modoReducido` pasa a ser `!$('#chk_modo_reducido').is(':checked')`), se cambia el
`TITULO`/label a "Vista ampliada", se fuerza `checked=false` en `FORM_ONLOAD` (sin leer ningún
storage) y se reubica con `mover_control` arriba de `GRID_MISTICKETS`.

**D5 — Columna unificada reusa `CONTROL_GRID_17042216_14` (ACCION), elimina `_5` (ESTADO).**
Se renombra el `TITULO` de `_14` a "Próxima acción · Estado" y su `ONPINTARCELDA` arma el HTML con
badge (arriba) + estado en texto chico gris (abajo), leyendo `COD_RESULTADO_RECLAMO` y `ESTADO` de
la misma fila. Se elimina `_5` con `eliminar_columna_grilla`. **Riesgo real**: el botón de orden
manual en `FORM_SCRIPTS.js:587` usa un índice de columna fijo (`.order([[10, direccion]])`) — al
sacar una columna, todo índice posterior a la posición de `_5` corre un lugar; la task de
implementación debe releer el `form.html` compilado y recalcular ese índice (no asumir "9" a ojo).

**D6 — Color de badge por bandeja, función nueva separada de `getEstiloEstado`.**
`getEstiloEstado(ESTADO)` sigue existiendo para otros usos (no se toca), pero no sirve para colorear
por bandeja (una bandeja agrupa resultados de más de un ESTADO, ej. "Esperando al cliente" mezcla
`RESUELTO` y `ESPERANDO SU RESPUESTA`). Se agrega `getEstiloBandeja(codResultado)` que resuelve la
bandeja del resultado (buscando en `BANDEJAS_TRABAJO`/`BANDEJAS_CERRADOS`) y devuelve su color fijo;
la paleta exacta (6 colores + gris para "Esperando al cliente") se define al implementar, reusando
los acentos `--card-accent` que ya usan las cards actuales (`#1D8040`, `#F39C12`, `#1C5FAE`,
`#FE504B`, `#8E44AD` + uno nuevo), sin inventar un sistema de diseño nuevo.

**D7 — Vacíos: cambiar las constantes de `armarFilasGrilla`, no la lógica.**
`claseSinAsignar`/`estiloSinAsignar` (hoy azul + "SIN ASIGNAR") pasan a gris + "—"; se agrega una
rama aparte solo para `RESPONSABLE` vacío → rojo + "Sin responsable". El resto de columnas
(`PRIORIDAD`, `CLIENTE`, `TIPO_SISTEMA`, `AGENDA`) sigue el mismo camino gris que ya comparten hoy.

**D8 — Cards generales vía `PROC_GET_CONTEO_BANDEJAS` (ajuste post-feedback, 2026-10-21).**
Se reemplaza D1/D2 en cuanto a las CANTIDADES de las cards (el mapeo card→`COD_RESULTADO_RECLAMO`
de D1 no cambia): las cards ya no cuentan sobre el array que trae `cargarTickets()` (tope
`P_CANTIDAD=1000`), sino que llaman a un SP nuevo (`PROC_GET_CONTEO_BANDEJAS`, `GROUP BY
COD_RESULTADO_RECLAMO` con `COUNT`/`SUM` agregados en la base, parámetro único
`P_MOSTRAR_CERRADOS`) que devuelve el conteo real del sistema, sin el tope de 1000 y sin filtro de
Responsable/Cliente/Prioridad — solo Abiertos/Cerrados. Motivo: con más de 1000 tickets en el
sistema, el conteo sobre el array truncado mostraba números muy por debajo del real (ej. "En
gestión: 1" cuando el total era 1263), confuso para el operador. Se llama una sola vez al cargar la
pantalla y cada vez que cambia el selector Abiertos/Cerrados — no en cada cambio de filtro de
grilla, ya que esos filtros no afectan el conteo general.

**Riesgo real encontrado y corregido**: la primera versión del SP (sin `PLAN` explícito en el
`NOT EXISTS` correlacionado sobre `DET_RECLAMOS_CLIENTES`, a diferencia de
`PROC_GET_TICKETS_ADMIN_PORTAL` que sí lo tiene) quedó colgada en producción — confirmado con
llamadas que nunca resolvieron tras 20+ segundos. Corregido agregando
`PLAN (D2 INDEX (PK_DET_RECLAMOS_CLIENTES))` dentro de esa subconsulta, igual que el SP original.

## Risks / Trade-offs

- **[Riesgo] Reordenar/eliminar una columna de grilla rompe el índice fijo del botón de orden
  manual** → Mitigación: D5 lo señala explícitamente como task a verificar releyendo el `form.html`
  compilado, no a ojo.
- **[Riesgo] `mover_control` reubica controles que hoy están dentro de `CONTROL_FORM_17042222` junto
  a los que quedan visibles** → Mitigación: `compilar_y_previsualizar` + lectura en frío de
  `form.json`/`form.html` después de cada tanda de `mover_control` (protocolo ya obligatorio del
  repo), no solo al final.
- **[Trade-off] Sin persistencia de "Vista ampliada"**: el operador vuelve a ver la vista reducida
  en cada carga de la pantalla, aunque la haya cambiado antes. Aceptado explícitamente por el
  desarrollador para no tocar modelo de datos ni agregar `localStorage` como mecanismo nuevo.
- **[Riesgo] Quitar el mecanismo de badges que `flc-estados-accionables-tickets` (tarea 6.2) acaba
  de poner en producción** puede sorprender a un operador que ya se acostumbró a los badges →
  Mitigación: ya es una decisión explícita del desarrollador (ver proposal.md "Impact"), no una
  casualidad; queda documentada la relación entre ambos changes.

## Migration Plan

Sin datos que migrar (sin cambios de esquema). Despliegue: una sola tanda de cambios estructurales
sobre `abm/misTicketsInterno` (eliminar controles viejos, crear/mover los nuevos, editar eventos
existentes), seguida de `compilar_y_previsualizar` y verificación en frío. Sin mecanismo de rollback
formal más allá de deshacer los mismos pasos (no hay script de BD que revertir).

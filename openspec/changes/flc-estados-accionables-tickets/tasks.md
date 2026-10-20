## 1. Preparación

- [ ] 1.1 Tomar en inspección (`tomar_formulario_inspeccion`) los 3 formularios de esta pasada: `abm/dashboardTicketsInterno`, `abm/misTicketsInterno`, `abm/detalleTicketInterno`.
- [ ] 1.2 En `abm/detalleTicketInterno`, localizar el control/evento real que invoca hoy `PROC_CERRAR_TICKET_PORTAL` (el `FORM_ONLOAD` que reportó `JKMT_DONDE_SE_USA` puede ser un falso positivo de búsqueda de texto — confirmar contra `form.json`/`eventos/` reales antes de modificar el procedure). No hace falta agregar ningún control nuevo en este formulario en esta pasada.
- [ ] 1.3 Confirmar con el desarrollador el nombre/carpeta exacta en `db-scripts/` para los scripts de este change (toca varios formularios a la vez — no asumir, ver `db-scripts/README.md`).

## 2. Catálogo de base de datos (estados y resultados)

- [ ] 2.1 Escribir script en `db-scripts/<carpeta confirmada en 1.3>/pendientes/` con el `INSERT` en `ESTADOS_RECLAMOS` para `PENDIENTE DE CONFIRMACIÓN DEL CLIENTE` (`FINALIZADO=0`, `EN_TRAMITE=0`, `INICIADO=0`), confirmando el próximo `COD_ESTADO_RECLAMO` libre al momento de aplicar (era 9 al momento del explore).
- [ ] 2.2 Escribir script con los 7 `INSERT` en `RESULTADOS_RECLAMOS`: `PARA REVISAR`, `PARA AGENDAR`, `PARA ENVIAR PRESUPUESTO`, `EN GESTIÓN` (bajo `EN TRÁMITE`); `A FACTURAR`, `FACTURADO` (bajo `FINALIZADO` — `FACTURADO` no tiene ningún camino para asignarse hasta la próxima pasada, se crea igual para no reabrir el catálogo después); `PENDIENTE DE CONFIRMACIÓN DEL CLIENTE` (bajo el estado nuevo de 2.1) — confirmando próximos `COD_RESULTADO_RECLAMO` libres (era 12 en adelante al momento del explore) y replicando las demás columnas (`COD_SECTOR_DERIVADO`, etc.) según el patrón de las filas existentes.
- [ ] 2.3 Escribir script con el alta de la macro de configuración `TICKCIERREFACT` apuntando al `COD_RESULTADO_RECLAMO` de `A FACTURAR` (mismo mecanismo donde viven hoy `TICKCIERRE`/`CATMENTICK` — confirmar tabla y longitud máxima del nombre de macro antes de escribir el script).
- [ ] 2.4 Mostrarle los 3 scripts al desarrollador, esperar confirmación explícita, ejecutarlos (o pedir que los ejecute), y mover cada uno a `aplicados/` con prefijo `AAAAMMDD-`.

## 3. Backend: cierre decide facturación

- [ ] 3.1 Escribir script con el nuevo procedure privado `PRV_CERRAR_RECLAMO(P_COD_RECLAMO, P_COD_USUARIO, P_MOTIVO)`: extrae la lógica actual de `PROC_CERRAR_TICKET_PORTAL` (buscar resultado vía macro, insertar hito, marcar `EVENTOS.REALIZADO=1`) y agrega la decisión `TICKCIERRE` vs `TICKCIERREFACT` según si hay un presupuesto `APROBADO=1` en `RECLAMOS_COMPROBANTES` sin comprobante `TIPOS_COMPROBANTES.IVA_VENTAS=1` vinculado.
- [ ] 3.2 En el mismo script (o uno aparte, documentado como modificación), reescribir `PROC_CERRAR_TICKET_PORTAL` para que, tras sus validaciones existentes (motivo obligatorio, `DE_CREAR=1`, ticket no cerrado), delegue en `PRV_CERRAR_RECLAMO` — conservando firma y campos de salida idénticos (riesgo MEDIO ya evaluado con `JKMT_DONDE_SE_USA`).
- [ ] 3.3 Mostrarle los scripts de 3.1-3.2 al desarrollador, esperar confirmación explícita, ejecutarlos (o pedir que los ejecute), y mover cada uno a `aplicados/` con prefijo de fecha. No se crea ningún webservice nuevo en esta tarea (`PROC_CERRAR_TICKET_PORTAL` ya está expuesto y linkeado).

## 4. Migración de tickets activos existentes

- [ ] 4.1 Escribir script que, para cada reclamo cuyo último hito tiene resultado `EN TRÁMITE` genérico, `INICIADO`, `INICIADO Y EN TRÁMITE` o `A PRESUPUESTAR`, inserte un hito nuevo (`MENSAJES_CLIENTES` + `DET_RECLAMOS_CLIENTES`, set-based) con resultado `EN GESTIÓN` — nunca `UPDATE` sobre el historial existente (ver design.md).
- [ ] 4.2 Mostrarle el script al desarrollador, esperar confirmación explícita, ejecutarlo (o pedir que lo ejecute), y moverlo a `aplicados/` con prefijo de fecha.
- [ ] 4.3 Verificar con una consulta de solo lectura que ningún ticket activo quedó con último resultado en los 4 valores viejos tras la migración.

## 5. Dashboard interno (`abm/dashboardTicketsInterno`)

- [ ] 5.1 Crear los 7 controles de contador (`crear_control`) con sus eventos (`crear_evento_control`), cada uno consultando el criterio correspondiente (ver spec `dashboard_tickets_interno/colas-de-trabajo-tickets`) — incluye "A facturar", que va a mostrar tickets acumulados sin forma de resolverlos desde la UI hasta la próxima pasada (comportamiento esperado, ver design.md).
- [ ] 5.2 Implementar la navegación de cada contador hacia `abm/misTicketsInterno` pasando el filtro de cola de trabajo correspondiente.
- [ ] 5.3 `compilar_y_previsualizar` y verificar en frío `form.json`/`form.html` (releer el archivo, buscando los IDs de los controles nuevos).

## 6. Lista interna (`abm/misTicketsInterno`)

- [ ] 6.1 Agregar el parámetro de entrada y la lógica de filtro por cola de trabajo (`modificar_control`/`crear_evento_formulario` según corresponda, a definir tras inspeccionar el formulario real — ver spec `mis_tickets_interno/filtro-por-cola-de-trabajo`).
- [ ] 6.2 `compilar_y_previsualizar` y verificar en frío.

## 7. Testing automatizado (Playwright)

- [ ] 7.1 `playwright/specs/dashboardTicketsInterno.spec.js` (nuevo): casos para los 7 contadores (valor correcto según datos de prueba) y su navegación filtrada hacia `misTicketsInterno`.
- [ ] 7.2 `playwright/specs/misTicketsInterno.spec.js` (nuevo): caso de lista filtrada por cada cola de trabajo, caso de acceso sin filtro.
- [ ] 7.3 `playwright/specs/detalleTicketInterno.spec.js` (nuevo): cierre de un ticket sin presupuesto se comporta igual que hoy (resultado de cierre normal); cierre de un ticket con presupuesto aprobado sin factura pasa a resultado `A FACTURAR` y aparece en el contador correspondiente del dashboard.

## 8. Verificación manual

- [ ] 8.1 Verificación manual con el desarrollador (captura o descripción explícita): confirmar visualmente en el portal cliente real que el estado consolidado "EN TRÁMITE" reemplaza al trío viejo (INICIADO/EN TRÁMITE/INICIADO Y EN TRÁMITE/A PRESUPUESTAR ya no aparecen para tickets nuevos).

## 9. Fuera de alcance — próxima pasada

No crear tareas para esto ahora; queda documentado para cuando se retome (ver proposal.md "Fuera de alcance de esta pasada"):
- Botón "Vincular factura" en `abm/detalleTicketInterno` (`PROC_VINC_FACTURA_TICKET`, reusando `PROC_ASOC_PRESUPUESTO_RECLAMO` + `PROC_INSERT_MENSAJE_RECLAMO`).
- Botón "Confirmar resolución" en `abm/detalleTicket` (`PROC_CONF_RESOL_TICKET_PORTAL`, delegando en `PRV_CERRAR_RECLAMO`).

## Context

`abm/detalleTicketInterno` (`JK3-ADA/Forms/170421176-detalleTicketInterno`) ya lista los
presupuestos de un ticket en `cargarPresupuesto()` (`eventos/170421176-FORM_SCRIPTS.js`), llamada
desde `recargarPresupuesto()` que ejecuta `PROC_GET_PRES_TICKET_PORTAL`. Esa función arma una
tarjeta por presupuesto pero no guarda los datos de cada presupuesto en ningún diccionario
accesible por clave, ni tiene botón de descarga.

`abm/detalleTicket` (`JK3-ADA/Forms/170421168-detalleTicket`, lado cliente) ya resuelve exactamente
este problema: `cargarPresupuesto()` guarda cada presupuesto en `datosPresupuesto[claveUnica]`
(`claveUnica = ${COD_TALONARIO}_${NRO_COMPROBANTE}`) y el botón `icon-download` llama a
`verFactura(claveUnica)`, que ejecuta `generarFiltro()` →
`insertTablaTempFiltroCompAdicional` → `PROC_GET_FORMATO_COMPROBANTE` →
`procesarDestinoReporte(resultados)`. Ver proposal.md - Why / What Changes.

## Goals / Non-Goals

**Goals:**
- Que el botón de descarga y el flujo de generación del PDF en `detalleTicketInterno` sean un
  calco funcional del que ya existe en `detalleTicket` — mismo patrón de clave, mismos
  webservices, mismo manejo de error.
- Declarar en `dependencias/dependencias.json` de `detalleTicketInterno` los webservices que hoy le
  faltan para este flujo y que sí están claramente declarados del lado cliente.

**Non-Goals:**
- No se rediseña el layout ni el estilo de la tarjeta de presupuesto interna (badges de estado,
  importe, etc.) — solo se agrega el botón de descarga y su lógica asociada.
- No se toca `abm/detalleTicket` ni su `verFactura()` — es la referencia, no el objetivo del
  cambio.
- No se crea ningún control nuevo vía tools MCP: el listado de presupuestos ya es HTML dinámico
  generado por JS dentro de un control existente (`contenedor-presupuesto`); todo el cambio es
  edición del `.js` del evento `SCRIPT`/`FORM_SCRIPTS` ya existente.

## Decisions

- **Reusar el mismo nombre de clave (`${COD_TALONARIO}_${NRO_COMPROBANTE}`) y el mismo nombre de
  función (`verFactura`)** que ya usa `detalleTicket`, en vez de inventar una convención propia
  para `detalleTicketInterno`. Un mismo patrón entre las dos pantallas hermanas reduce el costo de
  mantenimiento futuro (un desarrollador que ya conoce el flujo del cliente reconoce el mismo
  código del lado interno). Alternativa descartada: nombrar la función distinto
  (`descargarComprobantePresupuesto`) para "dejar en claro" que es la versión interna — se
  descarta porque no aporta valor y rompe la simetría entre ambos formularios.
- **Declarar `insertTablaTempFiltroCompAdicional` y `PROC_GET_FORMATO_COMPROBANTE` como
  dependencias nuevas** de `detalleTicketInterno` vía la tool MCP `linkear_webservice_formulario`
  (o la que corresponda para linkear un webservice ya existente sin volver a crearlo), mostrando
  antes la tabla de detección y pidiendo confirmación explícita — regla estándar del repo para
  dependencias faltantes detectadas por indicio concreto (acá el indicio es que el flujo de
  `verFactura()` los necesita, y aparece igual de nombre en el lado cliente).
- **No declarar `generarFiltro` como dependencia nueva**, replicando tal cual el estado actual de
  `detalleTicket` (donde tampoco está declarado pese a usarse). Se asume que es un webservice
  público/global disponible sin necesidad de linkeo explícito, ya que del lado cliente funciona
  sin esa declaración. Si al aplicar el cambio la llamada a `generarFiltro` fallara en
  `detalleTicketInterno` por no estar disponible, ese es el primer punto a revisar (ver Riesgos).

## Risks / Trade-offs

- [`generarFiltro` no es en realidad un webservice global/público sino que "funciona" en
  `detalleTicket` por alguna configuración o linkeo indirecto no evidente en
  `dependencias.json`] → Mitigación: al aplicar el cambio, probar el botón de descarga en un
  presupuesto real antes de dar la tarea por terminada; si `generarFiltro` falla, recién ahí
  declararlo como dependencia nueva (mismo procedimiento de confirmación que los otros dos
  webservices) en vez de asumirlo de antemano.
- [`procesarDestinoReporte` podría no estar cargado/disponible en el contexto JS de
  `detalleTicketInterno` si es una función que depende de algún include específico del lado
  cliente] → Mitigación: mismo chequeo que ya hace `verFactura()` en el cliente
  (`typeof procesarDestinoReporte === "function"`) antes de invocarla, y validar en la prueba
  manual del apply que efectivamente abre/descarga el PDF.

## Open Questions

- Si `generarFiltro` termina requiriendo un linkeo explícito para funcionar en
  `detalleTicketInterno`, sería indicio de que tampoco está bien declarado en `detalleTicket` — no
  bloquea esta propuesta (no cambia alcance ni criterios de aceptación), pero vale mencionárselo al
  desarrollador como hallazgo aparte al cerrar la tarea.

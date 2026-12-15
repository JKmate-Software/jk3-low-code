## 1. Dependencias faltantes

- [x] 1.1 Mostrarle al desarrollador la tabla de dependencias detectadas como faltantes en
      `JK3-ADA/Forms/170421176-detalleTicketInterno/dependencias/dependencias.json`
      (`insertTablaTempFiltroCompAdicional` y `PROC_GET_FORMATO_COMPROBANTE`, ya linkeadas en
      `170421168-detalleTicket` y necesarias para el flujo de `verFactura()`) y esperar
      confirmación explícita antes de linkear nada.
- [x] 1.2 Con la confirmación obtenida, linkear `insertTablaTempFiltroCompAdicional` y
      `PROC_GET_FORMATO_COMPROBANTE` al formulario `170421176-detalleTicketInterno` vía la tool MCP
      correspondiente (`linkear_webservice_formulario` u equivalente para un webservice ya
      existente) y verificar que ambos aparecen en `dependencias/dependencias.json` tras
      refrescarlo.

## 2. Implementación JS — `abm/detalleTicketInterno`

- [x] 2.1 En `eventos/170421176-FORM_SCRIPTS.js`, modificar `cargarPresupuesto(datos)` para guardar
      cada presupuesto en un diccionario `datosPresupuesto[claveUnica]` (con
      `claveUnica = \`${pres.COD_TALONARIO}_${pres.NRO_COMPROBANTE}\``, replicando
      `170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`), agregando el `return`/`if` de
      resguardo si `COD_TALONARIO`/`NRO_COMPROBANTE` vienen nulos — verificar con
      `console.log(datosPresupuesto)` en una carga de prueba que el diccionario queda poblado con
      una entrada por presupuesto.
- [x] 2.2 Agregar el botón `icon-download` a la plantilla HTML de cada tarjeta de presupuesto
      dentro de `cargarPresupuesto()`, con `onclick="verFactura('${claveUnica}')"` (mismo patrón de
      clases que el botón de `detalleTicket`, adaptado a los estilos ya usados en esta tarjeta
      interna) — verificar en `form.html` tras compilar (si aplica) o en la vista previa del
      formulario que el botón se renderiza en cada presupuesto listado.
- [x] 2.3 Agregar en `eventos/170421176-FORM_SCRIPTS.js` la función `generarFiltro()` (idéntica a la
      de `detalleTicket`: `WebserviceJKMT.Ejecutar("generarFiltro", {}, ...)` síncrono) y la función
      `verFactura(cod)` (recupera `datosPresupuesto[cod]`, valida `COD_TALONARIO`, encadena
      `insertTablaTempFiltroCompAdicional` → `PROC_GET_FORMATO_COMPROBANTE` con
      `USA_SEMITEMPORAL: 1`, maneja `RESULTADO == "0"` con `BSAlert` de error, y en éxito llama
      `procesarDestinoReporte(resultados)` si existe como función) — verificar leyendo el archivo
      guardado que ambas funciones quedaron declaradas en `SCRIPT` (no dentro de un handler de
      evento puntual).

## 3. Verificación funcional

- [x] 3.1 Testing con Claude in Chrome: abrir `abm/detalleTicketInterno` de un ticket real con al
      menos un presupuesto asociado, hacer click en el botón de descarga y confirmar que el PDF del
      comprobante se abre/descarga correctamente — si `generarFiltro` fallara por no estar
      disponible sin linkeo explícito (ver design.md - Risks), volver a la tarea 1 y repetir el
      mismo procedimiento de tabla + confirmación para linkearlo también.
      Verificado manualmente por el desarrollador sobre el ticket #74818 (instancia CREAR):
      el PDF abre en otra pestaña. `generarFiltro` funcionó sin necesidad de linkeo explícito (no
      hizo falta repetir la tarea 1). Se detectó y corrigió en el camino que `procesarDestinoReporte`
      (y `MostrarReporte`) NO son funciones globales de la plataforma como asumía el proposal —
      estaban definidas solo en `170421168-detalleTicket` y hubo que replicarlas también acá; ver
      nota para design.md al archivar.
- [x] 3.2 Verificación manual: confirmar con el desarrollador (captura o descripción explícita) que
      el botón se ve y funciona igual para presupuestos en los tres estados
      (`Pendiente de aprobacion`, `Aprobado`, `Rechazado`).
      Confirmado por el desarrollador SOLO para `Pendiente de aprobacion` (los dos presupuestos del
      ticket #74818). La instancia CREAR no tiene presupuestos en estado `Aprobado` ni
      `Rechazado` (`RECLAMOS_COMPROBANTES` sin filas con `APROBADO IN (0,1)`) — el desarrollador
      confirmó explícitamente que no se probaron esos dos estados. El código es idéntico para los
      tres estados (mismo `colorClass`/`claveUnica` que ya maneja `detalleTicket` en producción),
      pero queda sin confirmación visual real de Aprobado/Rechazado en este ciclo.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar o crear `playwright/specs/detalleTicketInterno.spec.js` agregando un caso que
      abra el detalle de un ticket interno con un presupuesto asociado, haga click en el botón de
      descarga y verifique que se dispara la descarga/apertura del comprobante (o que
      `PROC_GET_FORMATO_COMPROBANTE` se invoca con los parámetros esperados, según lo que el spec
      existente ya permita interceptar).
      Agregado el describe "descarga de comprobante de presupuesto" (mismo patrón E2E con datos
      reales que `consultas_reversiones.spec.js`: ticket real #74818 de la instancia CREAR, sin
      mockear PROC_GET_PRES_TICKET_PORTAL/insertTablaTempFiltroCompAdicional/
      PROC_GET_FORMATO_COMPROBANTE). Verifica que se invoca PROC_GET_FORMATO_COMPROBANTE con
      USA_SEMITEMPORAL=1 y que se abre un popup nuevo. Corrido con `npm test --
      specs/detalleTicketInterno.spec.js` (toolchain externo): 11/11 tests pasan, incluido el
      nuevo.

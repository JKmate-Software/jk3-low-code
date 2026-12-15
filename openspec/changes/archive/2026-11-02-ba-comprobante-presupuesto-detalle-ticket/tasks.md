## 1. abm/detalleTicket (170421168) — comprobante e importe en la tarjeta de presupuesto

- [x] 1.1 Editar `cargarPresupuesto()` en `eventos/170421168-FORM_SCRIPTS.js` (línea ~127-178) para
      incluir `NRO_COMPROBANTE` e `IMPORTE` en el HTML de la tarjeta de presupuesto, para todo
      `ESTADO_PRESUPUESTO`, sin alterar la condición existente que muestra "Por favor, revise y
      confirme para continuar." solo cuando `ESTADO_PRESUPUESTO === "Pendiente de aprobacion"`.
- [x] 1.2 Correr `compilar_y_previsualizar` sobre el formulario `170421168-detalleTicket` y verificar
      `exitoso: true`; releer en frío `form.html` buscando el bloque de `cargarPresupuesto()` para
      confirmar que el cambio se compiló.

## 2. abm/detalleTicketInterno (170421176) — condicionar texto de confirmación al estado Pendiente

- [x] 2.1 Editar `cargarPresupuesto()` en `eventos/170421176-FORM_SCRIPTS.js` (línea ~428-481) para
      separar el texto "Por favor revisa y confirma para continuar." del bloque de
      `NRO_COMPROBANTE` + `IMPORTE`, condicionándolo a `ESTADO_PRESUPUESTO === "Pendiente de
      aprobacion"` (mismo criterio que `abm/detalleTicket`), sin afectar el resto de la tarjeta
      (botones Aprobar/Rechazar, botón de descarga).
- [x] 2.2 Correr `compilar_y_previsualizar` sobre el formulario `170421176-detalleTicketInterno` y
      verificar `exitoso: true`; releer en frío `form.html` buscando el bloque de
      `cargarPresupuesto()` para confirmar que el cambio se compiló.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar o crear `playwright/specs/detalleTicket.spec.js` con un caso que verifique, para
      un presupuesto Pendiente de aprobación, Aprobado y Rechazado, que la tarjeta muestra
      `NRO_COMPROBANTE` e `IMPORTE`, y que el texto "revise y confirme para continuar" aparece solo
      en el caso Pendiente.
- [x] 3.2 Actualizar o crear `playwright/specs/detalleTicketInterno.spec.js` con un caso equivalente
      que verifique, para un presupuesto Pendiente de aprobación, Aprobado y Rechazado, que la
      tarjeta muestra `NRO_COMPROBANTE` e `IMPORTE`, y que el texto "revisa y confirma para
      continuar" aparece solo en el caso Pendiente.

## 4. Verificación manual

- [x] 4.1 Confirmar visualmente contra un ticket real con presupuesto Aprobado o Rechazado (ej.
      `COD_TALONARIO 108`, `NRO_COMPROBANTE P-0001-00000059`, usado en el análisis de la tarea 6563)
      que ambos formularios muestran comprobante + importe sin el texto de confirmación — captura o
      descripción explícita a confirmar por el desarrollador.

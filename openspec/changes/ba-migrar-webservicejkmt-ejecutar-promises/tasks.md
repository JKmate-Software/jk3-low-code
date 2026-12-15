## 1. Confirmación de alcance

- [ ] 1.1 Re-grepear `eventos/*.js` de cada formulario montado en esta instancia buscando
      `WebserviceJKMT.Ejecutar(` y confirmar que la lista de `proposal.md` - Impact sigue vigente
      (el relevamiento previo vino de un filesystem virtual con resultados parcialmente
      intermitentes entre corridas) - verificar comparando contra el listado de
      `JK3-ADA/Forms/` montado en disco.
- [ ] 1.2 Confirmar específicamente si `agendaEventoTickets` y `misTicketsInterno` tienen usos
      reales de `WebserviceJKMT.Ejecutar` con firma clásica en su carpeta `eventos/` (detectados en
      una corrida pero no en otra) - verificar leyendo cada archivo `.js` de esa carpeta.

(Sección 2 — `administrador_proyectos` — eliminada: excluida del alcance a pedido del
desarrollador, ver `proposal.md` - Impact.)

## 3. misTickets

- [ ] 3.1 Migrar `eventos/170421172-FORM_SCRIPTS.js` y `eventos/170421172-FORM_ONLOAD.js` a la
      firma Promise siguiendo el mismo patrón (función async en `SCRIPT`, evento como disparador
      simple, `try/catch` por llamada migrada).
- [ ] 3.2 Ejecutar `compilar_y_previsualizar` para `misTickets` y verificar `exitoso: true`, luego
      releer en frío `form.json`/`form.html` de los controles tocados.

## 4. detalleTicket

- [ ] 4.1 Migrar `eventos/170421168-FORM_SCRIPTS.js` y `eventos/170421168-FORM_ONLOAD.js`,
      prestando atención especial al callsite con `asincrono: false` (~línea 2032): identificar
      quién llama a esa función y, si el llamador depende de un valor de retorno síncrono,
      migrar también esa cadena de llamadores a `await` (ver Risks de `design.md`).
- [ ] 4.2 Ejecutar `compilar_y_previsualizar` para `detalleTicket` y verificar `exitoso: true`,
      luego releer en frío `form.json`/`form.html` de los controles tocados.

## 5. detalleTicketInterno

- [ ] 5.1 Migrar `eventos/170421176-FORM_SCRIPTS.js` (uso extensivo de la firma clásica), con foco
      en dos casos puntuales:
      - `asincrono: false` en la función `generarFiltro` (~línea 376-382): revisar sus
        llamadores y migrarlos en cadena si dependen del valor de retorno síncrono.
      - Callback anidado `insertTablaTempFiltroCompAdicional` → `PROC_GET_FORMATO_COMPROBANTE`
        (~línea 402-416): aplanar a dos `await` secuenciales dentro de la misma función async,
        preservando el orden y las validaciones intermedias.
- [ ] 5.2 Migrar `eventos/170421176-17042249-BTN_GUARDAR_INFO_CLICK.js` y
      `eventos/170421176-17042329-CONTROL_FORM_17042329_CLICK.js` al mismo patrón.
- [ ] 5.3 Ejecutar `compilar_y_previsualizar` para `detalleTicketInterno` y verificar
      `exitoso: true`, luego releer en frío `form.json`/`form.html` de los controles tocados.

## 6. dashboardTicketsCliente

- [ ] 6.1 Migrar `eventos/170421167-FORM_SCRIPTS.js` y `eventos/170421167-FORM_ONLOAD.js` a la
      firma Promise.
- [ ] 6.2 Ejecutar `compilar_y_previsualizar` para `dashboardTicketsCliente` y verificar
      `exitoso: true`, luego releer en frío `form.json`/`form.html` de los controles tocados.

## 7. dashboardTicketsInterno

- [ ] 7.1 Migrar `eventos/170421174-FORM_ONLOAD.js` a la firma Promise.
- [ ] 7.2 Ejecutar `compilar_y_previsualizar` para `dashboardTicketsInterno` y verificar
      `exitoso: true`, luego releer en frío `form.json`/`form.html` de los controles tocados.

## 8. emisionreclamo

- [ ] 8.1 Migrar `eventos/170421171-FORM_SCRIPTS.js` a la firma Promise.
- [ ] 8.2 Ejecutar `compilar_y_previsualizar` para `emisionreclamo` y verificar `exitoso: true`,
      luego releer en frío `form.json`/`form.html` de los controles tocados.

## 9. notificaciones

- [ ] 9.1 Migrar `eventos/170771189-FORM_SCRIPTS.js` a la firma Promise.
- [ ] 9.2 Ejecutar `compilar_y_previsualizar` para `notificaciones` y verificar `exitoso: true`,
      luego releer en frío `form.json`/`form.html` de los controles tocados.

## 10. agendaEventoTickets / misTicketsInterno (condicional)

- [ ] 10.1 Si la tarea 1.2 confirma callsites reales de `WebserviceJKMT.Ejecutar` con firma
      clásica en alguno de estos dos formularios, migrarlos al mismo patrón y ejecutar
      `compilar_y_previsualizar` + relectura en frío para cada uno que se haya tocado. Si la tarea
      1.2 no encuentra ningún callsite real, marcar esta tarea como completada sin cambios y
      dejarlo anotado.

## 11. Testing automatizado (Playwright)

- [ ] 11.1 Para cada formulario efectivamente migrado (grupos 3 a 10), si ya existe un spec en
      `playwright/specs/<nombre-formulario>.spec.js`, ejecutarlo (solo ese spec, con `-g` si hace
      falta filtrar) para confirmar que el flujo migrado se comporta igual que antes del refactor
      - pedir confirmación antes de correr la suite. Si no existe spec para ese formulario, no
      crear uno nuevo solo para este refactor (no hay comportamiento nuevo que cubrir) - dejarlo
      anotado como "sin spec propio, no se crea uno nuevo porque no cambia comportamiento
      observable".
- [ ] 11.2 Verificación manual: para los dos casos con `asincrono: false` migrados
      (`detalleTicket` y `detalleTicketInterno`, grupos 4 y 5), pedirle al desarrollador que
      confirme manualmente (preferentemente con captura) que el flujo que antes bloqueaba la UI
      ahora se comporta igual funcionalmente, sin romper el orden de las llamadas encadenadas.

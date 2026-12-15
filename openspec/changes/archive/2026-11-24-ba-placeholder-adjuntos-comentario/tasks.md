## 1. detalleTicket

- [x] 1.1 Con `modificar_control`, actualizar la propiedad `PLACEHOLDER` del control
      `textarea-comentario` (`COD_PROCESO_SISTEMA_CONTROL` 17042347) en
      `170421168-detalleTicket` a "Escribí tu consulta o pegá adjuntos (Ctrl+V)..." (49 caracteres,
      el original de la propuesta excedía el límite de 50 de la columna PLACEHOLDER)
- [x] 1.2 Ejecutar `compilar_y_previsualizar` sobre `detalleTicket` y verificar `exitoso: true`
- [x] 1.3 Releer en frío `form.html` de `170421168-detalleTicket` buscando el `ID` del control
      17042347 y confirmar que el placeholder quedó renderizado

## 2. detalleTicketInterno

- [x] 2.1 Con `modificar_control`, actualizar la propiedad `PLACEHOLDER` del control
      `textarea-comentario` (`COD_PROCESO_SISTEMA_CONTROL` 17042346, comentario al cliente) en
      `170421176-detalleTicketInterno` al mismo texto de la tarea 1.1
- [x] 2.2 Con `modificar_control`, actualizar la propiedad `PLACEHOLDER` del control
      `textarea-comentario-interno` (`COD_PROCESO_SISTEMA_CONTROL` 17042348, comentario interno) en
      `170421176-detalleTicketInterno` al mismo texto
- [x] 2.3 Ejecutar `compilar_y_previsualizar` sobre `detalleTicketInterno` y verificar
      `exitoso: true`
- [x] 2.4 Releer en frío `form.html` de `170421176-detalleTicketInterno` buscando los `ID` de los
      controles 17042346 y 17042348 y confirmar que ambos placeholders quedaron renderizados

## 3. misTareas

- [x] 3.1 Con `modificar_control`, configurar por primera vez la propiedad `PLACEHOLDER` del
      control `textarea-comentario` (`COD_PROCESO_SISTEMA_CONTROL` 17042389, comentario interno) en
      `170421183-misTareas` al mismo texto de la tarea 1.1
- [x] 3.2 Ejecutar `compilar_y_previsualizar` sobre `misTareas` y verificar `exitoso: true`
- [x] 3.3 Releer en frío `form.html` de `170421183-misTareas` buscando el `ID` del control 17042389
      y confirmar que el placeholder quedó renderizado

## 4. Testing

- [x] 4.1 Verificación manual: confirmar con el desarrollador (captura o descripción explícita)
      que los 4 textarea muestran el placeholder unificado en sus formularios respectivos — no
      requiere spec de Playwright nuevo por tratarse de un cambio puramente visual de texto
      estático sin lógica a cubrir.

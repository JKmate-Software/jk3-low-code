**Tarea JKmate:** #7107 -- Santa Rosa - Turnos: texto en blanco en formularios de atención, impresión en turnos_cliente y diseño para pantalla vertical

# Proposal

## Why

Santa Rosa (PRJ_SANTA_ROSA) va a usar el formulario de inicio del sistema de turnos (`abm/turnos_inicio`) en una pantalla vertical de 1080x1920 (kiosco de turnos). El layout actual pone la imagen (`col-md-7`) y la botonera (`col-md-5`) lado a lado desde 768px de ancho, así que en la vertical la imagen queda angosta y los botones apretados en 5/12 del ancho, incómodos para uso táctil.

Este change cubre solo el diseño vertical de `turnos_inicio`. El resto de la tarea #7107 (texto blanco en los 8 formularios de turnos, impresión y diseño vertical de `turnos_cliente`) va en changes aparte.

## What Changes

- Los DIV de la imagen (`CONTROL_FORM_100382777`) y de la botonera (`CONTROL_FORM_100382778`) se apilan por debajo de 1200px de ancho (pantalla vertical) y siguen lado a lado en una horizontal de 1920, solo con `RESPONSIVE`.
- En orientación vertical (`@media (orientation: portrait)` en el CSS del HTMLBOX `CONTROL_FORM_100381983`):
  - la imagen de fondo tiene alto acotado, para que imagen + botones entren en 1920 de alto sin scroll;
  - los 3 botones `btn-turno` (INFORMACIÓN, CLIENTE EXISTENTE, ASESOR COMERCIAL) ocupan el ancho completo y son más grandes para uso táctil;
  - en el modal `MODBOT`, la botonera dinámica (`.botonm` en `DIVTIPOS`) queda de 2 botones por fila y el `.modal-dialog` es más ancho.
- En orientación horizontal el formulario se ve igual que hoy.

## Capabilities

### New Capabilities
- `turnos_inicio/kiosco-pantalla-vertical`: presentación del formulario de inicio de turnos en una pantalla vertical de kiosco (apilado de imagen y botonera, tamaños táctiles, modal de tipos de turno), sin cambiar la horizontal.

### Modified Capabilities
- (ninguna)

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/100385071-turnos_inicio/` (`abm/turnos_inicio`, COD_PROCESO_SISTEMA 100385071). Ya tomado en esta instancia (SANTAROSAPROD).
- **Tools MCP:** `modificar_control` sobre `CONTROL_FORM_100382777`, `CONTROL_FORM_100382778` (propiedad `RESPONSIVE`) y `CONTROL_FORM_100381983` (propiedad `TEXTO`, contenido completo); `compilar_y_previsualizar` al final.
- **BD:** sin cambios de esquema ni datos. Sin scripts en `db-scripts/`.
- **Eventos/JS:** sin cambios (`FORM_SCRIPTS` y los `CLICK` de los botones quedan igual).
- **Dependencias:** ninguna nueva en `dependencias/dependencias.json`.
- **Riesgos detectados, fuera de alcance** (se anotan para la tarea, no se tocan acá):
  - `FORM_SCRIPTS` tiene embebida la clave privada del certificado de QZ Tray, visible para cualquiera que abra la página.
  - `qz-tray` y `jsrsasign` se cargan desde `cdn.jsdelivr.net` (dependencia de un servicio externo; las convenciones de JK3 lo prohíben).
  - Restos sin uso: evento huérfano `CONTROL_FORM_100382775_CLICK` (`printTest()`), DIV vacío `CONTROL_FORM_100381986` (`col-md-3`), código BrowserPrint/Zebra comentado.

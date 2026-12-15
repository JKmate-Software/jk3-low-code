## 1. Ocultar panel "Impacto de lo documentado"

- [x] 1.1 Con `modificar_control` sobre `HTMLBOX_PANEL_IMPACTO_DOCUMENTADO` (170772654) o su columna
  contenedora `COL_PANEL_IMPACTO_DASHD` (170772670), ocultar/comentar el panel sin eliminar el
  control de la base. Verificar que la propiedad de visibilidad quedó aplicada consultando el
  control modificado.

## 2. Expandir panel "Motivo de los tickets"

- [x] 2.1 Con `modificar_control` sobre la columna `COL_PANEL_MOTIVO_DASHD` (170772671), cambiar
  `RESPONSIVE` de `col-md-4` a `col-12`. Verificar el nuevo valor de `RESPONSIVE` en la columna
  modificada.

## 3. Compilar y verificar

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre `abm/dashboardDocumentacionProcesos`
  (`COD_PROCESO_SISTEMA 170771186`) y esperar `exitoso: true`.
- [x] 3.2 Releer en frío `form.json`/`form.html` buscando los IDs `HTMLBOX_PANEL_IMPACTO_DOCUMENTADO`,
  `COL_PANEL_IMPACTO_DASHD` y `COL_PANEL_MOTIVO_DASHD`, y confirmar que el panel de impacto no se
  renderiza y que la columna de motivo quedó con clase `col-12`.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): actualizar
  `playwright/specs/dashboardDocumentacionProcesos.spec.js` (crearlo si no existe) para cubrir: en la
  vista "Prioridad por tickets", el panel "Impacto de lo documentado" no es visible, y el panel
  "Motivo de los tickets" ocupa el ancho completo de la fila.
- [x] 4.2 Verificación manual: el desarrollador confirma visualmente (preferentemente con captura)
  que el layout final coincide con el mockup del proposal — panel de impacto oculto, panel de motivo
  a ancho completo, y que el resto del dashboard no sufrió cambios de layout no solicitados.

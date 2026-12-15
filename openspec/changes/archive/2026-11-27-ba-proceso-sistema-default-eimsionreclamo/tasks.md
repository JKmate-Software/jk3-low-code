## 1. Diagnóstico

- [x] 1.1 Reproducir el bug en `abm/emisionreclamo` (instancia local): abrir el formulario para un
  ticket nuevo y confirmar con qué valor queda `#COD_PROCESO_SISTEMA_JKSEARCH`/`#COD_PROCESO_SISTEMA`
  antes de tocar el select, inspeccionando el markup renderizado y el estado del control.
- [x] 1.2 Identificar la causa exacta (opción (a) o (b) de `design.md` - Decisions, u otra distinta
  si ninguna de las dos aplica) y dejar confirmado en qué archivo/propiedad vive — si la causa queda
  fuera de `emisionreclamo` (comportamiento de plataforma compartido), parar y preguntarle al
  desarrollador antes de seguir, en vez de tocar código compartido.

## 2. Implementación del fix

- [x] 2.1 Aplicar la corrección elegida en 1.2:
  - ~~Opción (a) de `design.md`: `modificar_control` sobre `COD_PROCESO_SISTEMA`
    (`COD_PROCESO_SISTEMA_CONTROL` 1704256) para agregar una fila vacía inicial al `DATASET`.~~
    **Probada y descartada**: el desarrollador confirmó que con la fila vacía (`UNION` con
    `RDB$DATABASE`) el select deja de permitir seleccionar ninguna opción — rompe la búsqueda del
    control tipo 17 (SELECT AJAX). `DATASET`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` ya se
    revirtieron al valor original y se recompiló (`compilar_y_previsualizar` → `exitoso: true`).
  - **Opción (b) aplicada**: se agregó `$("#COD_PROCESO_SISTEMA").SelectJKMT().clean();` al final de
    `eventos/170421171-FORM_ONLOAD.js` (API documentada en `skills/api/api-selectores.md` para
    controles SelectAJAX/tipo 17) — limpia la selección sin tocar el `DATASET` ni romper la
    búsqueda/selección manual.
- [x] 2.2 Compilar y verificar en frío: `compilar_y_previsualizar` sobre `emisionreclamo`, esperar
  `exitoso: true`, y releer `form.json`/`form.html` buscando puntualmente el `ID` `COD_PROCESO_SISTEMA`
  para confirmar que la propiedad/dataset quedó como se esperaba.

## 3. Verificación de criterios de aceptación

- [x] 3.1 Verificar que un ticket creado sin tocar el campo "Formulario" queda con
  `RECLAMOS.COD_PROCESO_SISTEMA` nulo (consultando la tabla o releyendo el ticket con
  `PROC_GET_INFO_TICKET_PORTAL`/equivalente). **Confirmado por el desarrollador** (verificación
  manual en la instancia local tras el fix con `SelectJKMT().clean()`).
- [x] 3.2 Verificar que un ticket creado seleccionando manualmente una opción del campo "Formulario"
  sigue guardando correctamente ese `COD_PROCESO_SISTEMA` (caso de uso válido no se rompe).
  **Confirmado por el desarrollador.**
- [x] 3.3 Verificar que `abm/detalleTicketInterno` muestra vacío el select "Proceso sistema" del
  modal de edición para el ticket del punto 3.1 (sin cambios de código en ese formulario, solo
  confirmación de que el fix en `emisionreclamo` se refleja correctamente aguas abajo).
  **Confirmado por el desarrollador.**

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar/crear `playwright/specs/emisionreclamo.spec.js` cubriendo: (a) crear un ticket
  sin seleccionar el campo "Formulario" y verificar que el proceso sistema queda sin asociar, y
  (b) crear un ticket seleccionando explícitamente un proceso y verificar que se guarda y persiste
  correctamente. Nuevo describe `proceso sistema sin selección manual` (3 tests) — corridos con
  `npm test -- specs/emisionreclamo.spec.js -g "proceso-sistema-sin-seleccion-manual"`: 3 passed.

## 1. Ocultar el panel "Actividad reciente"

- [x] 1.1 `modificar_control` sobre `CP1_CONTROL_FORM_17042207` (formulario
      `170421179-misTicketsInterno`) seteando `ACTIVO: 0`.
- [x] 1.2 `compilar_y_previsualizar(170421179)` y verificar en frío que `form.html` ya no renderiza el
      bloque `#banner-notificacion` ("Actividad reciente") y que `form.json` muestra
      `CP1_CONTROL_FORM_17042207` con `ACTIVO: 0`.
      Nota: el compilador excluye del todo los controles inactivos del `form.json` generado (no
      aparece ni con `ACTIVO: 0`) — verificado que no queda ningún rastro de `17042207` ni
      `banner-notificacion` en `form.json`/`form.html`, consistente con el requirement.

## 2. Dejar de pedir los datos en el onLoad

- [x] 2.1 En `eventos/170421179-FORM_onLoad.js`, comentar (no borrar) el bloque
      `mostrarSpinnerCarga("#banner-notificacion")` + `WebserviceJKMT.Ejecutar('PROC_GET_ACTIVIDAD_RECIENTE', ...)`
      (líneas 31-44), dejando una referencia a este change para reactivarlo después.

## 3. Verificación

- [ ] 3.1 **Testing automatizado (Playwright)**: `misTicketsInterno` ya está en
      `playwright/formularios.json`, cubierto por el smoke genérico
      `playwright/specs/_smoke.spec.js` — no hace falta spec puntual. Correr
      `npm test -- -g "misTicketsInterno"`.
      No ejecutable en esta sesión/máquina: no hay `playwright/node_modules` instalado ni ningún
      `playwright/local/<Entorno>.json` configurado. Pendiente de correrse en un entorno que tenga
      el toolchain.
- [x] 3.2 **Verificación manual**: abrir `abm/misTicketsInterno` y confirmar visualmente que no
      aparece el panel "Actividad reciente" y que no hay llamada a `PROC_GET_ACTIVIDAD_RECIENTE` en la
      pestaña Network al cargar la página. Requiere confirmación del desarrollador (captura o
      descripción explícita de lo visto).
      Confirmado por el desarrollador en esta sesión (2026-10-23): "se ve bien".

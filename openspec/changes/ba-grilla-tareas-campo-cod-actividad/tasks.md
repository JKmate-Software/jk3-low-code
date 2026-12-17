## 1. Checkout del formulario

- [ ] 1.1 Tomar `abm/administrador_proyectos` (COD_PROCESO_SISTEMA 1002011598) del VCS vía
      `jkmate-form-checkout` y verificar que queda montado en `JK3-ADA/Forms/`.

## 2. Fix de la columna oculta

- [ ] 2.1 Modificar `CONTROL_GRID_100201966_12` de `GRILLA_TAREAS` (COD_PROCESO_SISTEMA_CONTROL
      100201966) con la tool MCP `modificar_columna_grilla`, seteando `CAMPO="COD_ACTIVIDAD"` (sin
      tocar `TITULO`, `OCULTA`, `EDITABLE` ni el resto de las propiedades ya correctas).
- [ ] 2.2 Ejecutar `compilar_y_previsualizar` y confirmar `exitoso: true`.
- [ ] 2.3 Releer en frío `form.json` buscando el `ID` `CONTROL_GRID_100201966_12` y verificar que
      `CAMPO` quedó en `"COD_ACTIVIDAD"`.

## 3. Verificación funcional

- [ ] 3.1 Verificación manual (desarrollador): abrir Administrador de Proyectos, ir a la pestaña
      Tareas, agregar una tarea eligiendo cualquier tipo en `BrowserDependencias` y confirmar en la
      consola del navegador que ya no aparece el warning "Requested unknown parameter
      'COL_100201966_12'" (puede seguir apareciendo el warning ya documentado de la columna
      FECHA_INICIO, fuera de alcance — ver `specs/administrador_proyectos/alta-tarea-grilla-tareas/spec.md`).
      Confirmar con captura o descripción explícita de lo visto.
- [ ] 3.2 Verificación manual (desarrollador): guardar la tarea agregada y recargar la grilla,
      confirmando que todos los campos visibles (incluida Actividad) siguen mostrándose y
      guardándose correctamente — ningún dato existente se rompe por el cambio.

## 4. Testing automatizado (Playwright)

`abm/administrador_proyectos` ya está en `playwright/formularios.json`: el spec genérico
`playwright/specs/_smoke.spec.js` lo cubre (abre el formulario y verifica que sus controles
responden) sin necesidad de un spec puntual. Correr con:
`npm test -- -g "administrador_proyectos"`.

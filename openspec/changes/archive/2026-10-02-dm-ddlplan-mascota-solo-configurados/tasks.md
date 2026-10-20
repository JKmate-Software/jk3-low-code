## 1. Lógica en FORM_SCRIPTS

- [x] 1.1 En `eventos/111161007-FORM_SCRIPTS.js`, hacer que `CargarCategoriaAfiliado()` guarde el
  dataset de `PROC_GET_CAT_AFILIADOS` en una variable global y agregar
  `esCategoriaMascota(codCategoria)` (comparación de `PARENTESCO` con `'MASCOTA'`, después de `trim`
  y `toUpperCase`), según la decisión 1 de design.md. Verificar con un diff acotado a esas dos
  funciones y a la declaración de la global.
- [x] 1.2 Modificar `cargarPlanesXCategoria(codPlanForzado)` según la decisión 2 de design.md. Con
  `existePrecompilador("PRJ_PLENITUD")` y categoría mascota: tomar `planesMascota` (filas con
  `COD_PRODUCTO` vacío), dejar en el combo solo las vigentes, mantener el cruce con
  `obtenerPlanesXEntidad()` y agregar `codPlanForzado` solo si está en `planesMascota` (con su
  `DESCRIPCION`). En cualquier otro caso, mantener la lógica actual. Agregar el comentario sobre la
  dependencia de `COD_PRODUCTO` del SP. Verificar con un diff acotado a la función y con
  `node --check` sobre una copia del archivo en el scratchpad.
- [x] 1.3 Guardar el `.js` (evento existente: se edita el archivo, sin tools de estructura) y
  ejecutar `compilar_y_previsualizar` hasta `exitoso: true`. Después releer en frío
  `eventos/111161007-FORM_SCRIPTS.js` y confirmar que están `esCategoriaMascota` y el filtro nuevo
  de `cargarPlanesXCategoria`.

## 2. Testing automatizado (Playwright)

- [x] 2.1 _(Omitida por decisión del desarrollador el 02/10/2026: no se corre Playwright para este change.)_
  `generacion_servicios_sociales` ya está en `playwright/formularios.json`, así que el smoke
  genérico (`playwright/specs/_smoke.spec.js`) cubre que el formulario abre y que sus controles
  responden. No hay spec propio que escribir. Correr
  `npm test -- -g "generacion_servicios_sociales"` y confirmar que queda en verde.

## 3. Verificación manual

- [x] 3.1 _(Validado por el desarrollador en la base Plenitud el 02/10/2026.)_ En una base con `PRJ_PLENITUD`, con planes de la categoría mascota en
  `PLAN_SERV_SOC_CAT_AFILIADO` (al menos uno vigente y uno vencido), recorrer los escenarios del
  spec:
  - Alta: cambiar a mascota y ver solo los planes de mascota vigentes. Con un adicional, el plan del
    titular precargado se limpia.
  - Edición: una mascota con un plan de mascota vencido lo muestra seleccionado. Una mascota con un
    plan de persona abre con `ddlPlan` vacío y sin ese plan.
  - Mascota con `ddlEntidadConvenio`: se ve la intersección.
  - Otra categoría sin planes configurados: sigue el fallback de antes.

  Si es posible, probar también la categoría mascota sin planes configurados (combo vacío). El
  desarrollador confirma con capturas o describiendo lo que vio.

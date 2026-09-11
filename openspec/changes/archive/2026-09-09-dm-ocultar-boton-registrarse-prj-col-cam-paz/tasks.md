## 1. Implementación

- [x] 1.1 Editar `JK3-ADA/Forms/1004711259-loginclientes/eventos/1004711259-FORM_ONLOAD.js` (evento
  ya existente, edición directa del `.js`) agregando el bloque condicional para `PRJ_COL_CAM_PAZ`
  que oculta `$("#REGISTRARSE")`, siguiendo el mismo patrón que los bloques ya presentes en ese
  archivo para `PRJ_PULLMED`/`PRJ_DESCANSO`/`PRJ_ECUADOR`/`PRJ_COLOMBIA`. Verificar leyendo el
  archivo modificado y confirmando que el bloque nuevo usa `existePrecompilador("PRJ_COL_CAM_PAZ")`
  y `$("#REGISTRARSE").hide()`.
- [x] 1.2 No aplica ninguna tool MCP de estructura (`crear_control`/`modificar_control`/
  `crear_evento_formulario`) ni `compilar_y_previsualizar`: es edición de código de un evento ya
  existente, no un cambio estructural de `form.json`/`form.html`.

## 2. Testing automatizado (Playwright)

> Nota de alcance (decidida durante la implementación): la única instancia configurada en
> `playwright/local/` es `DESARROLLO`, y no tiene ningún precompilador de proyecto activo en
> `TABLA_PRECOMPILADORES` (ni `PRJ_COL_CAM_PAZ` ni ninguno de los otros que ya usa este formulario).
> Insertar una fila de prueba ahí requeriría un `INSERT` directo, que `CLAUDE.md` prohíbe sin pasar
> por `db-scripts/.../pendientes/` y confirmación explícita — no se justifica solo para habilitar
> este test. El desarrollador confirmó que el caso "botón oculto" lo va a probar él mismo en otro
> entorno donde `PRJ_COL_CAM_PAZ` sí existe (task 3.1); acá solo queda automatizado el caso de
> regresión sobre `DESARROLLO`.

- [x] 2.1 Crear `playwright/specs/loginclientes.spec.js` (no existe spec previo para este
  formulario) con un caso que, contra la instancia `DESARROLLO` (sin `PRJ_COL_CAM_PAZ` activo),
  cargue `abm/loginclientes` y verifique que el botón `#REGISTRARSE` sigue visible y que su click
  dispara la navegación a `/abm/autog_crear_cliente` (comportamiento sin cambios), dejando cubierta
  la regresión. Corrido con `node node_modules/@playwright/test/cli.js test --config=playwright/playwright.config.js playwright/specs/loginclientes.spec.js` desde `D:\jk3-low-code\jk3-low-code` (ruta real en disco) — 1 passed.

## 3. Verificación manual

- [x] 3.1 El desarrollador prueba en un entorno donde `PRJ_COL_CAM_PAZ` sí existe en
  `TABLA_PRECOMPILADORES` y confirma (captura o descripción explícita) que el botón "Registrarse"
  no aparece en `abm/loginclientes` ahí. Confirmado por el desarrollador: probado en el otro entorno,
  funciona bien.

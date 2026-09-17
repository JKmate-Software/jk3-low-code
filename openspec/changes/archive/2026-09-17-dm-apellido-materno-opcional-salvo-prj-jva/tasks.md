## 1. Control: quitar el asterisco por defecto

- [x] 1.1 Usar la tool MCP `modificar_control` sobre `FRAME_PROSPECTO_txtApellidoMaterno` (COD_PROCESO_SISTEMA_CONTROL 1117410700, formulario 111741600) para cambiar `TITULO` de "Apellido materno*" a "Apellido materno", y verificar que la respuesta de la tool confirma el cambio.

## 2. JS: obligatoriedad condicional por PRJ_JVA

- [x] 2.1 En `eventos/111741600-FORM_SCRIPTS.js`, junto al bloque que ya usa `existePrecompilador("PRJ_JVA")` (línea ~27), agregar un bloque que, cuando ese precompilador esté activo, ejecute `$("#FRAME_PROSPECTO_txtApellidoMaterno").parent().find("label").text("Apellido materno*")`, y verificar releyendo el archivo que el bloque quedó agregado correctamente.
- [x] 2.2 Dentro del bloque `existePrecompilador("PRJ_ROVIEDO") || existePrecompilador("PRJ_PY_JDPAZ")` (línea ~29-32), comentar (no borrar) la línea que le saca el asterisco al label de `FRAME_PROSPECTO_txtApellidoMaterno` — queda redundante con el nuevo default — marcándola con fecha y desarrollador (ej. `// Redundante desde 2026-09-17 (DMEDINA): el default ya no tiene asterisco`), y verificar que la línea de renombre del label de Email en ese mismo bloque queda intacta y sin comentar.

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre el formulario 111741600 y esperar `exitoso: true` antes de continuar.
- [x] 3.2 Releer en frío `form.json` buscando `COD_PROCESO_SISTEMA_CONTROL: 1117410700` y confirmar que `TITULO` quedó en "Apellido materno" sin asterisco.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Se verificó contra `TABLA_PRECOMPILADORES` que la instancia `DESARROLLO` solo tiene `PRJ_PARAGUAY` activo — ninguno de `PRJ_JVA`, `PRJ_ROVIEDO` ni `PRJ_PY_JDPAZ` está disponible acá. El caso `PRJ_JVA` (obligatorio) no se puede ejercitar por Playwright en esta instancia sin mockear el framework (`existePrecompilador`), técnica sin precedente en la suite — decisión con el desarrollador: queda cubierto solo por verificación manual (tarea 5.1).
- [x] 4.2 Creado `playwright/specs/crm_clientes.spec.js` (frame embebido como `#FrameCliente` en `abm/crm_clientes`, abierto vía `#bCrearCliente`): un caso verifica que el label de `FRAME_PROSPECTO_txtApellidoMaterno` es "Apellido materno" sin asterisco, y otro verifica que completando solo Nombre y Apellido (dejando Apellido materno y el resto vacíos) el alert de guardado, si aparece, no menciona "apellido materno" — ambos casos corridos y en verde (`npm test -- specs/crm_clientes.spec.js`, 2 passed).

## 5. Verificación manual

- [x] 5.1 Confirmar manualmente (con captura), en una instancia con `PRJ_JVA` activo, que el label de Apellido materno muestra "Apellido materno*" y que al intentar guardar el prospecto sin cargar ese dato aparece el alert "Debe indicar el apellido materno del prospecto" sin llegar a guardar — pedir confirmación explícita del desarrollador con lo observado (DESARROLLO no sirve para esto: no tiene `PRJ_JVA` activo). **Confirmado por el desarrollador.**

## 6. Control Dirección: quitar el asterisco por defecto

- [x] 6.1 Usar la tool MCP `modificar_control` sobre `FRAME_PROSPECTO_txtDireccion` (COD_PROCESO_SISTEMA_CONTROL 1117410706, formulario 111741600) para cambiar `TITULO` de "Dirección*" a "Dirección", y verificar que la respuesta de la tool confirma el cambio.

## 7. JS: obligatoriedad condicional de Dirección por PRJ_JVA

- [x] 7.1 En `eventos/111741600-FORM_SCRIPTS.js`, en el bloque agregado para `PRJ_JVA` (junto a la línea ~27-30, ya usado para Apellido materno), sumar el seteo del label de Dirección cuando ese precompilador esté activo: `$("#FRAME_PROSPECTO_txtDireccion").parent().find("label").text("Dirección*")`.
- [x] 7.2 En `FRAME_PROSPECTO_ValidarCliente` (línea ~541), cambiar la condición de la validación de Dirección de `!existePrecompilador("PRJ_ROVIEDO")` a `existePrecompilador("PRJ_JVA")` (a diferencia de Apellido materno, Dirección no usa `FRAME_PROSPECTO_esCampoObligatorio()` — es una condición aparte que se retarget puntualmente, sin unificar mecanismos), y verificar releyendo el archivo que quedó como se esperaba.

## 8. Compilación y verificación

- [x] 8.1 Ejecutar `compilar_y_previsualizar` sobre el formulario 111741600 y esperar `exitoso: true` antes de continuar.
- [x] 8.2 Releer en frío `form.json` buscando `COD_PROCESO_SISTEMA_CONTROL: 1117410706` y confirmar que `TITULO` quedó en "Dirección" sin asterisco.
- [x] 8.3 Recompilar también el formulario host `111741599-crm_clientes` (`compilar_y_previsualizar`) para que tome el cambio del frame embebido, y confirmar en su `form.html` que el label de Dirección quedó sin asterisco (mismo criterio ya usado para Apellido materno).

## 9. Testing automatizado (Playwright)

- [x] 9.1 `DESARROLLO` sigue sin tener `PRJ_JVA` activo (solo `PRJ_PARAGUAY` en `TABLA_PRECOMPILADORES`), misma limitación ya documentada en la tarea 4.1 — el caso obligatorio de Dirección para `PRJ_JVA` no es automatizable acá y queda cubierto por verificación manual (tarea 10.1).
- [x] 9.2 Extendido `playwright/specs/crm_clientes.spec.js` con dos casos para Dirección: el label de `FRAME_PROSPECTO_txtDireccion` es "Dirección" sin asterisco, y (completando Nombre/Apellido/Email/Teléfono, ya que `FRAME_PROSPECTO_sGrupoProspeccion` se autocompleta al abrir el modal y un primer intento vía `#FRAME_PROSPECTO_bGuardar` terminó guardando un prospecto real — ver nota más abajo) llamando directo a `FRAME_PROSPECTO_ValidarCliente('FrameCliente')` con Dirección vacía se confirma que devuelve `true` — 4/4 tests en verde (`npm test -- specs/crm_clientes.spec.js`).

## 10. Verificación manual

- [x] 10.1 Confirmar manualmente (con captura), en una instancia con `PRJ_JVA` activo, que el label de Dirección muestra "Dirección*" y que al intentar guardar el prospecto sin cargar ese dato aparece el alert "Debe indicar la dirección del prospecto" sin llegar a guardar — pedir confirmación explícita del desarrollador con lo observado. **Confirmado por el desarrollador.**

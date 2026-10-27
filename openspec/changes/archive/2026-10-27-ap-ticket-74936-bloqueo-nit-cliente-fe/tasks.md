# Tasks

> **Datos de prueba en DESARROLLO** (cargados el 2026-10-13, con autorización del desarrollador; base descartable, sin script en `db-scripts/`):
> fila `COD_COMPROBANTE_FE_GEN_COL = 1` en `COMPROBANTES_FE_GEN_COL` para el comprobante `COD_TALONARIO 1073741833` / `L-0001-00161935`.
> - **Cliente con FE:** `COD_CLIENTE 269987` (PORTILLO DE SILVA MARLENE ELIZABETH, `NRO_DOCUMENTO 2230113`, `CUIT` nulo). Sirve también para el caso `''` contra `NULL`.
> - **Cliente sin FE:** cualquier otro, p. ej. `COD_CLIENTE 470943`.
>
> **Precompilador:** el bloqueo y la alerta solo actúan con `PRJ_PLENITUD` (design D8). DESARROLLO lo tiene activo; confirmarlo en `TABLA_PRECOMPILADORES` antes de las pruebas. El caso "sin `PRJ_PLENITUD` no bloquea ni alerta" se valida leyendo el código, sin tocar `TABLA_PRECOMPILADORES`.

## 1. Base de datos: criterio FE y bloqueo del NIT

- [x] 1.1 Aplicar `db-scripts/clientes/pendientes/01-prv_get_cliente_tiene_fe.sql` (`PRV_GET_CLIENTE_TIENE_FE`, `PROC_VAL_CLIENTE_TIENE_FE`). Verificar con `firebird-desarrollo` (`SELECT * FROM PROC_VAL_CLIENTE_TIENE_FE(<cod>)`) que devuelve `TIENE_FE = 1` para un cliente con fila en `COMPROBANTES_FE_GEN_COL`, `TIENE_FE = 0` para uno sin FE y `RESULTADO = 0` con `P_COD_CLIENTE` nulo.
- [x] 1.2 Aplicar `db-scripts/clientes/pendientes/02-tr_clientes_bu_nit_fe.sql` (`EX_CLIENTE_NIT_CON_FE`, `TR_CLIENTES_BU_NIT_FE`). Verificar en `RDB$TRIGGERS` que el trigger existe, está activo y es BEFORE UPDATE de `CLIENTES`, y que su fuente consulta `PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD')` antes de `PRV_GET_CLIENTE_TIENE_FE`.
- [x] 1.3 Probar el trigger en DESARROLLO desde el formulario Clientes Resumido (no por SQL directo): cambiar `NRO_DOCUMENTO` de un cliente con FE (falla con el mensaje de `EX_CLIENTE_NIT_CON_FE`), cambiar el de uno sin FE (graba), y grabar un cliente con FE y `CUIT` nulo sin tocar el NIT (graba, sin falso bloqueo por `''` vs `NULL`).
- [x] 1.4 Mover los dos scripts a `db-scripts/clientes/aplicados/AAAAMMDD-<nombre>.sql` con su encabezado de trazabilidad.

- [x] 1.5 Aplicar `db-scripts/clientes/pendientes/03-proc_val_cliente_tiene_fe-sin-when-any.sql` (respaldo en `rollback/`): saca el `WHEN ANY DO` de `PROC_VAL_CLIENTE_TIENE_FE` para que las excepciones de la base se propaguen al backend. Verificar con `firebird-desarrollo` que los tres casos de 1.1 siguen devolviendo lo mismo.

## 2. Webservice PROC_VAL_CLIENTE_TIENE_FE

- [x] 2.1 Crear el webservice con `crear_webservice_desde_procedure` (`nombreProcedure: PROC_VAL_CLIENTE_TIENE_FE`) linkeado a Clientes Resumido (1000110360). Verificar el nombre real del parámetro registrado (`P_COD_CLIENTE`) con `consultar_parametros_webservice`.
- [x] 2.2 Tomar Clientes (1111111486) y Clientes Actualizar (1121910284) con `tomar_formulario_inspeccion` y linkear el webservice a ambos con `linkear_webservice_formulario`. Verificar que `PROC_VAL_CLIENTE_TIENE_FE` aparece en `dependencias/dependencias.json` de los 3 formularios.

## 3. Alerta de nombre en Clientes Resumido (1000110360)

- [x] 3.1 Revisar en `form.html` cómo dispara la grabación el botón Guardar del ABM (`ABMForm.guardar()` u otro), para usar el mismo mecanismo en el re-disparo (design D6). Anotar el hallazgo en el `design.md` si difiere de `ABMForm.guardar()`.
- [x] 3.2 Agregar en `eventos/1000110360-FORM_SCRIPTS.js` la variable `nombreOriginal`, la bandera `confirmoCambioNombre` y la función `confirmarCambioNombreConFE()` (design D5/D6/D8: si `!existePrecompilador("PRJ_PLENITUD")` devuelve `true` sin hacer nada más; si no, compara los 4 componentes con `trim`, llama a `WebserviceJKMT.Ejecutar("PROC_VAL_CLIENTE_TIENE_FE", {P_COD_CLIENTE: ABMForm.clave}, ..., false)`, usa `BSConfirm`/`BSAlert`). Escribir el archivo completo y releerlo en frío contra el original (sin perder `cargarGrid`, `getEscaneos`, etc.).
- [x] 3.3 Al final de `eventos/1000110360-FORM_ONLOADRECORD.js`, completar `nombreOriginal` con los valores de `#APELLIDO_SOLO`, `#APELLIDO_MATERNO_SOLO`, `#NOMBRE_SOLO`, `#NOMBRE_SOLO_DOS` (confirmar los IDs en `form.json`). Releer en frío.
- [x] 3.4 En `eventos/1000110360-FORM_ONBEFOREUPDATERECORD.js`, llamar a `confirmarCambioNombreConFE()` **antes** de `validarCampos(1)` y de la grabación del domicilio; si devuelve `false`, `return false`. Releer en frío.
- [x] 3.5 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío en `form.html` que aparecen `confirmarCambioNombreConFE` y la llamada desde `FORM_ONBEFOREUPDATERECORD`.
- [x] 3.6 Probar en el navegador (Claude in Chrome) contra DESARROLLO: cliente con FE -> cambiar `APELLIDO_SOLO` -> aparece la confirmación; cancelar no graba (ni el domicilio); aceptar graba. Cliente sin FE -> graba sin confirmación. Editar otro dato de un cliente con FE -> sin confirmación.

## 4. Alerta de nombre en Clientes (1111111486)

- [x] 4.1 Verificar en `form.json` los IDs de los 4 controles de nombre y en `form.html` el mecanismo de grabación del botón Guardar.
- [x] 4.2 Agregar `nombreOriginal`, `confirmoCambioNombre` y `confirmarCambioNombreConFE()` en `FORM_SCRIPTS` (con la guarda de `PRJ_PLENITUD`, igual que en 3.2), y completar `nombreOriginal` al final de `FORM_ONLOADRECORD` (si no existe el evento, crearlo con `crear_evento_formulario`). Escribir completo y releer en frío.
- [x] 4.3 En `FORM_ONBEFOREUPDATERECORD` (versión 53, unos 3,4 KB), insertar la llamada a `confirmarCambioNombreConFE()` al principio, antes de cualquier grabación previa. Escribir el código completo y releerlo en frío contra el original.
- [x] 4.4 `compilar_y_previsualizar` (`exitoso: true`) y verificación en frío de `form.html`. Probar en el navegador los mismos casos que en 3.6.

## 5. Alerta de nombre en Clientes Actualizar (1121910284)

- [x] 5.1 Verificar en `form.json` los IDs de los 4 controles de nombre (el formulario tiene `APELLIDO_SOLO`, `APELLIDO_MATERNO_SOLO`, `NOMBRE_SOLO`, `NOMBRE_SOLO_DOS`) y el mecanismo de grabación en `form.html`.
- [x] 5.2 Agregar `nombreOriginal`, `confirmoCambioNombre` y `confirmarCambioNombreConFE()` en `FORM_SCRIPTS` (con la guarda de `PRJ_PLENITUD`, igual que en 3.2), y completar `nombreOriginal` en `FORM_ONLOADRECORD` (crear con `crear_evento_formulario` los eventos que no existan; confirmar antes el tipo de evento en `skills/esquema-eventos.json`).
- [x] 5.3 Crear `FORM_ONBEFOREUPDATERECORD` con `crear_evento_formulario`: llama a `confirmarCambioNombreConFE()` y devuelve su resultado.
- [x] 5.4 `compilar_y_previsualizar` (`exitoso: true`) y verificación en frío de `form.html`. Probar en el navegador los mismos casos que en 3.6.

## 6. Integración

- [x] 6.1 Cambio de NIT y nombre a la vez en un cliente con FE, desde Clientes Resumido: se acepta la confirmación y la grabación falla con el mensaje de `EX_CLIENTE_NIT_CON_FE`; el cliente queda sin cambios.
- [x] 6.2 Avisar en la tarea de Clientes CRM (DMEDINA) que `PROC_VAL_CLIENTE_TIENE_FE` ya está disponible, con el nombre real del parámetro (comentario con confirmación del desarrollador).

## 7. Testing automatizado (Playwright)

- [x] 7.1 Los 3 formularios ya están en `playwright/formularios.json` (`clientes`, `clientes_resumido`, `clientes_actualizar`): el smoke genérico los cubre y no hace falta un spec nuevo. Correr `npm test -- -g "clientes"` (toolchain aparte, ver `playwright/README.md`) y verificar que pasan.

## 8. Testing con Claude in Chrome

- [x] 8.1 Los casos de 3.6, 4.4, 5.4 y 6.1 se ejercitan con Claude in Chrome contra DESARROLLO. Registrar en el resumen del apply qué cliente (con y sin FE) se usó en cada formulario y el resultado.

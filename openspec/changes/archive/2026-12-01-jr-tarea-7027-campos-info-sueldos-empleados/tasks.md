# Tasks

Formulario: `abm/empleados` (`100924739`), carpeta `JK3-ADA/Forms/100924739-empleados/`. Leer su `AGENTS.md` antes de empezar. Sin scripts de BD.

## 1. Preparación

- [ ] 1.1 Resolver el estado VCS con `jkmate-form-checkout`: el formulario está montado en `Forms/` pero figura LIBRE en la central (`buscar_formulario_vcs("empleados")`). Verificar: queda BLOQUEADO a nombre de esta instancia y la carpeta sigue en `Forms/`.
- [x] 1.2 Buscar en `eventos/` referencias a `CONTROL_FORM_10092966`, `_10092968`, `_10092969`, `_10092970`, `_10092971` y `_10092973` y anotarlas. Verificar: lista de referencias (o "ninguna") registrada en esta task antes de tocar los controles.
  - Resultado (2026-12-01): **ninguna**. Ni `CONTROL_FORM_<id>` ni el ID suelto aparecen en `eventos/`.

## 2. Tipo y formato de los numéricos existentes (decisión 2 del design)

- [x] 2.1 `modificar_control` sobre `10092968` (`ASIG_FAMILIARES_PAGADAS`), `10092969` (`IMPORTE_ADICIONAL_OS`), `10092971` (`APORTE_ADICIONAL_OS`) con `{"COD_TIPO_CONTROL": 1, "CLASE": "jk_Moneda"}`; `10092970` (`PORC_APORTE_ADIC_SS`) con `{"COD_TIPO_CONTROL": 1, "CLASE": "jk_Numero"}`. Si la tool no cambia el tipo, aplicar el plan B del design (crear INPUT TEXT con el mismo `CAMPO`/`ORDEN` con `crear_control` y `eliminar_control` del viejo) y anotar los IDs nuevos aquí.
  - Resultado: `modificar_control` cambió el tipo a 1 en los cuatro (sin plan B); IDs sin cambios.
- [x] 2.2 `modificar_control` sobre `10092966` (`DETRACCCION`) y `10092973` (`IMPORTE_EXCEDENTE_APOR_OS`) con `{"CLASE": "jk_Moneda"}` (ya son tipo 1).
- [x] 2.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html` buscando cada ID: tipo 1, clase correcta, mismo `CAMPO` y `ORDEN`, y en `form.html` `class="... jk_Moneda"` / `jk_Numero` en el input.

## 3. Controles nuevos

- [x] 3.1 `crear_control` INPUT TEXT "Imp. Aporte Voluntario" en DIV `10092967`, `col-md-3`, `{"CAMPO": "IMPORTE_APORTE_VOLUNTARIO", "CLASE": "jk_Moneda", "ORDEN": 6}`; y "Imp. Excedente Aporte SS" `{"CAMPO": "IMPORTE_EXCEDENTE_APOR_SS", "CLASE": "jk_Moneda", "ORDEN": 7}`. Anotar los IDs devueltos (si da "No se obtuvo ID", buscarlo por `CAMPO` tras compilar y completar con `modificar_control`).
  - IDs: `IMPORTE_APORTE_VOLUNTARIO` = **112333202**, `IMPORTE_EXCEDENTE_APOR_SS` = **112333203** (dio "No se obtuvo ID"; propiedades completadas con `modificar_control`).
- [x] 3.2 `crear_control` INPUT TEXT "Tipo Operación" en DIV `10092371`, `col-md-2`, `{"CAMPO": "TIPO_OPERACION", "LONGITUD": 1, "ORDEN": 7}`; e INPUT CHECK "Seguro Colectivo" `col-md-3`, `{"CAMPO": "SEGURO_COLECTIVO_VIDA_OBLI", "ORDEN": 8}`. Confirmar los nombres de tipo con `listar_tipos_control` antes de crear.
  - IDs: `TIPO_OPERACION` = **112333204**, `SEGURO_COLECTIVO_VIDA_OBLI` = **112333205**. La creación corrió "Tipo de Contrato" (`112332288`) de `ORDEN` 6 a 8; se le devolvió el 6 original.
- [x] 3.3 `crear_control` PANEL "Situación Revista" en la pestaña `10092370`, `col-md-12`, `ORDEN` 3 (entre DIV `10092967` y "SEGUROS ADICIONALES"); dentro, para N = 1..3: SELECTDATASET (17) "Revista N" `col-md-6` con `{"CAMPO": "COD_SITUACION_REVISTAN", "DATASET": <mismo DATASET que 10092372>, "CAMPO_CLAVE_DATASET": "COD_SITUACION_EMPLEADO", "CAMPO_DESC_DATASET": "DESCRIPCION"}` y fecha (mismo tipo que `10092377`, 27) "Día Inicio" `col-md-3` con `{"CAMPO": "DIA_INICIO_REVISTAN"}`, en orden Revista 1, Día 1, Revista 2, Día 2, Revista 3, Día 3.
  - IDs: panel **112333206**; Revista 1/2/3 = 112333207/209/211; Día Inicio 1/2/3 = 112333208/210/212.
  - Ajuste de orden: "Motivo de Salida" (`10039874`) ya tenía `ORDEN` 3 y Observación/Seguros compartían el 4. Para dejar el panel debajo del DIV `10092967` sin `ORDEN` repetido: panel 3, Motivo de Salida 4, Observación de Salida (`10039875`) 5, SEGUROS ADICIONALES (`112331596`) 6 (mismo orden visual que antes para esos tres).
- [x] 3.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html` buscando cada `CAMPO` nuevo: padre, tipo, `RESPONSIVE`, `CLASE`, `LONGITUD` y `DATASET` correctos.

## 4. Títulos de Santa Rosa (decisión 1 del design)

- [x] 4.1 En `eventos/100924739-FORM_SCRIPTS.js` (evento existente) agregar `aplicarTitulosGastosSantaRosa()` que, con jQuery y `let`, cambia el `<label>` hermano de cada input: `10092968` "Gasto Vivienda", `<id IMPORTE_APORTE_VOLUNTARIO>` "Gasto Educación", `10092969` "Gasto Salud", `<id IMPORTE_EXCEDENTE_APOR_SS>` "Gasto Vestimenta", `10092973` "Gasto Alimentación", `10092971` "Gasto Turismo" (usar los IDs nuevos si la 2.1 aplicó el plan B). Escribir el archivo completo y releerlo en frío contra el original: no se perdió código.
- [x] 4.2 En `eventos/100924739-FORM_ONLOAD.js` llamar `aplicarTitulosGastosSantaRosa();` dentro de la rama existente `if (existePrecompilador("PRJ_SANTA_ROSA")) { }`. Releer en frío: el resto del evento queda igual.
- [x] 4.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en `form.html` que la función y la llamada están en el JS generado.
  - Resultado: compilación OK. `form.html` y `form.json` no incluyen el código JS de ningún evento (tampoco el que ya existía, p. ej. `verarchivo`), así que se verificó con una relectura fresca del VFS después de compilar: la función está en `FORM_SCRIPTS.js:1085` y la llamada en `FORM_ONLOAD.js:5`. Diff contra la copia previa: solo se agregaron líneas. Se respetaron los finales de línea originales (LF en SCRIPTS, CRLF en ONLOAD). El smoke de 5.1 (sesión SANTAROSAPROD) corrió el `onLoad` sin errores de consola.

## 5. Verificación

- [x] 5.1 Testing automatizado (Playwright): `abm/empleados` ya está en `playwright/formularios.json`; correr `npm test -- -g "empleados"` y verificar que el smoke genérico pasa (el formulario carga sin errores de consola).
  - Resultado (2026-12-01): `node playwright/run-tests.js -g "100924739-empleados" --project=DESARROLLO` → 1 passed, 0 fallas reales (sesión SANTAROSAPROD). El título del test es `<cod>-<proceso>`; `-g "empleados"` matchea otros 10 formularios.
- [x] 5.2 Testing con Claude in Chrome sobre la previsualización (DESARROLLO): editar un empleado, cargar 890,68 en los seis gastos, 2,5 en % Aporte SS, Revista 1 "Activo" 01/05/2024, Revista 2 "Activo" 30/04/2025, Tipo Operación "A", Seguro Colectivo marcado; grabar, reabrir y comprobar los valores; confirmar con `SELECT` por `firebird-desarrollo` sobre `EMPLEADOS` que quedaron grabados (escenarios del spec). Restaurar el empleado de prueba a sus valores originales al terminar.
  - Resultado (2026-12-01): prueba manual del desarrollador en la previsualización (sin Claude in Chrome en la sesión) sobre el empleado `1734`, con valores propios en vez de los del plan. `SELECT` por `query_database` de `jk3-DESARROLLO`, porque `firebird-desarrollo` no respondía. Valores grabados: los seis gastos 1000 / 700 / 400 / 600 / 2644,08 / 0, % Aporte SS 0, Revista 1 = 1 (Activo) 05/04/2025, Revista 2 = 1 (Activo) 04/04/2026, Tipo Operación "A", Seguro Colectivo 1. En la primera grabación los combos de Revista quedaron en null porque no se habían seleccionado; elegidos, graban bien. La restauración del empleado de prueba queda a cargo del desarrollador.
- [ ] 5.3 Verificación manual (visual, precompilador): en una base con `PRJ_SANTA_ROSA`, los títulos son "Gasto ..."; en una sin él, los títulos genéricos. Requiere confirmación del desarrollador con captura.
  - Estado (2026-12-01): no se puede verificar por completo. El desarrollador solo tiene ambientes de Santa Rosa, así que no hay forma de probar el caso sin `PRJ_SANTA_ROSA`. El desarrollador decidió archivar igual. En código, la rama sin el precompilador no toca los labels (`FORM_ONLOAD.js` solo llama `aplicarTitulosGastosSantaRosa()` dentro de `if (existePrecompilador("PRJ_SANTA_ROSA"))`).

## Workflow follow-up

- Enviar el formulario con `jkmate-form-checkout` (lo ofrece `jkmate-archive`).
- Archivar el change con `jkmate-archive`.

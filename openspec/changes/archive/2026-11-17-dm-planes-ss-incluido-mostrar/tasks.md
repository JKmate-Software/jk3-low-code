## 1. ABM de planes de servicios sociales (`100841039-plan_servicios_sociales`)

- [x] 1.1 Leer `JK3-ADA/Forms/100841039-plan_servicios_sociales/AGENTS.md` y agregar con `agregar_columna_grilla` la columna "Incluido" a la DATAGRID `CONTROL_FORM_111747240`: `CAMPO` `INCLUIDO`, INPUT CHECK (`COD_TIPO_CONTROL` 2), `RESPONSIVE` `col-md-4`, `REQUERIDO` 0, `EDITABLE` 1, `GRABAR` 1, `CLAVE_PRIMARIA` 0, `OCULTA` 0, `ORDEN` 3 (mismas propiedades que la columna check `OBLIGATORIO`, `CONTROL_GRID_111747239_3`). Verificar en la respuesta de la tool que se creó con esas propiedades.
- [x] 1.2 Agregar con `agregar_columna_grilla` la columna "Mostrar" a `CONTROL_FORM_111747240`: `CAMPO` `MOSTRAR`, mismas propiedades que 1.1, `ORDEN` 4. Verificar en la respuesta de la tool que se creó con esas propiedades.
- [x] 1.3 `compilar_y_previsualizar` del formulario (esperar `exitoso: true`) y releer en frío `form.json` buscando `CONTROL_FORM_111747240`: tiene las columnas `INCLUIDO` (orden 3) y `MOSTRAR` (orden 4) con tipo 2, y las columnas existentes `CONTROL_GRID_111747240_1` y `_2` conservan su `POSICION` y `ORDEN`.

## 2. Testing automatizado (Playwright)

- [x] 2.1 El formulario ya está en `playwright/formularios.json`: correr el smoke genérico con `npm test -- -g "plan_servicios_sociales"` y verificar que pasa. No hace falta spec puntual.

## 3. Verificación manual

- [x] 3.1 ABM de planes en DESARROLLO: en un plan, tildar "Incluido" y "Mostrar" en una característica, destildar en otra, agregar una nueva con solo "Mostrar", grabar y reabrir; contrastar con un `SELECT` sobre `DETALLES_PLANES_SS` (valores 1/0 esperados) y con `SELECT * FROM PROC_GET_DETALLES_PLANESSS(<plan>)` (devuelve solo las de `MOSTRAR = 1`). Confirmación del desarrollador (captura o descripción de lo visto).
  - Verificado 2026-11-17 en DESARROLLO con el plan 75, contrastado en la base: característica 901 grabada con `INCLUIDO = 1` y `MOSTRAR = 1`, y la 201 con 0/0; `PROC_GET_DETALLES_PLANESSS(75)` devuelve solo la 901.
  - Destildar y "solo Mostrar" en una característica nueva: el desarrollador confirmó que los probó en la base de Ramón Oviedo y funcionan (no contrastado por el agente en esa base).

## 1. Mover el combo de tipo de servicio de sepelio

- [x] 1.1 `mover_control` de `CONTROL_FORM_100203459` (100203459) al panel Configuracion `CONTROL_FORM_100203312` (100203312). Verificar en la respuesta de la tool el nuevo padre.
- [x] 1.2 `modificar_control` `ORDEN = 5` para `100203459` y `ORDEN + 1` para cada hermano con `ORDEN` 5..20 (100203317, 100203321, 100203322, 100203323, 100203324, 100203325, 100203326, 111749971, 100845204, 1117412006, 1117412481, 1117412007, 1117412008, 1117412279, 100203327, 100391462), para dejar el combo inmediatamente después de "Estado Inicial del Contrato" (`CONTROL_FORM_100203320`, `ORDEN` 4). Verificar en la respuesta de cada llamada. (Ubicación reemplazada por 1.3.)
- [x] 1.3 `modificar_control` `ORDEN - 1` para los hermanos con `ORDEN` 6..19 (100203317, 100203321, 100203322, 100203323, 100203324, 100203325, 100203326, 111749971, 100845204, 1117412006, 1117412481, 1117412007, 1117412008, 1117412279) y `ORDEN = 19` para `100203459`, para dejar el combo inmediatamente después de "Color Web" (`COLOR_PICKER_WEB`); Observaciones (20) y Devengamiento (21) no cambian. Verificar en la respuesta de cada llamada.
- [x] 1.4 `modificar_control` de `100203459` con `RESPONSIVE = col-md-4` (hoy `col-md-6`). Verificar en la respuesta de la tool.

## 2. Grilla de coberturas

- [x] 2.1 `crear_control` DATAGRID (`COD_TIPO_CONTROL` 19) en el panel Coberturas `CONTROL_FORM_100203313` (100203313), con `propiedades`: `ID = GRILLA_COBERTURAS` (en mayúsculas), `TITULO = Coberturas`, `RESPONSIVE = col-md-12`, `TABLA_ASOCIADA = TIPOS_CONTRATOS_COBERTURAS`, `BUSCADOR = 0`, `MULTISELECCION = 0`, `AUTOMATICO = 0`. Verificar que la tool devuelve el `COD_PROCESO_SISTEMA_CONTROL` nuevo.
- [x] 2.2 `agregar_columna_grilla` columna 1: `CAMPO = COD_TIPO_CONTRATO`, `TITULO = COD_TIPO_CONTRATO`, INPUT TEXT (1), `CLAVE_PRIMARIA = 1`, `CLAVE_PRIMARIA_ABM = 1`, `EDITABLE = 0`, `OCULTA = 1`, `GRABAR = 1`, `POSICION/ORDEN = 1` (design.md D2). Verificar en la respuesta de la tool.
- [x] 2.3 `agregar_columna_grilla` columna 2: `CAMPO = COD_COBERTURA`, `TITULO = Cobertura`, SELECT AJAX (17), `DATASET = SELECT COD_COBERTURA, DESCRIPCION FROM COBERTURA`, `CAMPO_CLAVE_DATASET = COD_COBERTURA`, `CAMPO_DESC_DATASET = DESCRIPCION`, `CLAVE_PRIMARIA = 1`, `CLAVE_PRIMARIA_ABM = 0`, `EDITABLE = 1`, `OCULTA = 0`, `GRABAR = 1`, `POSICION/ORDEN = 2` (design.md D3). Verificar en la respuesta de la tool.
- [x] 2.4 `agregar_columna_grilla` columna 3: `CAMPO = COD_TIPO_SERVICIO`, `TITULO = Tipo Servicio Sepelio`, SELECT AJAX (17), `DATASET = select * from PROC_GET_TIPO_SERVICIO`, `CAMPO_CLAVE_DATASET = COD_TIPO_SERVICIO`, `CAMPO_DESC_DATASET = DESCRIPCION`, `CLAVE_PRIMARIA = 0`, `CLAVE_PRIMARIA_ABM = 0`, `EDITABLE = 1`, `OCULTA = 0`, `GRABAR = 1`, `REQUERIDO = 0`, `POSICION/ORDEN = 3` (design.md D4). Verificar en la respuesta de la tool.
- [x] 2.5 `agregar_columna_grilla` columna 4: `CAMPO = COD_EMPRESA`, `TITULO = Empresa`, SELECT AJAX (17), `DATASET = select * from PROC_GET_EMPRESAS`, `CAMPO_CLAVE_DATASET = COD_EMPRESA`, `CAMPO_DESC_DATASET = RAZON_SOCIAL`, `CLAVE_PRIMARIA = 0`, `CLAVE_PRIMARIA_ABM = 0`, `EDITABLE = 1`, `OCULTA = 0`, `GRABAR = 1`, `REQUERIDO = 0`, `POSICION/ORDEN = 4` (design.md D4). Verificar en la respuesta de la tool.

## 3. Compilación y verificación en frío

- [x] 3.1 `compilar_y_previsualizar` (formId 1002011687) y esperar `exitoso: true`.
- [x] 3.2 Releer `form.json` en frío: `CONTROL_FORM_100203459` cuelga de 100203312; `GRILLA_COBERTURAS` cuelga de 100203313 con `TABLA_ASOCIADA = TIPOS_CONTRATOS_COBERTURAS` y las 4 columnas (3 visibles) con las propiedades de 2.2–2.5.
- [x] 3.3 Buscar en `form.html` `GRILLA_COBERTURAS` (tabla de grilla renderizada dentro de la solapa Coberturas) y `CONTROL_FORM_100203459` (select dentro de la solapa Configuración, inmediatamente después de `COLOR_PICKER_WEB`).
- [x] 3.4 Tras 1.4: `compilar_y_previsualizar` (formId 1002011687), esperar `exitoso: true` y releer `form.json` en frío: `CONTROL_FORM_100203459` con `"RESPONSIVE": "col-md-4"`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 `tipos_contratos` (1002011687) ya está en `playwright/formularios.json`: el ritual smoke genérico lo cubre. Correr `npm test -- -g "tipos_contratos"` (incluye `playwright/specs/tipos_contratos-color-web.spec.js`) y verificar que pasa. — 2026-11-30: 6 passed (smoke 1002011687 + color-web + smoke 100841258, en DESARROLLO y futuronuevo). 2 failed ajenos al change: el filtro también matchea `100841256-asignacion_planes_modelos_a_tipos_contratos` (no tocado), donde el ritual no encuentra controles.

## 5. Testing con Claude in Chrome (datos reales de DESARROLLO)

> 2026-12-01: 5.1–5.3 y 6.1 validados por el desarrollador en Valles Unidos testing (en lugar de Claude in Chrome sobre DESARROLLO). Confirmado: "Las pruebas pasaron".

- [x] 5.1 Abrir el tipo de contrato `COD_TIPO_CONTRATO = 2` (LOTES): la solapa Coberturas muestra la fila "TITULO IMNOMINADO" (cobertura 39) y la solapa Configuración muestra el combo "Tipo Servicios Sepelio".
- [x] 5.2 Agregar una segunda cobertura al tipo 2 con tipo de servicio y empresa elegidos, guardar y verificar con `SELECT COD_COBERTURA, COD_TIPO_SERVICIO, COD_EMPRESA FROM TIPOS_CONTRATOS_COBERTURAS WHERE COD_TIPO_CONTRATO = 2` (firebird-desarrollo); luego quitarla, guardar y verificar que la tabla vuelve a la fila de la cobertura 39 sola (con `COD_TIPO_SERVICIO`/`COD_EMPRESA` en `NULL`).
- [x] 5.3 Cambiar el tipo de servicio en Configuración, guardar y verificar `TIPOS_CONTRATOS.COD_TIPO_SERVICIO` del tipo 2; restaurar el valor original.

## 6. Verificación manual

- [x] 6.1 Layout: la solapa Configuración no queda desalineada con el combo después de Color Web y la grilla ocupa el ancho de la solapa Coberturas. Requiere confirmación del desarrollador (preferentemente con captura).

## 1. Preparación

- [x] 1.1 Leer `JK3-ADA/Forms/1007311530-mostrardatosfactura/AGENTS.md` y confirmar que el formulario
  está tomado en esta instancia (si no, pedirle al desarrollador que lo tome). Verificar: `form.json`
  montado y `AGENTS.md` leído.
- [x] 1.2 Respaldar el `FORM_SCRIPTS` vigente: copiar `eventos/1007311530-FORM_SCRIPTS.js` al scratchpad
  como referencia para la relectura en frío. Verificar: la copia existe y tiene el mismo tamaño que el
  original.

## 2. Estructura del formulario

- [x] 2.1 Crear el título "Mis facturas" con `crear_control` (`COD_TIPO_CONTROL` 39, `TITULO`
  "Mis facturas", `RESPONSIVE` `col-md-12`, padre raíz). Verificar: la tool devuelve el
  `COD_PROCESO_SISTEMA_CONTROL` nuevo.
- [x] 2.2 Crear el título "Mis pagos" con `crear_control` (tipo 39, `TITULO` "Mis pagos",
  `col-md-12`, raíz). Verificar: devuelve su código.
- [x] 2.3 Crear la SELGRID `GRILLA_PAGOS` con `crear_control` (`COD_TIPO_CONTROL` 20, `ID`
  `GRILLA_PAGOS`, `col-md-12`, raíz). Verificar: devuelve su código.
- [x] 2.4 Agregar a `GRILLA_PAGOS` con `agregar_columna_grilla`, en este orden: `FECHA` "Fecha",
  `NRO_COMPROBANTE` "Nro. Comprobante", `TOTAL` "Importe" (sin `CLASE`, ver D2), `VER_RECIBO` "Recibo" y
  `COD_MOVIMIENTO_FONDO` (`OCULTA` 1); todas tipo 1, no editables. Verificar: las 5 columnas
  responden OK.
- [x] 2.5 Ordenar los controles de la raíz con `mover_control` (`nuevoControlAnteriorId` deja el
  control ANTES del indicado) para que queden: "Mis facturas" → `GRILLA_FACTURAS` (100731) →
  "Mis pagos" → `GRILLA_PAGOS` → `modalPdf` (100732) → `spinner` (100734). Verificar en el paso 2.6.
- [x] 2.6 `compilar_y_previsualizar`, esperar `exitoso: true` y releer en frío `form.json` buscando
  `GRILLA_PAGOS` y los dos títulos: tipos, columnas, `OCULTA` de `COD_MOVIMIENTO_FONDO`, y que el
  `ORDEN` respete la secuencia de 2.5. Confirmar que `GRILLA_FACTURAS` no cambió.

## 3. Dependencias

- [x] 3.1 Mostrar al desarrollador la tabla de dependencias a linkear (webservice
  `PROC_GET_COBROS_CLI`, COD 111741680; reporte `reporteReciboCaja`, COD 1117494) y pedir
  confirmación explícita.
- [x] 3.2 Con el ok, `linkear_webservice_formulario` (`PROC_GET_COBROS_CLI`) y
  `linkear_reporte_formulario` (`reporteReciboCaja`). Verificar: ambos aparecen en
  `dependencias/dependencias.json`.

## 4. Eventos (`FORM_SCRIPTS`)

- [x] 4.1 Generalizar `ajustarColumnasMobile` para recibir la grilla (D5) y crear
  `ajustarGrillasMobile()` que la aplique a `GRILLA_FACTURAS` y `GRILLA_PAGOS`; el listener de
  `matchMedia` se registra una sola vez y llama a `ajustarGrillasMobile`. Comportamiento de
  `GRILLA_FACTURAS` sin cambios (encabezado "PDF", `FECHA` oculta, `TOTAL` a la derecha).
- [x] 4.2 Agregar `cargarPagos(cod_cliente)`: `WebserviceJKMT.Ejecutar("PROC_GET_COBROS_CLI",
  {COD_CLIENTE})`, orden por `FECHA` cruda desc (desempate `COD_MOVIMIENTO_FONDO` desc) antes de
  formatear, `FECHA` → `DD/MM/YYYY`, `NRO_COMPROBANTE` con la fecha como segunda línea
  `d-md-none`, `TOTAL` con el mismo formato que facturas (`$` + `Number(TOTAL).toLocaleString('es-ES')`
  dentro de `<div class='text-right text-nowrap'>`, excepción D2), botón `VER_RECIBO` → `obtenerRecibo(i)`;
  `ocultarSeleccion` + `llenarGrillaConPost("GRILLA_PAGOS", ..., ajustarGrillasMobile)`; error con
  `BSAlert`.
- [x] 4.3 Agregar `obtenerRecibo(i)` según D4 (pestaña síncrona,
  `FuncionesGrillas.data("GRILLA_PAGOS").filas[i]`, `params` con `_nombreReporte_`
  "reporteReciboCaja", `mostrarPDF(params, nuevaPestana)`), y llamar a `cargarPagos(cod_cliente)`
  desde `getDatosXDni`.
- [x] 4.4 Escribir `FORM_SCRIPTS` completo (sin append por shell) y releerlo en frío contra la copia
  de 1.2: no debe faltar ninguna función previa (`utf8_to_b64`, `b64_to_utf8`, `getDatosXDni`,
  `indiceColumna`, `obtenerReporte`, `getJSONComprobante`, `mostrarPDF`, bloque comentado
  `getAdicional`). Usar `let`, jQuery, `BSAlert` (sin `alert` nuevo).
- [x] 4.5 `compilar_y_previsualizar` con `exitoso: true` y releer en frío `eventos/1007311530-FORM_SCRIPTS.js`
  confirmando que la versión vigente en BD es la nueva (buscar `cargarPagos` y `obtenerRecibo`).

## 5. Testing

**Testing automatizado (Playwright):** no aplica. `mostrardatosfactura` está en
`playwright/formularios.json` con `excluirDelRitualGenerico: true` (portal de cliente: el usuario de
smoke no es un cliente), así que `npm test -- -g "mostrardatosfactura"` no lo ejercita y no hay spec
puntual que escribir.

**Verificación manual** (con un usuario cuyo `ALIAS` sea el DNI de un cliente con facturas y pagos;
cada ítem requiere confirmación del desarrollador, preferentemente con captura):

- [x] 5.1 Escritorio: se ven "Mis facturas" + `GRILLA_FACTURAS` (igual que antes) y debajo
  "Mis pagos" + `GRILLA_PAGOS` con Fecha, Nro. Comprobante, Importe (a la derecha, como en facturas: `$1.680.000`) y Recibo, el
  pago más reciente primero; comparar la cantidad de filas con `SELECT COUNT(*) FROM
  PROC_GET_COBROS_CLI(<cod_cliente>)`.
- [x] 5.2 Botón de recibo en una fila de la primera página y en una de otra página: abre en pestaña
  nueva el PDF de `reporteReciboCaja` del `COD_MOVIMIENTO_FONDO` correcto (si falla por `folder`,
  ajustar D4).
- [x] 5.3 Celular (o DevTools < 768px) y rotación: en ambas grillas se oculta Fecha, la fecha pasa
  debajo del número, se ocultan "Mostrar N registros" y "Mostrando…", y al pasar a ≥ 768px todo
  vuelve, con encabezados alineados.
- [x] 5.4 Regresión de facturas: el botón de la columna Link de descarga sigue abriendo el PDF de la
  factura correcta.

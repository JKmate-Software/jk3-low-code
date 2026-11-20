# Tasks

Formulario: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/` (en adelante `<form>`).
Leer `<form>/AGENTS.md` antes de empezar. Ver design.md para las decisiones.
Scripts en `db-scripts/modificarComprobantesProveedores/` (`pendientes/`, `rollback/`).

## 1. Base de datos (DESARROLLO)

Para las verificaciones, usar un comprobante de prueba sin asiento ni dependencias, con un renglón de `CANTIDAD` 1 y total 1160, y otro con `CANTIDAD` 3. Cargar el staging con los SPs públicos, no con `INSERT` directo.

- [ ] 1.1 Extraer el estado actual de `PRV_CALC_DIV_RENGLON_PROV` con `extract_ddl` de `jk3-TEPIC` a `rollback/01-prv-calc-div-renglon-prov-min-destinos-rollback.sql`. Verificar que el archivo tenga el `CREATE OR ALTER` completo con la firma de 2 parámetros.
- [ ] 1.2 Aplicar `pendientes/01-prv-calc-div-renglon-prov-min-destinos.sql`. Verificar:
  - `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_DIV_RENGLON_PROV` siguen compilando (`describe-procedure` sin error);
  - con un solo destino, `PROC_GET_CALC_DIV_RENG_PROV` sigue devolviendo "al menos 2 artículos";
  - con 2 destinos válidos, devuelve el mismo cálculo que antes del cambio.
- [ ] 1.3 Crear `PRV_CALC_CAMBIO_ART_PROV` con `pendientes/02-prv-calc-cambio-art-prov.sql`.
- [ ] 1.4 Crear `PROC_SET_CAMBIO_ART_RENG_PROV` con `pendientes/03-proc-set-cambio-art-reng-prov.sql`. Verificar sobre el renglón de prueba, después de `PROC_INS_SEMI_DIV_RENG_PROV`:
  - con un artículo de la misma alícuota: `RESULTADO` 1, una fila con `TOTAL` 1160 y `NETO + NO_GRAVADO + EXENTO + IVA + IMPUESTO + PERCEPCION_IVA + PERCEPCION_IMPUESTO = TOTAL`;
  - con otro artículo después: el staging tiene una sola fila (`PROC_LIST_SEMI_DIV_RENG_PROV`);
  - con el mismo artículo del original, uno inexistente o uno sin alícuota de compra: `RESULTADO` 0 con el mensaje correspondiente;
  - en el renglón de `CANTIDAD` 3: `CANTIDAD` 3 e `IMPORTE = ROUND((NETO + NO_GRAVADO + EXENTO) / 3, 3)`;
  - en un comprobante con asiento, con un artículo de otra `COD_CUENTA_COMPRA`: el mensaje de cuenta;
  - con un renglón con `COD_CIRCUITO`: el mensaje de bloqueo de `PRV_VAL_RENG_ORIG_DIV_PROV`.
- [ ] 1.5 Crear `PROC_UPD_CAMBIO_ART_RENG_PROV` con `pendientes/04-proc-upd-cambio-art-reng-prov.sql`. Verificar en DESARROLLO sobre el comprobante de prueba:
  - con un artículo elegido válido: desaparece el `ORDEN` original, aparece `MAX(ORDEN)+1` con el artículo nuevo, la misma `CANTIDAD` y `CANTIDAD_PENDIENTE`, y la suma de `TOTAL` del detalle no cambia;
  - volver a llamarlo con el mismo `ORDEN`: `RESULTADO` 0 ("El renglón no existe" o equivalente) y el detalle queda igual;
  - sin artículo elegido (staging vacío): `RESULTADO` 0, "Debe elegir el artículo nuevo.".

## 2. Webservices y dependencias

- [ ] 2.1 `crear_webservice_desde_procedure`, linkeados al formulario 1111210261, para `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`. Verificar con `consultar_parametros_webservice` los nombres registrados (`P_COD_COMPROBANTE_PROVEEDOR`, `P_ORDEN` y, en SET, `P_COD_ARTICULO`) y que figuren en `<form>/dependencias/dependencias.json`.

## 3. Controles (tools MCP)

- [ ] 3.1 `crear_control` del botón `BTNCAMBIARARTICULO` ("Cambiar artículo"), en el mismo contenedor que `BTNDIVIDIRRENGLON` y con su mismo `RESPONSIVE`; ubicarlo a continuación con `mover_control` si hace falta.
- [ ] 3.2 `crear_control` del modal `MODAL_CAMBIAR_ARTICULO` y, dentro:
  - `lblCambioArticuloOrig`, `lblCambioDetalleOrig`, `lblCambioCantidadOrig` y `lblCambioTotalOrig` (solo lectura, mismo tipo que los `lblDiv*`);
  - `selCambioArticulo` (SELECT AJAX, mismo origen de datos que `selDivArticulo`);
  - grilla `GRILLA_CAMBIO_ARTICULO`;
  - botón `BTNCONFIRMARCAMBIOART`.

  Anchos solo con `RESPONSIVE`.
- [ ] 3.3 `agregar_columna_grilla` en `GRILLA_CAMBIO_ARTICULO`: `COD_ARTICULO`, `DETALLE`, `CANTIDAD`, `IMPORTE`, `NETO`, `IVA`, `IMPUESTO`, `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA`, `PERCEPCION_IMPUESTO`, `TOTAL`, con clase `jk_Numero` en las numéricas y solo lectura.
- [ ] 3.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío que `form.html` tenga `BTNCAMBIARARTICULO`, `MODAL_CAMBIAR_ARTICULO`, `selCambioArticulo` y `GRILLA_CAMBIO_ARTICULO`.

## 4. Eventos y JS

- [ ] 4.1 En `<form>/eventos/1111210261-FORM_SCRIPTS.js` (edición del archivo, código completo), agregar:
  - `abrirCambioArticulo()`: valida comprobante y renglón único como `abrirDivisionRenglon` ("Seleccione un renglón de artículos para cambiar el artículo."), llama a `PROC_INS_SEMI_DIV_RENG_PROV`, carga los `lblCambio*`, limpia `selCambioArticulo` y `GRILLA_CAMBIO_ARTICULO` y abre el modal;
  - `calcularCambioArticulo()`: si el artículo elegido es igual al original, `BSAlert` y limpia la grilla; si no, `PROC_SET_CAMBIO_ART_RENG_PROV` y `FuncionesGrillas.llenarGrilla("GRILLA_CAMBIO_ARTICULO", ...)`. Con `RESULTADO` ≠ 1, `mostrarErrorDivision` y limpia la grilla;
  - `confirmarCambioArticulo()`: sin fila en la grilla, `BSAlert` "Debe elegir el artículo nuevo."; si no, `getPeriodosCerrados` con el mismo criterio y mensaje que `confirmarDivision`, y `PROC_UPD_CAMBIO_ART_RENG_PROV`. Con éxito, cierra el modal y llama a `cargarGrillaArticulos`. Todo `callbackError` y `RESULTADO` ≠ 1 se muestra con `BSAlert`.

  Releer en frío contra el original y confirmar que no se perdieron funciones (división, búsqueda, guardar, archivos).
- [ ] 4.2 Antes de crear eventos, confirmar en `<form>/skills/esquema-eventos.json` (`relaciones_controles`) el evento de click del botón y el de selección de SELECT AJAX (`onSelectItem` si es `COD_TIPO_CONTROL` 17). Después:
  - `crear_evento_control` click de `BTNCAMBIARARTICULO` → `abrirCambioArticulo();`;
  - el evento de selección de `selCambioArticulo` → `calcularCambioArticulo();`;
  - click de `BTNCONFIRMARCAMBIOART` → `confirmarCambioArticulo();`.
- [ ] 4.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío en `form.html` que estén las tres funciones nuevas y los tres eventos.

## 5. Verificación

- [ ] 5.1 Testing automatizado (Playwright): `1111210261-modificarComprobantesProveedores` se cubre con `npm test -- -g "modificarComprobantesProveedores"`. Si el formulario ya está en `playwright/formularios.json`, el smoke genérico alcanza y no hay que escribir un spec; si no, registrarlo ahí. Verificar que pase.
- [ ] 5.2 Testing con Claude in Chrome sobre DESARROLLO, con el comprobante de prueba:
  - sin renglón: el aviso;
  - con un renglón: abrir el modal, elegir un artículo con otra alícuota (neto/IVA recalculados, mismo total), cambiar a otro (una sola fila), confirmar y ver el renglón al final con la misma cantidad y el mismo total del comprobante;
  - con el mismo artículo: el aviso.
- [ ] 5.3 Verificación manual (con confirmación del desarrollador, preferentemente con captura): ubicación y layout de `BTNCAMBIARARTICULO` junto a `BTNDIVIDIRRENGLON` y del modal en pantalla.

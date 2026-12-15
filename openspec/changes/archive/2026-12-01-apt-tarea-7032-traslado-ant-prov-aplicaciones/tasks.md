# Tasks

## 1. Listado de traslados a revisar por contabilidad

- [x] 1.1 Armar en tepic-prod (solo `SELECT`, `firebird-clientes` con `base: "tepic-prod"`, joins y tablas derivadas, sin `EXISTS` correlacionados) el listado por anticipo de proveedor: importe aplicado (`CUOTAS_PROVEEDORES.MONTO_PAGADO` no anuladas) vs. trasladado vigente (`MOVIMIENTOS_FONDOS` tipo 10884 sin anular, `COD_MOVIMIENTO_FONDO_ASOC` = anticipo), y clasificar cada caso: `FALTANTE`, `DUPLICADO_DOBLE_PROCESO` (mismo día, numeración consecutiva), `DUPLICADO_REAPLICACION` (traslado sin cuotas que lo referencien tras desimputar), `VINCULO_PISADO` (cuotas que apuntan a un traslado de otra fecha u otro anticipo) y `ORIGEN_SP_ANTERIOR` (concepto `FACTURA:`, ene-mar 2026). Verificar que los totales por clase cuadren con la diferencia aplicado − trasladado (hoy: faltante $43.901,31 en 3 anticipos; de más $69.453,43 en 8).
- [x] 1.2 Escribir `docs/explorations/tarea-7032-traslados-ant-prov-a-revisar.md` para contabilidad: resumen por clase y por mes, detalle por traslado (anticipo, proveedor, factura(s), fecha, número de traslado, importe, cuentas debe/haber del traslado, clase, importe en discusión) y las consultas usadas, en lenguaje contable, sin proponer el arreglo de datos (va en otro change). Verificar que cada traslado de 1.1 aparezca una vez y que el control de totales del documento coincida con 1.1.

## 2. SP de generación

- [x] 2.1 Extraer el estado actual de `PROC_GEN_TRASL_ANT_PROV_JK3` con `extract_ddl` (`jk3-TEPIC`) a `db-scripts/traslado_anticipo_proveedores/rollback/PROC_GEN_TRASL_ANT_PROV_JK3-rollback.sql` (con `SET TERM`), y verificar que el archivo compila como `CREATE OR ALTER` completo (cuerpo igual al de `extract_ddl`).
- [x] 2.2 Aplicar `db-scripts/traslado_anticipo_proveedores/pendientes/PROC_GEN_TRASL_ANT_PROV_JK3.sql` en DESARROLLO (confirmación del programador en `jkmate-apply`) y verificar con `extract_ddl` que el cuerpo vigente coincide con el script.
- [x] 2.3 Verificar el SP en DESARROLLO con un anticipo con al menos dos aplicaciones libres a facturas distintas (buscarlo con `firebird-desarrollo`; si no hay, cargarlo con un fixture en `db-scripts/traslado_anticipo_proveedores/datos-prueba/`): (a) seleccionar solo una fila → un traslado por ese importe y solo sus cuotas con `COD_MOVIMIENTO_TRAS_ANT`; la otra fila reaparece en `PROC_GET_MOV_TRASL_ANTI`; (b) volver a ejecutar con el mismo `FILTRO` → `RESULTADO = 0`, sin movimientos nuevos; (c) seleccionar las dos filas del mismo día con `USAR_FECHA_APLICACION = 1` → un solo traslado por la suma; (d) `FILTRO` sin selección → `RESULTADO = 0` con mensaje. Probar dentro de una transacción que se descarta o con datos de prueba, y registrar los resultados en la conversación. **No ejecutada por el agente: el desarrollador la delegó a la validación del cliente (2026-12-01). Caso de prueba preparado sin aplicar en `db-scripts/traslado_anticipo_proveedores/datos-prueba/tarea-7032-anticipo-tres-aplicaciones*.sql`.**

## 3. Formulario Traslado Anticipo Proveedores

- [x] 3.1 Editar `JK3-ADA/Forms/111161046-traslado_anticipo_proveedores/eventos/111161046-FORM_SCRIPTS.js`: en `llenarGrilla()`, cuando la consulta no trae filas, `FuncionesGrillas.limpiarGrilla("GRILLA_TRASLADO")` y `varForm.filtro = 0` (comentario: sin filas es un caso válido). Escribir el archivo completo y releerlo en frío contra el original (sin pérdida de código).
- [x] 3.2 Editar `eventos/111161046-111161028-CONTROL_FORM_111161028_CLICK.js` (`BTN_PROCESAR`): si `varForm.filtro` es 0, `BSAlert` pidiendo actualizar la grilla; ante `RESULTADO == 1`, `BSAlert` de éxito y `llenarGrilla()` en lugar de `limpiarGrilla`; ante `RESULTADO != 1`, `BSAlert(MENSAJE_ERROR)`; en el `callbackError`, `BSAlert` en vez de `alert`; chequear que la respuesta no esté vacía antes de indexar. Escribir el archivo completo y releerlo en frío.
- [x] 3.3 `compilar_y_previsualizar` del formulario 111161046, esperar `exitoso: true` y verificar en frío en `form.html` que los eventos de `BTN_PROCESAR` y `FORM_SCRIPTS` tienen el código nuevo (buscar `llenarGrilla()` en el handler de `BTN_PROCESAR`).

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): el formulario `traslado_anticipo_proveedores` ya está en `playwright/formularios.json`; correr `npm test -- -g "traslado_anticipo_proveedores"` y verificar que el smoke genérico pasa (carga sin errores de consola).
- [x] 4.2 Testing con Claude in Chrome sobre DESARROLLO: actualizar la grilla, seleccionar una fila de un anticipo con dos aplicaciones, Procesar → mensaje de éxito, la grilla se recarga y muestra la otra fila; Procesar de nuevo sin seleccionar → `BSAlert` con el mensaje del SP. Registrar lo observado (GIF o descripción). **No ejecutada por el agente: el desarrollador la delegó a la validación del cliente (2026-12-01). Caso de prueba preparado sin aplicar en `db-scripts/traslado_anticipo_proveedores/datos-prueba/tarea-7032-anticipo-tres-aplicaciones*.sql`.**

## Workflow follow-up

- Corrección de los datos de tepic-prod en otro change, con lo que defina contabilidad sobre el listado de 1.2.
- Corrección aparte del proceso de desimputación que deja vigente el traslado anterior.
- Enviar el formulario 111161046 a la central (`jkmate-form-checkout`) y subir la migración del SP al archivar (`jkmate-archive`).

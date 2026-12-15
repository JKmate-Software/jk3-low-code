## 1. Base de datos — PROC_RENOVAR_CONFIG_USU

- [x] 1.1 Extraer el DDL vigente de `PROC_RENOVAR_CONFIG_USU` en DESARROLLO con `extract_ddl` de
  `jk3-DESARROLLO` a
  `db-scripts/generacion_servicios_sociales/rollback/proc-renovar-config-usu-descuentos-vigentes-rollback.sql`
  (con `CREATE OR ALTER` ejecutable). Verificar que el archivo tenga la firma de 3 parámetros
  (`COD_CONFIGURACION`, `COD_USUARIO`, `COD_CAT_MENSAJE`) y el `SUM` sin filtro de fechas.
- [x] 1.2 Antes de aplicarlo, revisar que el script
  `db-scripts/generacion_servicios_sociales/pendientes/proc-renovar-config-usu-descuentos-vigentes.sql`
  parta del DDL extraído en 1.1. Fuera del encabezado y del filtro
  `AND :FECHA_ULTIMA_RENOV_AUX BETWEEN D.DESDE_FECHA AND D.HASTA_FECHA`, no debe tener diferencias.
  Si el SP cambió desde la propuesta, actualizar el script antes de pedir el ok.
- [x] 1.3 Una vez aplicado, verificar con `query_database` de `jk3-DESARROLLO` que
  `RDB$PROCEDURE_SOURCE` de `PROC_RENOVAR_CONFIG_USU` contiene `FECHA_ULTIMA_RENOV_AUX BETWEEN` y que
  los parámetros de entrada siguen siendo los 3 de antes (`RDB$PROCEDURE_PARAMETERS`).

## 2. Formulario — totales de "Actualizar"

- [x] 2.1 Tomar el formulario 111161007 (`generacion_servicios_sociales`) con `jkmate-form-checkout`
  y confirmar que aparece montado en `JK3-ADA/Forms/111161007-generacion_servicios_sociales/`.
  Leer su `AGENTS.md`.
- [x] 2.2 En `eventos/111161007-FORM_SCRIPTS.js`, agregar la función
  `descuentoVigenteEnFecha(fila, fecha)`, que devuelve `true` solo si la fila tiene `DESDE_FECHA` y
  `HASTA_FECHA` válidas y `fecha` está entre ellas. Usar
  `moment(...).isBetween(desde, hasta, "day", "[]")`, inclusiva y por día (design.md, decisión 2).
  En `ActualizarRegistroSolicitud`, leer `fecha_actualizacion` con
  `moment($("#fecha_actualizacion").val(), "DD/MM/YYYY")` y saltear en el loop de `GRID_CUOTAS` las
  filas no vigentes. El resto de la función queda igual (redondeo `PRJ_PLENITUD` +
  `contratoAplicaRedondeo()` incluido).
  Escribir el archivo completo y releerlo en frío contra el original: solo deben cambiar esas
  líneas.
- [x] 2.3 `compilar_y_previsualizar` hasta `exitoso: true`. Después confirmar contra la base
  (`PROCESOS_SISTEMAS_EVENTOS`, mayor `COD_PROCESO_SISTEMA_EVENTO` del tipo 1030 de 111161007) que
  la versión vigente de `FORM_SCRIPTS` contiene `descuentoVigenteEnFecha`.

## 3. Verificación funcional

- [x] 3.1 Armar en DESARROLLO una solicitud de prueba que reproduzca el ticket: descuentos
  `Importe` 19476 (01/01/2026–31/12/2026) y `Porcentaje` 18 (01/01/2027–31/12/2027), con
  `fecha_actualizacion` = 01/01/2027. Si hace falta script de datos, va en
  `db-scripts/generacion_servicios_sociales/datos-prueba/`. Presionar "Actualizar" y verificar que
  `txtDescuentosAplicados` = 18 % de `Label21` y `txtTotalConDescuentos` = `Label21` menos ese valor,
  con el redondeo según corresponda. Repetir con `fecha_actualizacion` = 01/12/2026: solo debe
  sumar el descuento de 19476.
  _Validada por el desarrollador en `plenitud-test` (2026-12-11) en lugar de DESARROLLO, con la
  solicitud real del ticket (229999), sin datos de prueba. Ver 3.2 y 4.3._
- [x] 3.2 Con la misma solicitud, agregar desde la pestaña Descuentos una fila nueva sin grabar
  (vigencia que incluya la fecha) y presionar "Actualizar": la fila debe sumar. Esto verifica las
  fechas `YYYY-MM-DD` de la grilla junto con las ISO que vienen de la base.
  _Verificado por el desarrollador en `plenitud-test` (2026-12-11), solicitud 229999: el 18 %
  (01/01/2027–31/12/2027) se agregó sin grabar, junto al descuento de 19476 grabado (ISO). Con
  "Fecha actualización" 01/01/2027 sumó solo la fila nueva._
- [x] 3.3 Renovar la solicitud de prueba con `btnRenovacion` y verificar en
  `CONFIG_CUOTA_PER_RENOVA` (SELECT por `firebird-desarrollo`) que `IMPORTE_DESCUENTO` suma solo los
  descuentos vigentes a la nueva `FECHA_ULTIMA_RENOVACION`, y que las cuotas generadas
  (`CUOTAS_PERIODICAS.DESCUENTO`) siguen igual que antes del cambio.
  _Validada en `plenitud-test` (2026-12-11), revisada con `firebird-clientes`. Solicitud 229999 con
  descuentos 19476 (2026) y 18 % (2027) grabados. El desarrollador corrigió las fechas de renovación
  (última 29/01/2026, próxima 29/01/2027) y renovó con `btnRenovacion`. Resultado: la configuración
  quedó con última 29/01/2027 y próxima 29/01/2028, y `CONFIG_CUOTA_PER_RENOVA` tiene una fila nueva
  con `IMPORTE` 121400 e `IMPORTE_DESCUENTO` **21852** (solo el 18 %; antes del cambio habría sido
  41328). Cuotas: 2026 con 19476, 2027 con 21900 (redondeado) y desde 01/2028 sin descuento._

## 4. Testing

- [x] 4.1 ~~**Testing automatizado (Playwright):** el formulario `generacion_servicios_sociales`
  (111161007) ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico, sin spec
  nuevo. Correr `npm test -- -g "generacion_servicios_sociales"` y verificar que pasa (smoke: abre y
  los controles responden, no es aval funcional).~~
  _Anulada por el desarrollador (2026-12-11). El smoke falla en DESARROLLO por `$ is not defined`
  (también le pasa a `ver_movimientos_fondos`, es del entorno) y por `Maximum call stack size exceeded`
  (solo en este formulario, no viene del código nuevo). No es aval ni falla de este change._
- [x] 4.2 **Testing con Claude in Chrome:** ejercitar en la instancia DESARROLLO el caso del ticket
  (3.1 y 3.2). Sirve para reproducir el reclamo puntual con el formulario real.
  _Cubierta por la prueba manual del desarrollador en `plenitud-test` (3.1, 3.2 y 4.3); no se usó
  Claude in Chrome._
- [x] 4.3 **Verificación manual:** el desarrollador confirma con una captura que, con la solicitud
  de prueba y "Fecha actualización" 01/01/2027, "Descuentos aplicados" y "Total con descuentos"
  muestran solo el descuento vigente. Si se puede, repetirlo en `plenitud-test` con el carnet 229999
  una vez desplegados formulario y SP.
  _Confirmado por el desarrollador por descripción (2026-12-11), en `plenitud-test`, solicitud
  229999, importe 121400, `APLICA_REDONDEO = 1`: Descuentos aplicados 21900 y Total con descuentos
  99500 (antes del cambio daría 41300 / 80100). Sin redondeo había dado 21852._

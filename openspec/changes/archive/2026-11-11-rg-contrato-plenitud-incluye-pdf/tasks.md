## 1. Respaldo y línea base (plenitud-test)

- [x] 1.1 Extraer el SP vigente de `plenitud-test` a
  `db-scripts/generacion_servicios_sociales/rollback/proc-get-contrato-ventasstmp-incluye-pdf-plenitud-rollback.sql`
  (hecho al proponer, 2026-11-04: mismo contenido sin espacios y mismas 278 líneas que `RDB$PROCEDURE_SOURCE`).
- [x] 1.2 Justo antes de aplicar, re-extraer `PROC_GET_CONTRATO_VENTASSTMP` de `plenitud-test` con
  `firebird-clientes` y comparar con el respaldo (largo sin espacios = 8737). Si difiere, regenerar respaldo y
  pendiente sobre la versión nueva antes de seguir. Guardar además la salida actual del SP para 727779, 610042 y
  727784 (todas las columnas salvo `DETALLE_POLIZA`) como línea base para 3.2.

- [x] 1.3 (Titular vigente) Re-extraer `PROC_GET_CONTRATO_VENTASSTMP` de `plenitud-test` (versión 2 ya
  aplicada; largo de `RDB$PROCEDURE_SOURCE` = 12835, igual en `plenitud-or-test` al 2026-11-11) y comparar con
  el pendiente versión 2. Guardar la salida actual del SP para 394434 (en `plenitud-or-test`, donde está el
  cambio de titular), 475506, 727779 y 727392 como línea base para 3.3.
  Hecho 2026-11-11: cuerpo del pendiente v2 = 12835 caracteres (CRLF), igual a la base. Línea base
  (`COD_CLIENTE | BARRIO | INCLUYE_PDF | VALOR_CUOTA`):
  - 394434 (or-test): **2 filas** — 5162536 FLOR EUGENIA VILLEGAS RAMIREZ | BARRIO DORADO | null | 133300;
    6429048 JESSICA ANDREA RODAS VILLEGAS | BARRIO DORADO (arrastrado) | null | 133300.
  - 475506 (test): 5237149 ERIKA ALARCÓN PINEDA | BELEN | X | 80800.
  - 727779 (test): 7464439 (nombre vacío) | null | X | 25800.
  - 727392 (test): 7530833 BEATRIZ ELENA GARCÍA | LA FRANCIA | null | 19300.
  Prueba previa (SELECT de solo lectura con el `FIRST 1 ... ORDER BY` nuevo sobre 394434 en or-test): una fila,
  6429048 (Jessica).

## 2. Corrección del SP (base Plenitud)

- [x] 2.1 Aplicar
  `db-scripts/generacion_servicios_sociales/pendientes/proc-get-contrato-ventasstmp-incluye-pdf-plenitud.sql` en
  `plenitud-test`. Lo corre el **desarrollador a mano** (base de cliente: el agente no lo ejecuta; `jkmate-apply`
  muestra el script y pide su confirmación). Verificar que compila sin error y que
  `RDB$PROCEDURE_SOURCE` contiene `CONFIG_CUO_PER_SERV_ADIC_TEMP` y `ABREVIATURA CONTAINING 'PDF'`.
  Nota: el 2026-11-04 se aplicó una primera versión con solo dos `EXISTS` (sin los adicionales de la solicitud);
  esta reaplicación la reemplaza. Antes de reaplicar, guardar como línea base adicional la salida actual para
  475506, 468862 y 727392.

- [x] 2.2 (Titular vigente) Armar la **versión 3** del mismo pendiente
  (`proc-get-contrato-ventasstmp-incluye-pdf-plenitud.sql`): versión 2 + `FIRST 1 ... ORDER BY
  IIF(CP.FECHA_SALIDA IS NULL, 0, 1), CP.FECHA_SALIDA DESC` en el `FOR SELECT` principal; actualizar el
  encabezado de trazabilidad y `Ultima modificacion`. El rollback pasa a ser la versión 2 (la vigente en
  Plenitud; la original queda en `rollback/...-rollback-original.sql`). Script v3 armado 2026-11-11; falta
  la aplicación. Aplicado por el desarrollador el 2026-11-11 en `plenitud-test` y `plenitud-or-test` (fuente de
  13095 caracteres en ambas = pendiente v3). Lo aplica el **desarrollador a mano** en `plenitud-test` / `plenitud-or-test` (base de cliente).

## 3. Verificación de datos (firebird-clientes, solo lectura)

- [x] 3.1 `SELECT INCLUYE_PDF FROM PROC_GET_CONTRATO_VENTASSTMP(n)` en `plenitud-test`: 475506 (ticket, adicional
  de solicitud 173) -> `'X'`; 727779 (PDF como plan principal, 204) -> `'X'`; 610042 (adicional de integrante, 94)
  -> `'X'`; 727784 y 727392 (sin PDF) -> `NULL`. Las solicitudes generadas (475506, 727392) tienen que estar
  copiadas a temporales (se abren en el formulario).
- [x] 3.2 Para esas solicitudes, todas las demás columnas coinciden con las líneas base de 1.2 y 2.1.

- [x] 3.3 (Titular vigente) `PROC_GET_CONTRATO_VENTASSTMP(394434)` devuelve **una** fila con
  `COD_CLIENTE = 6429048` (JESSICA ANDREA RODAS VILLEGAS, C.C. 1037607348) y `BARRIO` nulo; 475506, 727779 y
  727392 devuelven lo mismo que en la línea base de 1.3 (incluido `INCLUYE_PDF`).
  Avance 2026-11-11 (`plenitud-test`, v3 aplicada: fuente de 13095 caracteres = pendiente v3):
  475506, 727779 y 727392 iguales a la línea base. Cambio de titular entre personas distintas: 471533 (3
  titulares, vigente ANA ISABEL HINESTROZA ISAZA 6465754) y 700897 (vigente MARTHA VIVIANA LARRAHONDO 7510017)
  -> una fila con el vigente. Titular duplicado de la misma persona (712663, 685365) -> una fila. No hay en
  temporales un caso sin titular vigente. `plenitud-or-test` (v3 aplicada): 394434 -> **una** fila, 6429048 JESSICA
  ANDREA RODAS VILLEGAS, C.C. 1037607348, 36 años, email/celular/dirección de Jessica, `BARRIO` null; código
  empresa, razón social, plan, `INCLUYE_PDF` y `VALOR_CUOTA` sin cambios.

## 4. Testing

- [ ] 4.1 Testing automatizado (Playwright): `generacion_servicios_sociales` (111161007) ya está en
  `playwright/formularios.json`; el smoke genérico lo cubre (`npm test -- -g "generacion_servicios_sociales"`).
  No hay cambios estructurales ni spec nuevo; el smoke no valida el contrato impreso.
- [x] 4.2 Verificación manual en Plenitud test (desarrollador, con captura): en Generación de Servicios Sociales,
  abrir la solicitud 475506 (titular ALARCÓN PINEDA ERIKA, C.C. 46681439) -> "Generar PDF" (`btnGenerarPdf`) -> el
  contrato muestra la X en "Incluye PDF". Repetir con 468862 (PDF como plan principal; CORREA MEJIA OLGA CECILIA,
  C.C. 32543505) y con 727392 (sin PDF; GARCÍA BEATRIZ ELENA, C.C. 43905070), donde no debe aparecer.
  Confirmado por el desarrollador el 2026-11-04 (versión 2): las 3 pruebas pasaron.

- [x] 4.3 (Titular vigente) Verificación manual (desarrollador, con captura): generar el PDF del contrato 394434
  con `ReportePedidoPlenitud` -> encabezado y grilla de protegidos muestran a JESSICA ANDREA RODAS VILLEGAS como
  titular.
  Confirmado por el desarrollador el 2026-11-11 (captura `workspace/contrato plenitud 2.png`, Generación de
  Servicios Sociales Jk3 en `plenitud-or-test`): encabezado con Jessica (C.C. 1037607348, 36 años, 23/08/1990,
  dirección, celular y email propios, barrio vacío); protegidos con Jessica TITULAR y Flor PADRES.

## 5. Producción Plenitud

- [x] 5.1 Tras 3 y 4 OK, el desarrollador aplica la **versión 3** del script en la base de producción de Plenitud
  (re-extrayendo antes el SP como en 1.2 contra esa base y confirmando si la versión 2 ya estaba aplicada) y
  confirma con la solicitud del ticket y el contrato 394434.
  Hecho 2026-11-11: el desarrollador aplicó la versión 3 en producción (antes tenía la versión 2, comparada
  bloque por bloque). Verificado: fuente de 13095 caracteres; `PROC_GET_CONTRATO_VENTASSTMP(394434)` devuelve una
  fila, 6429048 JESSICA ANDREA RODAS VILLEGAS, `BARRIO` null. Validado por Diego Quintana (Plenitud).
  El script queda en `pendientes/`: se aplicó en bases de Plenitud, no en DESARROLLO.

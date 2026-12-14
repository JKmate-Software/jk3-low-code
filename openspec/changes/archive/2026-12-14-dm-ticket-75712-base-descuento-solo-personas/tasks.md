## 1. Rollback previo (objetos existentes)

- [x] 1.1 Con `extract_ddl` de `jk3-DESARROLLO`, extraer el DDL vigente de
  `PROC_GENERAR_GASTO_DESCUENTO_CP` a
  `db-scripts/generacion_servicios_sociales/rollback/proc-generar-gasto-descuento-cp-base-personas-rollback.sql`.
  Debe ser un `CREATE OR ALTER` ejecutable con `SET TERM`. Verificar que tenga la firma de 7
  parámetros y el comentario "ticket 75025", y que no contenga `FACTOR_BASE`.
- [x] 1.2 Igual para `PROC_GET_ANAL_ACT_IMP_VAR`, a
  `db-scripts/actualizacionImporteSolicitudesPlanes/rollback/proc-get-anal-act-imp-var-base-personas-rollback.sql`.
  Verificar los 4 parámetros, las 27 columnas de salida y que no contenga `ES_PLENITUD`.
- [x] 1.3 Comparar cada rollback con su script de `pendientes/`. Fuera del encabezado y de las
  líneas marcadas "Ticket 75712", no debe haber diferencias. Si el SP cambió desde la propuesta,
  actualizar el script antes de pedir el ok de 2.x.

## 2. Base de datos (scripts en `pendientes/`, en este orden)

- [x] 2.1 `db-scripts/generacion_servicios_sociales/pendientes/prv-get-base-desc-personas.sql`
  (`PRV_GET_BASE_DESC_PERSONAS`, nuevo).
  Verificar con `firebird-desarrollo`:
  `SELECT * FROM PRV_GET_BASE_DESC_PERSONAS(<config con integrantes>)` devuelve
  `BASE_PERSONAS` ≤ `TOTAL_CONFIG` y `FACTOR_BASE` en [0, 1]. En DESARROLLO no hay planes de mascota,
  así que el factor es menor a 1 solo si hay adicionales.
- [x] 2.2 `db-scripts/generacion_servicios_sociales/pendientes/proc-get-base-desc-personas.sql`
  (`PROC_GET_BASE_DESC_PERSONAS`, nuevo).
  Verificar: con `NULL` devuelve `RESULTADO = 0` y mensaje; con una configuración inexistente,
  `RESULTADO = 0`; con una válida, los mismos valores que 2.1 y `RESULTADO = 1`.
- [x] 2.3 `db-scripts/generacion_servicios_sociales/pendientes/proc-generar-gasto-descuento-cp-base-personas.sql`.
  Verificar con `query_database` de `jk3-DESARROLLO`:
  - `RDB$PROCEDURE_SOURCE` contiene `PRV_GET_BASE_DESC_PERSONAS` y `DESCUENTO <> 100`;
  - `RDB$PROCEDURE_PARAMETERS` sigue con 7 de entrada y 4 de salida.
- [x] 2.4 `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/proc-get-anal-act-imp-var-base-personas.sql`.
  Verificar que el source contiene `T.ORDEN IS NULL` y que la firma (4 de entrada, 27 de salida) no
  cambió.

## 3. Webservice

- [x] 3.1 Con `crear_webservice_desde_procedure`, crear el webservice de
  `PROC_GET_BASE_DESC_PERSONAS` linkeado al formulario 111161007.
  Verificar con `consultar_parametros_webservice`:
  - el parámetro registrado (anotar si quedó `P_COD_CONFIGURACION` u otro nombre, para usarlo en
    4.2);
  - las salidas `BASE_PERSONAS`, `TOTAL_CONFIG`, `FACTOR_BASE`, `RESULTADO` y `MENSAJE_ERROR`.

## 4. Formulario `generacion_servicios_sociales` (111161007)

- [x] 4.1 Tomar el formulario 111161007 con `jkmate-form-checkout` y confirmar que aparece en
  `JK3-ADA/Forms/111161007-generacion_servicios_sociales/`. Leer su `AGENTS.md`. Confirmar que
  `dependencias/dependencias.json` declara `PROC_GET_BASE_DESC_PERSONAS`; si no, linkearlo con
  `linkear_webservice_formulario`.
- [x] 4.2 En `eventos/111161007-FORM_SCRIPTS.js`, función `ActualizarRegistroSolicitud`, partir de la
  versión vigente (ya trae `descuentoVigenteEnFecha` del 75697) y aplicar design.md, decisión 5:
  - después de `JKMT_EVAL_CONFIG`, una sola llamada
    `CallWebService("PROC_GET_BASE_DESC_PERSONAS", { <parámetro de 3.1>: codConfiguacion })`;
  - `factorBase` = `FACTOR_BASE` de la respuesta, o 1 si la respuesta viene vacía o con
    `RESULTADO != 1`. En ese caso, `BSAlert` con `MENSAJE_ERROR`;
  - en la rama `Porcentaje`: si `parseFloat(montoDesc) !== 100`,
    `descuento = nuevoImporte * factorBase * (montoDesc / 100)`; si no, como hoy.

  Comentario con fecha y "Ticket 75712"; no borrar código. Escribir el archivo completo y releerlo
  en frío contra el original: solo deben cambiar esas líneas.
- [x] 4.3 `compilar_y_previsualizar` hasta `exitoso: true`. Después, releer `form.json` y
  `form.html`, y confirmar contra la base (`PROCESOS_SISTEMAS_EVENTOS`, mayor
  `COD_PROCESO_SISTEMA_EVENTO` del tipo 1030 de 111161007) que la versión vigente de `FORM_SCRIPTS`
  contiene `PROC_GET_BASE_DESC_PERSONAS` y también `descuentoVigenteEnFecha`.

## 5. Verificación funcional (en `plenitud-test`, que tiene planes de mascota)

- [x] 5.1 Desplegar en `plenitud-test`, en este orden:
  - los 4 scripts;
  - el webservice `PROC_GET_BASE_DESC_PERSONAS` linkeado a 111161007;
  - el formulario 111161007.

  Los aplica el desarrollador. Desde el agente solo se verifica con `firebird-clientes`
  (`base: "plenitud-test"`) que existen los 2 SPs nuevos y que los modificados contienen las marcas
  de 2.3 y 2.4.
  Verificado 2026-12-14 en `plenitud-test`: existen `PRV_GET_BASE_DESC_PERSONAS` y
  `PROC_GET_BASE_DESC_PERSONAS`; `PROC_GENERAR_GASTO_DESCUENTO_CP` (7/4, conserva `APLICA_REDONDEO`)
  y `PROC_GET_ANAL_ACT_IMP_VAR` (4/27) tienen las marcas del 75712; webservice 111742027 con
  `P_COD_CONFIGURACION`; FORM_SCRIPTS vigente (45602, 14/12 11:44) con 75712, 75697 y 75025.
- [x] 5.2 **Cuotas.** Elegir en `plenitud-test` una solicitud con descuento `Porcentaje` distinto de
  100 vigente y mascota, o adicional grupal (consulta del design / proposal). Desde "Actualizar" con
  "Fecha actualización" en el mes actual, generar el certificado (`GenerarCertificado` →
  `ACTUALIZAR_PRECIOS_SERV_SOC`). Verificar con `firebird-clientes` que
  `DESCUENTOS_CUOTAS_PERIODICAS` de las cuotas pendientes tiene
  `ROUND(MONTO × BASE_PERSONAS / TOTAL × % / 100 / 100) × 100` (con redondeo) y no el % del total.
  Verificado 2026-12-14 en `plenitud-test`: el desarrollador generó el certificado de 591725. Las 6
  cuotas impagas (98 a 103) quedaron con MONTO 44000, DESCUENTO 5500 y TOTAL 38500; antes del cambio
  el descuento hubiera sido 7900. Las cuotas 100 a 103 no tienen fila en
  `DESCUENTOS_CUOTAS_PERIODICAS`: no lo causa este change, porque pasa igual en solicitudes no
  tocadas (566035, 594576, 476216) y en `plenitud-prod` (594576).
- [x] 5.3 **Pantalla.** Con la misma solicitud, verificar que `txtDescuentosAplicados` y
  `txtTotalConDescuentos` coinciden con 5.2. Agregar sin grabar una fila `Porcentaje` vigente y
  confirmar que también usa la base de personas.
  Verificado 2026-12-14 en `plenitud-test` por el desarrollador, con la configuración 591725 (personas
  30800 / total 44000, factor 0,70, descuento 18 %): total 44000, Descuentos aplicados 5500
  (5544 redondeado; antes del cambio, 7900) y Total con descuentos 38500.
- [x] 5.4 **100 %.** Con la configuración 445641 (descuento 100 % "PROT. LAB.", mascota ATENAS) o
  una equivalente, verificar que el descuento sigue cubriendo el total, tanto en la pantalla como en
  `DESCUENTOS_CUOTAS_PERIODICAS`.
  Verificado 2026-12-14 en `plenitud-test` con 445641 (personas 5900 / total 22900, factor 0,26,
  PLENIPET 17000). El desarrollador cargó "prueba 100%" (Porcentaje 100, del 14/12/2026 al
  14/06/2027) y la cuota 24 (12/2026) quedó con MONTO 22900, DESCUENTO 22900 y TOTAL 0: el 100 % cubre
  el total. Con el factor habría sido 5900. Las cuotas 22 y 23, anteriores a la vigencia, no tienen
  descuento.
  En pantalla, "Actualizar" mostró Descuentos aplicados 22900 y Total con descuentos 0 (lo confirmó
  el desarrollador).
- [x] 5.5 **Análisis.** En `abm/actualizacionImporteSolicitudesPlanes`, cargar una sesión que incluya
  una solicitud de 5.2 y presionar `btnAnalisis`. Verificar en `GRILLA_ANALISIS` que
  `IMPORTE_DESCUENTO` e `IMPORTE_DESCUENTO_NUEVO` corresponden al % de las personas sin mascota, y que
  `IMPORTE_CON_DESC` = `IMPORTE` − `IMPORTE_DESCUENTO`.
  Verificado 2026-12-14 en `plenitud-test` con 591725, sesión 3574490: "Importe descuento" = 5544
  (18 % de 30800, que son las 6 filas de persona con plan SUPERPXE; quedan afuera el adicional
  grupal POST DESTINO FINAL de 13200 y PLENIPET, que vale 0 en la sesión). Antes del cambio habría
  dado 7920. En esa sesión IMPORTE_NUEVO vale 0 en todas las filas (no se calcularon importes nuevos),
  así que "Importe descuento nuevo" dio 0: no depende de este change.
- [x] 5.6 **Sin Plenitud.** En DESARROLLO, consultar `PRV_GET_BASE_DESC_PERSONAS` y confirmar que el
  factor es 1 si se quita `PRJ_PLENITUD`. Si no se puede quitar el precompilador en esa base,
  verificarlo por lectura de código y dejarlo anotado.
  Verificado por lectura de código (2026-12-11): DESARROLLO tiene `PRJ_PLENITUD` y no se quita.
  `PRV_GET_BASE_DESC_PERSONAS` inicializa `FACTOR_BASE = 1` y solo lo cambia dentro de
  `IF (:ES_PLENITUD = 1)`; `PROC_GET_ANAL_ACT_IMP_VAR` usa la base de personas solo con
  `ES_PLENITUD = 1`.

## 6. Specs y cierre

- [ ] 6.1 Si al archivar este change el change `dm-ticket-75697-descuentos-vigentes-fecha-actualizacion`
  ya está en `openspec/specs/`, agregar a este change una delta `MODIFIED` de
  `generacion_servicios_sociales/descuentos-vigentes-fecha-actualizacion`. El requirement "Totales
  con descuentos vigentes a la fecha de actualización" debe remitir a la base de personas para las
  filas `Porcentaje`, en lugar de `NUEVO_IMPORTE * DESCUENTO / 100`. Verificar con
  `openspec validate dm-ticket-75712-base-descuento-solo-personas`.

## 7. Testing

- [x] 7.1 **Testing automatizado (Playwright):** los formularios `generacion_servicios_sociales`
  (111161007) y `actualizacionImporteSolicitudesPlanes` (1115810223) ya están en
  `playwright/formularios.json`, así que los cubre el smoke genérico, sin spec nuevo. Correr
  `npm test -- -g "generacion_servicios_sociales"` y `npm test -- -g "actualizacionImporteSolicitudesPlanes"`.
  Es smoke (abren y los controles responden), no aval funcional. El 75697 registró una falla previa
  del entorno en 111161007 (`$ is not defined` / `Maximum call stack size exceeded`). Si se repite,
  anotarlo sin atribuirlo a este change.
  Resultado 2026-12-11 en DESARROLLO:
  - `generacion_servicios_sociales`: 1 falla, la misma del entorno que registró el 75697
    (`$ is not defined` / `Maximum call stack size exceeded`).
  - `actualizacionImporteSolicitudesPlanes`: 9 pasan y 2 fallan, ambas ya registradas antes (75636 y
    74617). "modal de Análisis": la configuración 624522 no tiene filas en `TEMP_VARIABLES_SERV_SOC`.
    "cambio de plan masivo": se corta en la preparación. `PROC_GET_ANAL_ACT_IMP_VAR` se ejecutó
    directo sobre la sesión 1566137 y devolvió la fila sin error.
- [ ] 7.2 **Testing con Claude in Chrome:** si el desarrollador lo pide, ejercitar en `plenitud-test`
  los casos de 5.3 y 5.4 sobre el formulario real. Es un complemento de la verificación manual.
- [x] 7.3 **Verificación manual:** el desarrollador confirma con una captura, o con descripción
  explícita, los valores de 5.2 a 5.5 en `plenitud-test`: una solicitud con mascota o adicional, la
  445641 con 100 % y el análisis.
  Confirmado por el desarrollador el 2026-12-14 con los valores de 5.2 a 5.5 (591725: 5500 / 38500 en
  pantalla y en las cuotas, 5544 en el análisis; 445641 con 100 %: 22900 / 0).

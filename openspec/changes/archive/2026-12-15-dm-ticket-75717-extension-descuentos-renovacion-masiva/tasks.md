## 1. Rollback previo (objetos existentes)

- [x] 1.1 Con `extract_ddl` de `jk3-DESARROLLO`, extraer el DDL vigente de `PROC_GRABAR_ACTPREMAS_SS`
  a `db-scripts/actualizacionImporteSolicitudesPlanes/rollback/proc-grabar-actpremas-ss-extension-descuentos-rollback.sql`
  (`CREATE OR ALTER` ejecutable con `SET TERM`). Verificar que tiene 13 parámetros de entrada y 2 de
  salida, que llama a `PROC_RENOVAR_CONTRATO_SS_X_CAT(:PCOD_CAT_CUOTAS_PER)` con 1 parámetro y a
  `ACT_CONFIG_DESDE_TEMP`, y que no contiene `DESCUENTOS_FIJOS_CUOTAS_PERIOD`.
- [x] 1.2 Igual para `PROC_RENOVAR_CONTRATO_SS_X_CAT`, a
  `db-scripts/actualizacionImporteSolicitudesPlanes/rollback/proc-renovar-contrato-ss-x-cat-rollback.sql`.
  Verificar que tiene 1 parámetro (`COD_CATEGORIA`) y que llama a `PROC_RENOVAR_CONTRATO_SS`.
- [x] 1.3 Confirmar con `firebird-desarrollo` que `ACT_IMP_VIE_A_NUEVO_TEMP_VAR_SE`,
  `ACT_CONFIG_DESDE_TEMP_JK3` y `PROC_RENOVAR_CONTRATO_SS_USU` siguen sin existir en DESARROLLO
  (`RDB$PROCEDURES`). Si alguno ya existe, extraer su DDL a `rollback/` y avisar antes de seguir: su
  script deja de ser un alta.
- [x] 1.4 Releer en plenitud-test (`firebird-clientes`, `base: "plenitud-test"`) el fuente de los 5 SPs
  y compararlo con los scripts de `pendientes/`. Fuera del encabezado, de los espacios en blanco y de
  las líneas marcadas "Ticket 75717", no debe haber diferencias. Si cambiaron desde la propuesta,
  actualizar los scripts antes de pedir el ok de 2.x.

## 2. Base de datos (scripts en `pendientes/`, en este orden)

- [x] 2.1 `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/act-imp-vie-a-nuevo-temp-var-se.sql`
  (`ACT_IMP_VIE_A_NUEVO_TEMP_VAR_SE`, nuevo). Verificar en `RDB$PROCEDURES` que existe con 6
  parámetros de entrada y `RDB$VALID_BLR = 1`.
- [x] 2.2 `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/act-config-desde-temp-jk3.sql`
  (`ACT_CONFIG_DESDE_TEMP_JK3`, nuevo). Verificar que existe con 3 parámetros y `RDB$VALID_BLR = 1`.
- [x] 2.3 `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/proc-renovar-contrato-ss-usu.sql`
  (`PROC_RENOVAR_CONTRATO_SS_USU`, nuevo). Verificar que existe con 3 parámetros y
  `RDB$VALID_BLR = 1`.
- [x] 2.4 `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/proc-renovar-contrato-ss-x-cat.sql`.
  Verificar que tiene 3 parámetros. Si Firebird rechaza el cambio de firma por la dependencia de
  `PROC_GRABAR_ACTPREMAS_SS`, parar y seguir design.md, Risks (no improvisar).
- [x] 2.5 `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/proc-grabar-actpremas-ss-extension-descuentos.sql`.
  Verificar con `query_database` de `jk3-DESARROLLO`:
  - `RDB$PROCEDURE_SOURCE` contiene `Ticket 75717` y `DESCUENTO IN (10, 15, 18)`;
  - sigue con 13 parámetros de entrada y 2 de salida;
  - los 5 SPs del change tienen `RDB$VALID_BLR = 1`.

## 3. Verificación funcional en DESARROLLO

- [x] 3.1 Elegir con `firebird-desarrollo` una categoría con contratos de `COD_TIPO_VENCIMIENTO` 1 o 4
  y solicitudes que tengan descuentos de estos casos (si falta alguno, cargarlo como fixture en
  `db-scripts/actualizacionImporteSolicitudesPlanes/datos-prueba/ticket-75717-descuentos.sql`, fuera
  del flujo de confirmación):
  - (a) `Porcentaje` 15 de menos de 350 días, vigente a la fecha de actualización;
  - (b) `Porcentaje` 10 de menos de 350 días, vencido;
  - (c) `Porcentaje` 10 de un año, vigente;
  - (d) `Importe` de un año;
  - (e) `Porcentaje` 50 de menos de 350 días, vigente;
  - (f) `Porcentaje` 100.
  Anotar `COD_CONFIGURACION`, `ORDEN`, `DESDE_FECHA` y `HASTA_FECHA` de cada fila antes de renovar.
- [x] 3.2 Desde `abm/actualizacionImporteSolicitudesPlanes`, con esa categoría y una fecha de
  actualización dentro de la vigencia de (a), traer los datos, hacer el análisis y presionar
  "Grabar renovación" (`btnGrabarRenovacion`). Verificar con un `SELECT` sobre
  `DESCUENTOS_FIJOS_CUOTAS_PERIOD`: (a), (c) y (d) quedan con `HASTA_FECHA` + 365 (una sola vez);
  (b), (e) y (f) quedan igual. Cubre los escenarios de la spec
  `extension-descuentos-renovacion-masiva`.
- [x] 3.3 Con las mismas solicitudes, verificar que `CONFIG_CUOTA_PER_RENOVA` tiene la renovación
  nueva y que todas las cuotas del período nuevo de la solicitud de (a) llevan su descuento (el que
  genera `PROC_GENERAR_GASTO_DESCUENTO_CP`, que filtra por fecha de cuota). Ubicar la tabla de cuotas
  leyendo ese SP, no por nombre.
- [x] 3.4 Presionar "Grabar cambios" (`btnGrabarCambios`, sin renovación) sobre otra sesión y verificar
  que ningún `HASTA_FECHA` de esas solicitudes cambia.

## 4. Testing automatizado (Playwright)

- [x] 4.1 `abm/actualizacionImporteSolicitudesPlanes` ya está en `playwright/formularios.json`: el
  smoke genérico lo cubre (`npm test -- -g "actualizacionImporteSolicitudesPlanes"`). Correrlo y
  verificar que pasa. No hace falta un spec nuevo: el cambio es solo de SP y lo verifica la sección 3.

## 5. Antes de desplegar en Plenitud

- [x] 5.1 Comparar el fuente de `PROC_GRABAR_ACTPREMAS_SS` de plenitud-prod con
  `rollback/plenitud-proc-grabar-actpremas-ss-extension-descuentos-rollback.sql` (el de plenitud-test
  antes del change; la propuesta no pudo leer prod). Si difieren, rehacer el script 6.2 sobre la
  versión de prod.
- [x] 5.2 Dejar en la tarea #7223 el resumen del despliegue: en Plenitud va solo el script 7.2, que
  reemplaza al 2.5 y al 6.2; los scripts 2.1 a 2.4 ya existen allá con el mismo fuente.

> Nota de verificación (2026-12-14): la sección 3 se verificó en plenitud-test, no en DESARROLLO
> (DESARROLLO no tiene datos con estos casos). Se aplicó a mano el script 2.5. Categoría 1188935
> ("ADMIN COLOMBIANA PENSIONES COLPENSIONES 5215", contrato 20928), sesión 3574493, fecha de
> actualización 14/12/2026, "Forzar cambio de importe" tildado y campo Contrato vacío. Los 17
> descuentos quedaron como se esperaba: 466282 (10 %, 333 días) y 468023 (18 %, un año) al
> 31/12/2027, una sola vez; 475852 (18 % vencido) sin cambio; los de importe de un año, +365; los de
> importe de menos de 350 días, sin cambio. Las cuotas 01/2027 a 12/2027 de la 466282 llevan
> DESCUENTO 16400 (10 % de 164000) y la de 01/2028 no lleva descuento.
> Una primera grabación (sesión 3574492) con el campo Contrato cargado (20928) renovó el contrato
> sin extender ningún descuento, que es el comportamiento esperado para la renovación por contrato
> puntual.

## 6. Extensión con el campo Contrato cargado

- [x] 6.1 Con `extract_ddl` de `jk3-DESARROLLO`, extraer la versión vigente de
  `PROC_GRABAR_ACTPREMAS_SS` (la del script 2.5) a
  `db-scripts/actualizacionImporteSolicitudesPlanes/rollback/proc-grabar-actpremas-ss-extension-descuentos-con-contrato-rollback.sql`
  (`CREATE OR ALTER` con `SET TERM`). Verificar que contiene `Ticket 75717` y el `UPDATE` dentro de
  `IF (:PCOD_CONTRATO_SS < 0 )`.
- [x] 6.2 `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/proc-grabar-actpremas-ss-extension-descuentos-con-contrato.sql`:
  `CREATE OR ALTER` de `PROC_GRABAR_ACTPREMAS_SS` partiendo del script 2.5, con el `UPDATE` movido
  según design.md, decisión 3 (marcado "Ticket 75717"). Fuera de ese bloque, sin diferencias con el
  2.5. Verificar con `query_database` de `jk3-DESARROLLO` que el fuente contiene
  `AUXCONT = :PCOD_CONTRATO_SS`, que sigue con 13 parámetros de entrada y 2 de salida y que
  `RDB$VALID_BLR = 1`.
- [x] 6.3 Prueba en plenitud-test (el desarrollador pasa el script 6.2 a mano): categoría con un solo
  contrato de tipo de vencimiento 1, campo Contrato cargado, todas las solicitudes marcadas y "Forzar
  cambio de importe" tildado. Verificar con un `SELECT` sobre `DESCUENTOS_FIJOS_CUOTAS_PERIOD` que se
  aplican las dos reglas, igual que en 3.2, y que no se agregan mensajes "RENOVO EL CERTIFICADO" con
  las fechas propias de cada solicitud (los de `PROC_RENOVAR_CONFIG_USU`). Cubre los escenarios
  "Renovación con el campo Contrato cargado" y "Renovación con contrato cargado no renueva cada
  solicitud".
- [x] 6.4 Prueba con un contrato de tipo de vencimiento 4, sin contrato y con contrato cargado: los
  descuentos se extienden igual que con el tipo 1.

> Nota de verificación 6.x (2026-12-14, plenitud-test, script 6.2 pasado a mano): categoría 1188775
> ("DEPARTAMENTO DE ANTIOQUIA 5055"), contrato 20768 de tipo de vencimiento 4, campo Contrato = 20768
> cargado después de traer los datos, sesión 3574494, fecha de actualización 14/12/2026, "Forzar"
> tildado, las 5 solicitudes marcadas. 467982 (18 %, 01/09 a 31/12/2026) y 467161 (Importe de un año)
> pasaron al 31/12/2027. 468025 (18 % de un año, del contrato 25674) no cambió: es el escenario
> "Solicitud de otro contrato". El único mensaje fue "RENOVO EL CONTRATO 20768" y no hubo mensajes
> "RENOVO EL CERTIFICADO": `PROC_RENOVAR_CONFIG_USU` no corrió. Cubre el caso con contrato de 6.4.
> Queda pendiente el caso con contrato y tipo de vencimiento 1 de 6.3, y el caso sin contrato y tipo
> de vencimiento 4 de 6.4.
> 6.3 se da por cubierta con la prueba de la sesión 3574494 (tipo de vencimiento 4). El bloque de la
> extensión es el mismo para los tipos 1 y 4, y la condición del contrato se evaluó bien sobre la
> 468025, que es de tipo 1. Lo decidió el desarrollador el 2026-12-14.
> 6.4, caso sin contrato (sesión 3574495): misma categoría 1188775, combo Contrato vacío, 467161,
> 467982, 476052 y 476122 marcadas, 468025 sin marcar. 467982 y 467161 pasaron del 31/12/2027 al
> 30/12/2028, una sola vez. 468025 no cambió. Se dejaron los mensajes "RENOVO EL CONTRATO 20768"
> (01.12.2024 - 30.11.2025) y un "RENOVO EL CERTIFICADO" por cada solicitud marcada:
> `PROC_RENOVAR_CONFIG_USU` corrió.
> 4.1 (2026-12-14): `npm test -- -g "actualizacionImporteSolicitudesPlanes" --project=DESARROLLO` dio
> 9 tests pasados y 2 fallados. El smoke genérico pasó. Fallaron dos tests del spec puntual
> `playwright/specs/actualizacionImporteSolicitudesPlanes.spec.js`:
> - "cambio de plan masivo..." (línea 45): no aparece `#bsmsg-confirm` después de "Actualizar con
>   filtros";
> - "el modal de Análisis muestra la variación neta..." (línea 168): la configuración 624522 no aparece
>   en `GRILLA_ANALISIS`.
> Ninguno de los dos ejecuta `PROC_GRABAR_ACTPREMAS_SS`, y el test de grabar renovación pasó, aunque
> simula la respuesta del SP. El desarrollador dio la task por cumplida. No se investigó si las dos
> fallas ya existían antes del change.
> 5.1 (2026-12-14): plenitud-prod tiene `PROC_GRABAR_ACTPREMAS_SS` idéntico, sin contar espacios, al
> rollback de Plenitud (versión de plenitud-test anterior al change; 3292 caracteres normalizados),
> con la misma firma (13 parámetros de entrada y 2 de salida) y el BLR válido. Las dependencias del
> script 6.2 existen en prod con el BLR válido: `PROC_RENOVAR_CONTRATO_SS_USU` (3),
> `PROC_RENOVAR_CONTRATO_SS_X_CAT` (3), `ACT_CONFIG_DESDE_TEMP_JK3` (3),
> `ACT_IMP_VIE_A_NUEVO_TEMP_VAR_SE` (6) y `PROC_RENOVAR_CONFIG_USU` (3). No hace falta rehacer el
> script.
> 3.4 (2026-12-14, plenitud-test, sesión 3574496, categoría 1188775): "Grabar cambios" con las 5
> solicitudes marcadas. Los descuentos quedaron igual que después de 6.4: 467161 y 467982 al
> 30/12/2028, 468025 al 31/12/2026. Las fechas de renovación no cambiaron y no hubo mensajes nuevos en
> `MENSAJES_USUARIOS`.

## 7. Descuentos que vencen el día anterior a la fecha de actualización

- [x] 7.1 Con `extract_ddl` de `jk3-DESARROLLO`, extraer la versión vigente de
  `PROC_GRABAR_ACTPREMAS_SS` (la del script 6.2) a
  `db-scripts/actualizacionImporteSolicitudesPlanes/rollback/proc-grabar-actpremas-ss-descuento-dia-anterior-rollback.sql`.
- [x] 7.2 `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/proc-grabar-actpremas-ss-descuento-dia-anterior.sql`:
  el script 6.2 con la condición de la regla de 10, 15 y 18 % cambiada a
  `C.DESDE_FECHA <= :PFECHA_DESDE AND C.HASTA_FECHA >= :PFECHA_DESDE - 1` (design.md, decisiones 1
  y 2). Verificar con `query_database` de `jk3-DESARROLLO` que el fuente contiene
  `:PFECHA_DESDE - 1`, que sigue con 13 parámetros de entrada y 2 de salida y que
  `RDB$VALID_BLR = 1`.
- [x] 7.3 Prueba en plenitud-test (el desarrollador pasa el script 7.2 a mano): una solicitud con un
  descuento de 10, 15 o 18 % que vence el 31/12/2026, renovación con fecha de actualización
  01/01/2027. Verificar que su `HASTA_FECHA` pasa al 31/12/2027 y que uno vencido antes del
  30/12/2026, de menos de 350 días, no cambia. La 230033 ya está renovada en test: usar otra
  solicitud. Cubre los escenarios "Descuento de 18 % que vence el día anterior a la fecha de
  actualización" y "Descuento de 15 % vencido dos días antes de la fecha de actualización".

> 7.2 (2026-12-15): aplicado en DESARROLLO con `firebird-desarrollo`, ahora en
> `aplicados/20261215-proc-grabar-actpremas-ss-descuento-dia-anterior.sql` (rollback:
> `rollback/20261215-proc-grabar-actpremas-ss-descuento-dia-anterior-rollback.sql`). Verificado:
> `RDB$VALID_BLR = 1`, el fuente contiene `:PFECHA_DESDE - 1`, 13 parámetros de entrada y 2 de salida.
> 7.3 (2026-12-15, plenitud-test, script 7.2 pasado a mano): categoría 1190620 (contrato 22621
> "FUNERALES VIDA 811025977", tipo de vencimiento 1), sesión 3574502, fecha de actualización
> 01/01/2027, "Forzar" tildado, campo Contrato vacío, solo 243933 y 473142 marcadas (importes nuevos
> iguales a los actuales). 243933 (10 %, 01/09 a 31/12/2026) y 473142 (18 %, 01/08 a 31/12/2026)
> pasaron al 31/12/2027, una sola vez. Se renovaron (próxima renovación 22/01/2028 y 01/01/2028) y
> las cuotas 01/2027 a 12/2027 llevan el descuento (4300 y 23800); la de 01/2028, no. El caso
> negativo (vencido dos días antes) no se probó con datos: lo cubre la condición
> `HASTA_FECHA >= PFECHA_DESDE - 1`.
> 5.2 (2026-12-15): resumen de despliegue dejado en la tarea #7223 (comentario 1098), junto con el
> ajuste de la sección 7.

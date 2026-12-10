# Tasks

Todos los objetos son nuevos: no hay respaldo previo en `rollback/` (el `DROP` inverso está en el encabezado de cada script). Ejecutar los scripts, con la confirmación del programador, es parte de `jkmate-apply`.

## 1. Historial de cambios de cliente

- [x] 1.1 Aplicar `db-scripts/comprobantes/pendientes/01-hist-cambios-cli-registros.sql` (secuencia `GEN_HIST_CAMBIOS_CLI_REGISTROS`, tabla `HIST_CAMBIOS_CLI_REGISTROS` con PK e índices, privado `PRV_INS_HIST_CAMBIO_CLI_REG`). Verificar con `SELECT` sobre `RDB$RELATIONS`/`RDB$PROCEDURES` que existen la tabla y el procedure, y con `get_indices` de `jk3-DESARROLLO` que están los 2 índices (`IDX_HIST_CAMB_CLI_REG_COMP`, `IDX_HIST_CAMB_CLI_REG_FECHA`) y la PK.

## 2. Trigger de auditoría

- [x] 2.1 Aplicar `db-scripts/comprobantes/pendientes/02-triggers-auditoria-cliente.sql` (`TR_COMPROBANTES_AU_HIST_CLI`). Verificar en `RDB$TRIGGERS` que está activo, es AFTER UPDATE (`RDB$TRIGGER_TYPE = 4`) y tiene POSITION 10.
- [x] 2.2 Probar la auditoría de `COMPROBANTES` en DESARROLLO sobre un comprobante no electrónico: cambiar `COD_CLIENTE`, `CLIENTE` y `NRO_DOCUMENTO` en un solo `UPDATE` y volverlos a su valor original. Verificar que quedan 3 + 3 filas en `HIST_CAMBIOS_CLI_REGISTROS` con el mismo `NRO_TRANSACCION` por sentencia, valores anterior y nuevo correctos, `USUARIO_BASE`, `CLIENT_ADDRESS` y `CLIENT_PROCESS` completos y `USUARIO_SISTEMA` nulo. Un `UPDATE` de `SALDO` o con el mismo valor no debe agregar filas (spec `auditoria-cambio-cliente`).
- [x] 2.3 Probar `USUARIO_SISTEMA`: en una misma sentencia `EXECUTE BLOCK`, `RDB$SET_CONTEXT('USER_SESSION', 'COD_USUARIO', '15169')` seguido de un cambio de cliente. Verificar `USUARIO_SISTEMA = '15169'` en la fila nueva.

## 3. Bloqueo en FE presentada

- [x] 3.1 Aplicar `db-scripts/comprobantes/pendientes/03-bloqueo-cliente-fe-presentada.sql` (`EX_COMP_CLIENTE_FE_PRESENTADA`, `PRV_GET_COMP_FE_PRESENTADA`, `TR_COMPROBANTES_BU_CLI_FE`). Verificar en `RDB$EXCEPTIONS`, `RDB$PROCEDURES` y `RDB$TRIGGERS` (BEFORE UPDATE, `RDB$TRIGGER_TYPE = 3`, POSITION 10, activo).
- [x] 3.2 Cargar `db-scripts/comprobantes/datos-prueba/fe-presentada-prueba.sql` (marca como presentada la única fila de `COMPROBANTES_FE_GEN_COL` de DESARROLLO) y anotar el comprobante con la consulta del encabezado. Verificar que `PRV_GET_COMP_FE_PRESENTADA` devuelve 1 para ese comprobante y 0 para uno no electrónico.
- [x] 3.3 Probar los rechazos sobre el comprobante marcado (DESARROLLO tiene `PRJ_PLENITUD`). Cambiar `NRO_DOCUMENTO` debe fallar con `EX_COMP_CLIENTE_FE_PRESENTADA`, igual que cambiar `COD_CLIENTE` a un cliente con otro NIT. El mensaje debe nombrar el comprobante. En ambos casos el comprobante queda sin cambios y no se agregan filas en `HIST_CAMBIOS_CLI_REGISTROS`.
- [x] 3.4 Probar los casos permitidos sobre el mismo comprobante:
  - cambiar `NRO_DOCUMENTO` solo en espacios, o de `NULL` a `''`;
  - cambiar `CLIENTE` o `EMAIL`;
  - cambiar `COD_CLIENTE` a un cliente con el mismo NIT (si no hay uno, crearlo como dato de prueba y anotarlo en `datos-prueba/fe-presentada-prueba.sql`).
  - Cada caso graba y queda auditado. Restaurar los valores originales.
- [x] 3.5 Probar `UNIR_CLIENTE_REPETIDO` con los clientes de prueba de 3.4. Con el mismo NIT, la unión debe terminar y la FE quedar reasignada y auditada. Si se puede armar un cliente con otro NIT sin afectar datos reales, la unión debe fallar con `EX_COMP_CLIENTE_FE_PRESENTADA` sin aplicar nada; si no, dejar constancia de por qué se omitió.
- [x] 3.6 Limpiar los datos de prueba con el `UPDATE` de limpieza del encabezado de `fe-presentada-prueba.sql` (y borrar el cliente de prueba si se creó). Verificar que la fila vuelve a `XML_GENERADO = 0`.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): no aplica. El change no toca formularios (no hay entradas que agregar en `playwright/formularios.json`), y las pruebas de las tareas 2 y 3 son por SQL contra DESARROLLO. Registrar en este ítem el resultado de esas pruebas.
  - Resultado (2026-12-10, DESARROLLO, todas OK):
    - 2.2: B-0115-00006250 (no FE) dio 3 + 3 filas, una transacción por `UPDATE`, con `USUARIO_BASE` SYSDBA, `CLIENT_ADDRESS`/`CLIENT_HOST`/`CLIENT_PROCESS` completos y `USUARIO_SISTEMA` nulo. Repetir los mismos valores no agregó filas. (`COMPROBANTES` no tiene `SALDO`: el caso "otra columna" quedó cubierto por el `UPDATE` con iguales valores.)
    - 2.3: `EXECUTE BLOCK` con `COD_USUARIO = '15169'` dio `USUARIO_SISTEMA = '15169'`; cubrió además el paso de `EMAIL` de NULL a valor.
    - 3.2: `PRV_GET_COMP_FE_PRESENTADA` devolvió 1 para L-0001-00161935 y 0 para B-0115-00006250.
    - 3.3: el cambio de `NRO_DOCUMENTO` y el de `COD_CLIENTE` a 3903566 (otro NIT) fallaron con `EX_COMP_CLIENTE_FE_PRESENTADA`, con mensaje que nombra el comprobante. Sin cambios ni filas nuevas.
    - 3.4: `NRO_DOCUMENTO` NULL→'' y `CUIT` NULL→espacios, más `CLIENTE` y `EMAIL`, grabaron y quedaron auditados. El cambio a un cliente de prueba con el mismo NIT (en `CUIT`) también grabó.
    - 3.5: `UNIR_CLIENTE_REPETIDO` con el mismo NIT terminó y reasignó la FE, auditada. Con otro NIT falló con `EX_COMP_CLIENTE_FE_PRESENTADA` (en la línea 134 del SP) sin aplicar nada.
    - 3.6: `XML_GENERADO` volvió a 0, el comprobante quedó con sus valores originales y no quedan los clientes de prueba 470947, 470948 ni 470949. Quedan 20 filas de prueba en `HIST_CAMBIOS_CLI_REGISTROS`.
- [x] 4.2 Verificación manual: en DESARROLLO, desde `abm/imputyfacturacion`, intentar cambiar el documento del cliente del comprobante marcado en 3.2 con el cambio de datos del cliente (`PROC_UPD_DTS_CLIENTE_COMPRO`). Confirmar que se ve el mensaje de `EX_COMP_CLIENTE_FE_PRESENTADA` y no se graba nada. El desarrollador lo confirma con una captura o una descripción de lo visto.
  - Confirmado por el desarrollador (2026-12-10). Lo probó con un cambio de `COD_CLIENTE` por SQL manual (SQL Hammer) sobre L-0001-00161935, que falló con `EX_COMP_CLIENTE_FE_PRESENTADA` ("a un cliente con otro NIT", `TR_COMPROBANTES_BU_CLI_FE` línea 63). No se probó desde `abm/imputyfacturacion`: el desarrollador lo da por cubierto porque el bloqueo está en el trigger y alcanza a cualquier camino de escritura.

## Workflow follow-up

- Archivar con `jkmate-archive`: sincroniza los specs `comprobantes/auditoria-cambio-cliente` y `comprobantes/proteccion-cliente-fe-presentada`, sube la migración de los tres scripts al repositorio central (con su previsualización y ok) y comenta el cierre en la tarea #7171.
- Cuando haya acceso a Plenitud prod, confirmar sobre M-0014-00006586 que `COMPROBANTES_FE_GEN_COL.XML_GENERADO = 1` (design.md, Risks).
- Tarea aparte (sugerida): que JK3 y Delphi publiquen `USER_SESSION.COD_USUARIO` al conectar, para completar `USUARIO_SISTEMA`.

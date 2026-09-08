## 1. Script SQL (ALTER PROCEDURE)

- [x] 1.1 Escribir el `ALTER PROCEDURE UNIR_CLIENTE_REPETIDO` en `db-scripts/unir_clientes_repetidos/pendientes/agregar-contratos-firmas-hist-cambios-cliente.sql`, reproduciendo el cuerpo real del proc de La Naturaleza - Paviotti SA (obtenido de `RDB$PROCEDURE_SOURCE`) y agregando, junto al bloque ya existente de `CONTRATOS_CLIENTES`: el bloque UPDATE-con-NOT-EXISTS + DELETE para `CONTRATOS_FIRMAS` (comparando por `COD_CONTRATO`, `COD_CLIENTE`) y el `UPDATE` simple para `HIST_CAMBIOS_CLIENTE` (ver design.md - Decisions). Archivo verificado en `pendientes/`, sin ejecutar contra la base.
- [x] 1.2 Pedir confirmación explícita al desarrollador antes de aplicar el script contra la base de **La Naturaleza - Paviotti SA**. El agente no tiene conexión MCP a esa base (solo a `DESARROLLO`), así que el desarrollador lo corrió manualmente y confirmó su aplicación. Archivo movido a `db-scripts/unir_clientes_repetidos/aplicados/20260903-agregar-contratos-firmas-hist-cambios-cliente.sql`.

## 2. Verificación funcional

- [x] 2.1 Ejecutar `UNIR_CLIENTE_REPETIDO(40745, 45895)` (caso real del ticket #74485) contra el procedure ya modificado y confirmar que no se produce violación de ninguna FK, que las filas de `CONTRATOS_FIRMAS` e `HIST_CAMBIOS_CLIENTE` del cliente 40745 quedan reasignadas a 45895, y que el cliente 40745 queda eliminado de `CLIENTES`. Confirmado por el desarrollador contra la base real: `Updates of CONTRATOS_FIRMAS: 1`, `Updates of HIST_CAMBIOS_CLIENTE: 2`, `Deletes from CLIENTES: 1`, sin errores de FK.
- [x] 2.2 Confirmar, sin ejecutar una fusión real (riesgo de mezclar clientes reales en producción), que el patrón NOT-EXISTS descarta correctamente la fila remanente cuando ambos clientes comparten un `COD_CONTRATO`. Validado con una simulación de solo lectura sobre un par real que comparte `COD_CONTRATO 19140` (`CONTRATOS_FIRMAS`): la fila del cliente a eliminar (`COD_CLIENTE 38990`) resultó `SE DESCARTARIA`, confirmando que no se intentaría el `UPDATE` que violaría la PK compuesta `(COD_CONTRATO, COD_CLIENTE)`.

## 3. Testing

- [x] 3.1 Testing con Claude in Chrome: reproducir el caso del ticket #74485 en el formulario `abm/unir_clientes_repetidos` (cliente 40745 → 45895) contra la instancia local, confirmando que la unión se completa sin el error de FK que reportó el usuario. Confirmado por el desarrollador.
- [x] 3.2 Testing automatizado (Playwright): no se agrega spec nuevo — el formulario `abm/unir_clientes_repetidos` no tiene spec en `playwright/specs/` y el cambio es enteramente de backend (SP), sin alteración del flujo de UI; la cobertura funcional del fix queda en las tareas 2.1/2.2 (ejecución directa del procedure) y 3.1 (verificación manual del flujo real).

# Tasks

Todos los scripts van en `db-scripts/prospectos/pendientes/` y se aplican en DESARROLLO, en este orden,
con la confirmacion del programador que pide `jkmate-apply`. No hay cambios de formulario: no aplican
`compilar_y_previsualizar` ni Playwright.

## 1. Respaldos previos (antes de cualquier `ALTER`)

- [ ] 1.1 Confirmar `db-scripts/prospectos/rollback/prospectos-oportunidad-fk-rollback.sql` (escrito al
  proponer con el DDL del 2026-11-25): volver a extraer `PROSPECTOS` con `extract_ddl` (`type: table`) y
  verificar que sigue igual al DDL de referencia del archivo; si cambio, actualizarlo antes de aplicar.
- [ ] 1.2 Confirmar `db-scripts/prospectos/rollback/meta-webhook-log-ampliar-rollback.sql` (escrito al
  proponer): volver a extraer `META_WEBHOOK_LOG` con `extract_ddl` y verificar que sigue con `ID`,
  `FECHA`, `FIRMA` y `PAYLOAD`; si cambio, actualizarlo antes de aplicar.

## 2. Catalogos de oportunidad y `PROSPECTOS`

- [ ] 2.1 Buscar consumidores de `COD_ESTAPA_OPORTUNIDAD` que no se ven desde la base: `grep ESTAPA` en
  los `.js` de `JK3-ADA/Forms/` montados y en el SQL de browsers y reportes con `listar_browsers` /
  `listar_reportes` (filtro `PROSPECTO`). Verificar que el resultado queda anotado; si aparece alguno,
  ajustarlo en este change (el renombre ya esta hecho, un consumidor con el nombre viejo ya estaria roto).
- [ ] 2.2 Crear los catalogos con `01-catalogos-oportunidad.sql`. Verificar con `SELECT` que
  `FUENTES_LEAD` tiene 2 filas, `ESTADOS_OPORTUNIDAD` 4, `ETAPAS_OPORTUNIDAD` 4 y
  `OPORTUNIDADES_COMERCIALES` 0, y que existen los 4 triggers `CRE_*`. Antes, revalidar que las 4
  columnas de `PROSPECTOS` siguen en `NULL` (`SELECT COUNT(*) ... WHERE COD_FUENTE_LEAD IS NOT NULL OR ...`
  debe dar 0; si no, mapear los valores antes de crear las FK).
- [ ] 2.3 Crear las FK con `02-prospectos-oportunidad-fk.sql` (el renombre ya esta hecho a mano: antes de
  aplicar, verificar en `RDB$RELATION_FIELDS` que existe `COD_ETAPA_OPORTUNIDAD` y no
  `COD_ESTAPA_OPORTUNIDAD`; si no es asi, parar y avisar). Despues verificar con
  `get_constraints` que `PROSPECTOS` tiene las 4 FK nuevas. Verificar tambien que un
  `UPDATE PROSPECTOS SET COD_ESTADO_OPORTUNIDAD = -1 WHERE COD_PROSPECTO = <uno>` falla por FK (dentro de
  una transaccion que se revierte).

## 3. Datos de origen Meta

- [ ] 3.1 Crear `PROSPECTOS_META` y `PROSPECTOS_META_RESPUESTAS` con `03-prospectos-meta.sql`. Verificar
  con `extract_ddl` que las dos tablas existen con sus FK e indices, y con una prueba en transaccion
  revertida: insertar un lead con 2 respuestas, leerlas por `ORDEN`, borrar el lead y comprobar que las
  respuestas desaparecen (cascada).

## 4. Log del webhook

- [ ] 4.1 Ampliar `META_WEBHOOK_LOG` con `04-meta-webhook-log-ampliar.sql`. Verificar con `extract_ddl` que
  tiene `COD_EVENTO`, `PAGE_ID` y `ESTADO` mas `CK_META_WEBHOOK_LOG_ESTADO`, y que un `UPDATE ... SET
  ESTADO = 'PENDIENTE'` falla (en transaccion revertida).
- [ ] 4.2 Comprobar que `PROC_META_VERIFICAR` no se rompio: ejecutarlo con `P_MODE = 'subscribe'`, el token
  de la rutina y un desafio, y verificar que devuelve el desafio y que la fila nueva tiene
  `FIRMA = 'VERIFICACION'` y `ESTADO = 'RECIBIDO'`. Borrar esa fila de prueba despues.

## 5. Integracion

- [ ] 5.1 `get_dependencies` de `PROSPECTOS`, `META_WEBHOOK_LOG` y `PROSPECTOS_META`: confirmar que no
  quedaron objetos invalidos y que `PROC_META_VERIFICAR` sigue compilado. Verificar el resultado en el
  reporte del apply.

## Workflow follow-up

- Archivar el change con `jkmate-archive` una vez aplicados los scripts; ofrece adoptar y subir la
  migracion al repositorio central.
- Validar con el cliente los valores sembrados de estados y etapas de oportunidad.

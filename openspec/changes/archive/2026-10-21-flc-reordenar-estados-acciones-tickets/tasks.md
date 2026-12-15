## 1. Preparación

- [x] 1.1 Carpeta destino en `db-scripts/`: `db-scripts/misTicketsInterno/` (confirmado por el
  desarrollador — mismo criterio que `dashboardTicketsInterno` en el change anterior).
- [x] 1.2 No hace falta `tomar_formulario_inspeccion` de ningún formulario — este change no crea ni
  modifica ningún control/evento, solo tablas de catálogo, macros de configuración y 2 procedures
  standalone.

## 2. Catálogo de base de datos (estados y resultados)

Los 4 scripts de esta sección se corrieron manualmente (desarrollador, `firebird-escritura` no
conectado) y están en `aplicados/20261021-*.sql`. Verificado contra la base: catálogo de
`ESTADOS_RECLAMOS`/`RESULTADOS_RECLAMOS` y macros coinciden con lo esperado, con una excepción (ver
2.2 y 2.6).

- [x] 2.1 `alta-columna-activo-resultados.sql`: `ALTER TABLE RESULTADOS_RECLAMOS ADD ACTIVO
  SMALLINT DEFAULT 1`. Aplicado y verificado.
- [x] 2.2 `catalogo-estados-reclamos.sql`: renombrar `ESTADO` en los códigos 4 (`NUEVO`), 101
  (`ESPERANDO SU RESPUESTA`), 8 (`RESUELTO`); `VISIBLE_FILTRO=0` en los códigos 6, 7, 5. Aplicado,
  con un bug encontrado al verificar: no corrigió `VISIBLE_FILTRO` del código 4 (venía en 0 por ser
  legacy oculto) — corregido en 2.6.
- [x] 2.3 `catalogo-resultados-reclamos.sql`: `ACTIVO=1` en las 12 filas reutilizadas (incluye
  renombrar cod 18 a `PARA PRESUPUESTAR` y cod 17 a `ESPERANDO CONFIRMACIÓN DE CIERRE`, mover
  `COD_ESTADO_RECLAMO` de cod 11 (2→4) y cod 15 (3→8)); `ACTIVO=0` en las 7 filas legacy (cod 3, 10,
  2, 4, 9, 6, 102), sin tocarles el FK; `INSERT` de la fila nueva
  `ESPERANDO INFORMACIÓN DEL CLIENTE` bajo estado 101 con `ACTIVO=1` (generador le asignó cod 19).
  Aplicado y verificado fila por fila contra la base.
- [x] 2.4 `repuntar-macros-tickcierre-tickagend.sql`: `TICKCIERRE` de 102 a 5 (`FINALIZADO OK`);
  `TICKAGEND` de 9 a 14 (`EN GESTIÓN`). Aplicado y verificado (`TICKCIERRE=5`, `TICKAGEND=14`).
- [x] 2.5 Confirmado por el desarrollador que los 4 scripts ya se corrieron; movidos a `aplicados/`
  con prefijo `20261021-`.
- [x] 2.6 Fix del bug de 2.2: `fix-visible-filtro-nuevo.sql` — `UPDATE ESTADOS_RECLAMOS SET
  VISIBLE_FILTRO = 1 WHERE COD_ESTADO_RECLAMO = 4`. Aplicado y verificado (`aplicados/20261021-fix-visible-filtro-nuevo.sql`).

## 3. Semáforo del portal cliente: comparación por código

- [x] 3.1 `fix-semaforo-proc-get-mens-pend-x-cli.sql` (`PROC_GET_MENS_PEND_X_CLI`, 2 ocurrencias de
  la comparación reemplazadas por `COD_ESTADO_RECLAMO_SEM = 4`). Aplicado manualmente, releído el
  DDL real post-aplicación y confirmado byte a byte contra lo escrito.
  `aplicados/20261021-fix-semaforo-proc-get-mens-pend-x-cli.sql`.
- [x] 3.2 `fix-semaforo-proc-get-mensajes-pend-x-usu2.sql` (`PROC_GET_MENSAJES_PEND_X_USU2`, 1
  ocurrencia real). Aplicado manualmente, releído y confirmado byte a byte.
  `aplicados/20261021-fix-semaforo-proc-get-mensajes-pend-x-usu2.sql`.
- [x] 3.3 Confirmado por el desarrollador, movidos a `aplicados/` con prefijo `20261021-`.
  Pendiente: probar contra un cliente de prueba en estado `NUEVO` (ver 6.2).

## 4. Migración de tickets abiertos existentes

- [x] 4.1 Consulta de control "antes" corrida contra la base (2026-10-21): `AGENDADO`/`AGENDADO`
  (cod 9): 4; `EN TRÁMITE`/`EN GESTIÓN` (cod 14): 1259; `EN TRÁMITE`/`PARA REVISAR` (cod 11): 1;
  `INICIADO`/`INICIADO` (cod 3): 2.
- [x] 4.2 **Gap de proceso detectado**: el desarrollador ejecutó
  `07-migrar-tickets-abiertos-a-equivalente-activo.sql` antes de que el agente generara el respaldo
  fila por fila (el script lo dejaba como paso manual aparte en vez de generarlo y mostrarlo junto
  con el script, que es la secuencia correcta). El dato original de `COD_RESULTADO_RECLAMO` por
  ticket quedó irrecuperable (`DET_RECLAMOS_CLIENTES` se pisa in place, sin versionado histórico
  confiable). Aceptado sin rollback fila por fila en DESARROLLO (6 tickets, riesgo bajo, confirmado
  por el desarrollador) — **corregido para cualquier entorno futuro** (ver encabezado de
  `aplicados/20261021-migrar-tickets-abiertos-a-equivalente-activo.sql` y design.md "Risks"): el
  respaldo se genera y se muestra junto con el script de migración ANTES de pedir confirmación,
  nunca como instrucción para correr aparte.
- [x] 4.3 Confirmado por el desarrollador, movido a `aplicados/20261021-migrar-tickets-abiertos-a-equivalente-activo.sql`
  (sin archivo de rollback, ver 4.2).
- [x] 4.4 Consulta de control "después" corrida (2026-10-21): `EN GESTIÓN` pasó a 1263 (+4),
  `PARA REVISAR` a 3 (+2); `0` tickets abiertos en resultado `ACTIVO=0` (verificado con la query de
  control de este change).

## 5. Selectores de próxima acción

- [x] 5.1 Candidato encontrado: `PROC_GET_RESULTADOS_RECLAMOS` (webservice ya linkeado, categoría
  JKMTWEB3), devolvía todas las filas sin filtrar — shape exacto de un selector de próxima acción.
  No se pudo confirmar qué formulario lo consume (`detalleTicketInterno` no está tomado en este
  checkout); decisión del desarrollador: agregar `WHERE ACTIVO = 1` igual (cambio backend de bajo
  riesgo). Aplicado y verificado byte a byte.
  `aplicados/20261021-filtrar-activo-get-resultados-reclamos.sql`.

## 6. Testing

- [ ] 6.1 Testing automatizado (Playwright): `dashboardTicketsInterno`, `misTicketsInterno` y
  `misTickets` ya están en `playwright/formularios.json` (`detalleTicketInterno` no figura ahí). No
  se pudo correr en esta sesión: no hay ningún `playwright/local/<Entorno>.json` configurado en esta
  máquina (no versionados — ver `playwright/README.md`), así que no hay ningún project de Playwright
  disponible para ejecutar. Pendiente: correr `npm test -- -g "ticket"` (toolchain real del repo,
  nunca vía `Z:\`) en una máquina con el entorno configurado antes de dar el change por cerrado.
- [x] 6.2 Verificación manual (con el desarrollador, confirmado por chat 2026-10-21):
  - Cerrar un ticket (74819) sin presupuesto aprobado pendiente → resultado `FINALIZADO OK`, estado
    `FINALIZADO`. ✅
  - Agendar un evento sobre un ticket (74822) → resultado `EN GESTIÓN`, estado `EN TRÁMITE`. ✅
  - Crear un ticket nuevo (74820) → **falló primero**: quedó en estado `NUEVO` pero acción `INICIADO`
    (inactivo) en vez de `PARA REVISAR`. Ver 6.3 (hallazgo y fix). Reintentado tras el fix: ticket
    74824 quedó en `PARA REVISAR`/`NUEVO`, correcto. ✅
  - Semáforo del portal cliente: no verificado en esta sesión (requiere acceso al portal real) —
    queda como verificación pendiente, no bloquea el cierre (riesgo bajo, mismo comportamiento
    observable, cambio solo interno al procedure).

- [x] 6.3 **Hallazgo durante 6.2** (no detectado por el relevamiento de dependencias original): el
  alta de ticket nuevo no usa `CONFIGURACION_GENERAL.TICKINICI` sino una macro distinta,
  `ESTRCLAUTG` ("Reclamo Activo") — leída por `abm/emisionreclamo`
  (`eventos/170421171-FORM_SCRIPTS.js`, función `obtenerCodResultadoReclamoObligatorio`), que seguía
  apuntando a `3` (`INICIADO`, pasado a `ACTIVO=0` por este change). `TICKINICI` (creado en el change
  anterior, ya con el valor correcto `11`) no lo lee ningún código — quedaba sin uso real.
  **Fix (decisión del desarrollador: consolidar, no solo parchear el dato)**: se edita
  `eventos/170421171-FORM_SCRIPTS.js` para que lea `TICKINICI` en vez de `ESTRCLAUTG` (2
  ocurrencias: el nombre de macro pasado a `PROC_GET_CONFIG_GENERAL_X_MACRO` y el mensaje de error).
  `ESTRCLAUTG` queda sin uso (confirmado: ningún otro formulario tomado la referencia), no se borra
  ni se repunta.
  Relevamiento adicional encontrado al mismo tiempo: `PRESAPROTI` ("Presupuesto Aprobado") = `6`
  (`PRESUPUESTO APROBADO`, también `ACTIVO=0`), leída por `PROC_APR_PRES_TICKET_PORTAL` al aprobar
  un presupuesto — sin macro moderna equivalente para consolidar, se repunta su valor a `12`
  (`PARA AGENDAR`). Aplicado y verificado (`aplicados/20261021-repuntar-macro-presaproti.sql`).
  Pendiente: volver a crear un ticket para confirmar que ahora cae en `PARA REVISAR` (reintento de
  6.2).

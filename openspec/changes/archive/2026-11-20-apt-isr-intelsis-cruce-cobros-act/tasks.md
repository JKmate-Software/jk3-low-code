# Tasks

Todas las operaciones van contra **tepic-prod** con `firebird-clientes` (`base: "tepic-prod"`). Los
scripts están en `openspec/changes/apt-isr-intelsis-cruce-cobros-act/sql-prod/` y **no** pasan por
`db-scripts/`. Cada escritura lleva el ok explícito del desarrollador según la tabla D9 de
`design.md`: ni la aprobación del change ni un "seguí" genérico cuentan como ok. Se ejecuta una
sentencia por llamada a `execute-query` y se para en el primer error. Si el filtro responde
`SECURITY_ERROR`, el desarrollador corre la sentencia a mano, sin reescribirla.

## 1. Objetos TMP_ en tepic-prod

- [x] 1.1 Antes de crear nada, confirmar con `SELECT` sobre `RDB$RELATIONS`/`RDB$PROCEDURES` que no existen `TMP_ISR_INTELSIS`, `TMP_COBROS_ACT_RES`, `TMP_CRUCE_ISR_CORRIDAS`, `TMP_CRUCE_ISR_HIST`, `TMP_CRUCE_ISR`, `TMP_REGENERAR_COBROS_ACT` ni `TMP_PROC_COBROS_ACT`, y que el motor es 3.0 (`RDB$GET_CONTEXT('SYSTEM','ENGINE_VERSION')`). Verificación: las 7 búsquedas devuelven 0 filas.
- [x] 1.2 Mostrar al desarrollador el contenido actual de `sql-prod/01-tmp-tablas.sql`, `02-tmp-cruce-isr.sql` y `03-tmp-regenerar-cobros-act.sql`, con destino tepic-prod, y con un solo ok aplicarlos en ese orden. Los procedures se envían sin `SET TERM`. Verificación: `RDB$RELATIONS` muestra las 4 tablas, `RDB$PROCEDURES` los 2 procedures, y `SELECT COUNT(*) FROM TMP_CRUCE_ISR(0)` devuelve 0 con las tablas vacías.

## 2. Carga del Excel

- [x] 2.1 Escribir `sql-prod/cargar_isr_intelsis.py` según design D3. Recibe la ruta del `.xlsx` y la carpeta de salida y se corre con `python -I`. Genera `workspace/ISR/carga/carga-NNN.sql`, un `EXECUTE BLOCK` de 200 `INSERT` por archivo, con las 40 columnas más `NRO_FILA`, `CONTRATO_NORM` y `MOVID_EXCEL`, escapando comillas y con fechas `'AAAA-MM-DD'`, e imprime filas, contratos distintos y archivos generados. Verificación: informa 21.382 filas, 14.585 contratos y unos 107 archivos; el primer `INSERT` de `carga-001.sql` es `NRO_FILA` 4, 'Servicios Funerarios MA5060', 'A64F61BC-3E7B-41D1-B836-E2A8C52CF55E', 'SERV-0007', 9661, `MOVID_EXCEL` 'MA5060'; y `git check-ignore` confirma que `workspace/ISR/carga/` no se versiona.
- [x] 2.2 El desarrollador carga los lotes a mano en tepic-prod (isql/IBExpert, con `workspace/ISR/carga/carga-todo.sql`: suman ~25 MB, no se pueden enviar por `execute-query`). Cuando confirma la carga, el agente corre `sql-prod/04-resolver-puente-mig.sql` con su ok. Verificación: `COUNT(*)` de `TMP_ISR_INTELSIS` = 21.382 y `COUNT(DISTINCT CONTRATO_NORM)` = 14.585; la fila 4 coincide con el Excel; 'SERVICIOS FUNERARIOS MA5060' tiene `MIG_ID` 93389 y `MIG_CANT_COINCIDENTES` 1; se informa la distribución de `MIG_CANT_COINCIDENTES` (0 / 1 / >1).

## 3. Primera corrida y validación del cruce

- [x] 3.1 Con ok, y en horario de bajo uso que confirme el desarrollador, ejecutar `EXECUTE PROCEDURE TMP_REGENERAR_COBROS_ACT('2025-12-31', '2024-12-31', 'corrida inicial')`. Verificación: devuelve `NRO_CORRIDA` 1; `COUNT(*)` de `TMP_COBROS_ACT_RES` = `FILAS_RES` y todas sus filas tienen `NRO_CORRIDA` 1; la fila 1 de `TMP_CRUCE_ISR_CORRIDAS` tiene hora de inicio y fin, `CONTRATOS_EXCEL` = 14.585 y `CANT_AMBOS + CANT_SOLO_EXCEL` = 14.585.
- [x] 3.2 Validar el cruce con casos conocidos, solo con `SELECT`. Verificación: 'Servicios Funerarios MA5060' sale `AMBOS` en `TMP_CRUCE_ISR(0)`; `TMP_CRUCE_ISR(1)` no devuelve filas `AMBOS`; sus conteos por `CLASIFICACION` coinciden con la corrida 1 y con las filas de `TMP_CRUCE_ISR_HIST` de esa corrida; ninguna fila tiene `CLASIFICACION` NULL.
- [x] 3.3 Crear `docs/explorations/isr-intelsis-cruce-cobros-act-diferencias.md` con la foto de la corrida 1: conteo por `CLASIFICACION` × `MOTIVO_PRINCIPAL`, 3 ejemplos por grupo con sus columnas de diagnóstico y el tiempo que tardó la regeneración. Verificación: los conteos del documento suman `CANT_SOLO_EXCEL + CANT_SOLO_PROD` de la corrida 1.

## 4. Ciclo de análisis y corrección (se repite hasta que no haya diferencias)

- [x] 4.1 Analizar los grupos de `MOTIVO_PRINCIPAL` empezando por el más grande, incluido `SIN_CAUSA_DETECTADA`. Confirmar la causa de cada uno con consultas puntuales (`SELECT`) y registrar en el documento de diferencias la causa confirmada y la corrección propuesta: datos en producción, `PROC_COBROS_ACT`, o diferencia aceptada por el desarrollador. La pregunta abierta sobre la fecha (Excel por Financiamiento o por `CONTRATOS.FECHA`) se responde aquí con evidencia de `F_FUERA_VENTANA`/`F_FIN_FUERA_VENTANA`. Verificación: cada grupo de la última corrida tiene causa confirmada o queda marcado como pendiente, con ejemplos.
- [x] 4.2 Por cada corrección de datos, escribir `sql-prod/correcciones/NN-<slug>-rollback.sql` (los `SELECT` del estado actual de las filas que se tocan, ejecutados y guardados como `INSERT`/`UPDATE` inversos) y `sql-prod/correcciones/NN-<slug>.sql`, con códigos y sin nombres de clientes. Mostrar ambos y aplicar la corrección solo con su ok propio. Verificación: la cantidad de filas afectadas coincide con la anticipada y, antes de regenerar, `TMP_CRUCE_ISR` muestra el diagnóstico corregido de los contratos tocados.
- [x] 4.3 (Solo si la causa está en `PROC_COBROS_ACT`) Escribir `sql-prod/05-tmp-proc-cobros-act.sql` con la copia corregida `TMP_PROC_COBROS_ACT` (misma firma) y el `CREATE OR ALTER` de `TMP_REGENERAR_COBROS_ACT` que la usa (design D2b), aplicarlos con ok y registrar en el documento de diferencias que el arreglo definitivo requiere un change aparte (DESARROLLO + `db-scripts/` + migración). Verificación: la regeneración siguiente informa en `OBSERVACIONES` que usó la copia y `TMP_CRUCE_ISR_HIST` muestra cerrados los contratos de esa causa.
- [ ] 4.4 (Solo si cambia la firma de `PROC_COBROS_ACT` o de su copia) Escribir en `sql-prod/` el `ALTER TABLE TMP_COBROS_ACT_RES` y el `CREATE OR ALTER` de `TMP_REGENERAR_COBROS_ACT` con la lista de columnas nueva, y aplicarlos con ok. Verificación: la regeneración siguiente termina sin error y `TMP_COBROS_ACT_RES` tiene las columnas nuevas.
- [x] 4.5 Después de cada tanda de correcciones, regenerar con ok, con `P_OBSERVACIONES` describiendo qué se corrigió, y comparar `TMP_CRUCE_ISR_HIST` de la corrida N con la N-1. Verificación: en la corrida 2, `TMP_COBROS_ACT_RES` tiene solo filas de la corrida 2 y el historial conserva la 1; los contratos que figuran en N-1 y no en N corresponden a las correcciones registradas; el documento de diferencias suma una sección por corrida con sus conteos.
- [x] 4.6 Cerrar el ciclo cuando `TMP_CRUCE_ISR(1)` devuelva 0 filas, o cuando el desarrollador acepte explícitamente las diferencias que quedan. Verificación: la última corrida tiene `CANT_SOLO_EXCEL` = 0 y `CANT_SOLO_PROD` = 0, o el documento lista cada diferencia residual con la aceptación del desarrollador.

## 5. Cierre en tepic-prod

- [x] 5.1 Completar el documento de diferencias con el resumen final: causas, correcciones aplicadas con su archivo en `sql-prod/correcciones/`, arreglos del SP derivados a otro change y residuales aceptados. Verificación: cada corrida de `TMP_CRUCE_ISR_CORRIDAS` figura en el documento con sus conteos, copiados antes de borrar las tablas.
- [x] 5.2 Transferir los objetos `TMP_` a `apt-isr-intelsis-cruce-importes` (design D10) en lugar de eliminarlos: registrar en el documento de diferencias el inventario de lo que queda en tepic-prod (4 tablas con su cantidad de filas y 3 procedures) y el change que lo recibe. Verificación: `RDB$RELATIONS`/`RDB$PROCEDURES` muestran los 7 objetos, el documento los lista, y `apt-isr-intelsis-cruce-importes` tiene su task de `DROP` con `99-tmp-drop.sql`.

## 6. Testing

- [ ] 6.1 Testing automatizado (Playwright): no aplica. El change no toca ningún formulario de `JK3-ADA/Forms/` ni de `playwright/formularios.json`, así que no hay `npm test -- -g "<formulario>"` que correr. La verificación son las consultas SQL de cada task. Verificación: confirmar que `git status` no muestra cambios fuera de `openspec/changes/apt-isr-intelsis-cruce-cobros-act/` y `docs/explorations/`.
- [ ] 6.2 Verificación manual: el desarrollador revisa el documento de diferencias y confirma que cada causa y cada corrección aplicada en producción son correctas desde el negocio. Verificación: confirmación explícita del desarrollador (captura del resumen final o descripción de lo revisado).

## Workflow follow-up

- Archivar con `jkmate-archive` cuando el ciclo esté cerrado y los `TMP_` transferidos a `apt-isr-intelsis-cruce-importes`. No hay scripts en `db-scripts/` ni filas de auditoría en DESARROLLO de este change: no corresponde subir migraciones.
- Si en 4.3 surgió un arreglo de `PROC_COBROS_ACT`, proponerlo como change propio con `jkmate-propose`, que va a correr `JKMT_DONDE_SE_USA` sobre el SP.

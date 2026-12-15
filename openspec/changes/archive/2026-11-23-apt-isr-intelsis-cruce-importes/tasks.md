# Tasks

Todas las operaciones van contra **tepic-prod**, con `firebird-clientes` (`base: "tepic-prod"`). Los
scripts están en `openspec/changes/apt-isr-intelsis-cruce-importes/sql-prod/` y **no** pasan por
`db-scripts/`.

- Cada escritura lleva el ok explícito del desarrollador, según la tabla D7 de `design.md`.
- Se ejecuta una sentencia por llamada a `execute-query`, con `change: "apt-isr-intelsis-cruce-importes"`,
  y se para en el primer error.
- Si el filtro responde `SECURITY_ERROR`, el desarrollador corre la sentencia a mano sin reescribirla.

## 1. Herencia

- [x] 1.1 Verificar que siguen en tepic-prod los 7 objetos heredados de `apt-isr-intelsis-cruce-cobros-act` (design D1) y que no existen `TMP_ISR_PAR`, `TMP_CRUCE_IMP_HIST`, `TMP_EMPAREJAR_ISR` ni `TMP_CRUCE_IMPORTES`. Verificación: 4 tablas y 3 procedures heredados presentes, 0 de los nuevos; `COUNT(*)` de `TMP_ISR_INTELSIS` = 21.382; `TMP_COBROS_ACT_RES` tiene solo filas de la última corrida de `TMP_CRUCE_ISR_CORRIDAS`; `SELECT COUNT(*) FROM TMP_CRUCE_ISR(1)` = 0.

## 2. Objetos nuevos

- [x] 2.1 Mostrar al desarrollador el contenido actual de `sql-prod/01-tmp-importes-tablas.sql`, `02-tmp-emparejar-isr.sql`, `03-tmp-cruce-importes.sql` y `04-tmp-regenerar-cobros-act-v2.sql`, partidos con `partir-sql.ps1` (7 + 1 + 1 + 1 sentencias), y con un solo ok aplicarlos en ese orden. Verificación: `RDB$RELATIONS` muestra `TMP_ISR_PAR` y `TMP_CRUCE_IMP_HIST`; `RDB$RELATION_FIELDS` muestra las 5 columnas nuevas de `TMP_CRUCE_ISR_CORRIDAS`; `RDB$PROCEDURES` muestra `TMP_EMPAREJAR_ISR` y `TMP_CRUCE_IMPORTES` con `RDB$VALID_BLR` = 1, y `TMP_REGENERAR_COBROS_ACT` con 4 parámetros de entrada.
- [x] 2.2 Antes de la primera corrida, probar el emparejamiento y el cruce solo con lectura. `TMP_ISR_PAR` está vacía, así que se valida el nivel 'C', que no depende de ella. Verificación: `TMP_CRUCE_IMPORTES('C', 0.01)` devuelve para la propuesta 122913 (CEN6894) la fila `ABONOS_TOTAL_ANIO_ACT` con `DIFERENCIA` ≈ 3.015; `TMP_CRUCE_IMPORTES('R', 0.01)` devuelve 0 filas.

## 3. Primera corrida de importes

- [x] 3.1 El desarrollador ejecuta en IBExpert `EXECUTE PROCEDURE TMP_REGENERAR_COBROS_ACT('2025-12-31', '2024-12-31', 'Corrida 5: primera con cruce de importes (TMP_PROC_COBROS_ACT v3)', 0.01)` y hace commit. Verificación: `NRO_CORRIDA` 5; `CANT_SOLO_EXCEL` = 0 y `CANT_SOLO_PROD` = 0; la fila 5 de `TMP_CRUCE_ISR_CORRIDAS` tiene `TOLERANCIA` 0,01 y los 4 conteos de importes; `COUNT(*)` de `TMP_CRUCE_IMP_HIST` de la corrida 5 = `CELDAS_DIF_IMP_C` + `CELDAS_DIF_IMP_R`; se informa el tiempo de la corrida.
- [x] 3.2 Validar el emparejamiento con `SELECT`. Verificación: en `TMP_ISR_PAR`, ningún `NRO_FILA` ni `COD_CONTRATO` no nulo se repite; CEN6894 queda con las filas 18.859 → 138156 y 18.860 → 138155 por `ARTICULO`; se informa la distribución por `METODO` (`ARTICULO` / `SOLO_TOTAL` / `SIN_PAR`), con unas 19 filas `SIN_PAR` del Excel según el Context de design.
- [x] 3.3 Crear `docs/explorations/isr-intelsis-cruce-importes-diferencias.md` con la foto de la corrida 5: conteo por `NIVEL` × `COLUMNA` (cantidad y suma de `DIFERENCIA`), contratos de Intelisis con diferencia, 3 ejemplos por columna y la distribución de `METODO_PAR`. Verificación: los conteos del documento suman `CELDAS_DIF_IMP_C` y `CELDAS_DIF_IMP_R` de la corrida 5.

## 4. Ciclo de análisis y corrección (se repite hasta cerrar)

- [x] 4.1 Analizar las diferencias de nivel 'C' empezando por la columna con más contratos, y usar el nivel 'R' para explicarlas. Confirmar cada causa con consultas puntuales y registrarla en el documento junto con la corrección propuesta: datos, copia del SP o diferencia a consultar con Contabilidad. Verificación: cada columna con diferencias en la última corrida tiene causa confirmada o queda marcada como pendiente, con ejemplos.
- [x] 4.2 Por cada corrección de datos, escribir `sql-prod/correcciones/NN-<slug>-rollback.sql` (estado actual, extraído con `SELECT`) y `NN-<slug>.sql`, con códigos y sin nombres de clientes. Mostrar los dos y aplicar con ok propio. Verificación: las filas afectadas coinciden con las anticipadas.
- [x] 4.3 (Solo si la causa está en el SP) Escribir `sql-prod/NN-tmp-proc-cobros-act-vN.sql` partiendo de la v3 (`openspec/changes/archive/2026-11-20-apt-isr-intelsis-cruce-cobros-act/sql-prod/07-tmp-proc-cobros-act-v3.sql`), con los ajustes limitados a ventas < 01/01/2026, y aplicarlo con ok. Verificación: `RDB$VALID_BLR` = 1, el largo del fuente coincide con el esperado y el ajuste queda anotado para el change definitivo de `PROC_COBROS_ACT`.
- [x] 4.4 (Solo si el emparejamiento resultó insuficiente) Ajustar `02-tmp-emparejar-isr.sql` y reaplicarlo con ok. Verificación: los casos mal emparejados que lo motivaron quedan con la pareja correcta en la corrida siguiente.
- [x] 4.5 Después de cada tanda de correcciones, el desarrollador regenera con `P_OBSERVACIONES` describiendo qué se corrigió. Comparar `TMP_CRUCE_IMP_HIST` de la corrida N con la N−1. Verificación: el cruce de cantidades sigue en 0; las diferencias que desaparecen corresponden a las correcciones registradas; el documento suma una sección por corrida con sus conteos.
- [x] 4.6 Cerrar el ciclo cuando `TMP_CRUCE_IMPORTES('C', tol)` devuelva 0 filas, o cuando el desarrollador acepte explícitamente lo que queda (con respuesta de Contabilidad si es criterio de negocio). Verificación: la última corrida tiene `CONTRATOS_DIF_IMP` = 0, o el documento lista cada diferencia residual con su aceptación. Las diferencias de nivel 'R' que quedan con el nivel 'C' en 0 (reparto entre artículos) se documentan como aceptadas o corregidas.

## 5. Cierre en tepic-prod

- [x] 5.1 Completar el documento de diferencias con el resumen final: copia de `TMP_CRUCE_ISR_CORRIDAS` (corridas 1 a N, con las columnas de importes), causas, correcciones con su archivo, ajustes de la copia del SP para el change definitivo (los 4 heredados y los nuevos) y residuales aceptados. Verificación: cada corrida figura con sus conteos.
- [x] 5.2 **Transferida (2026-11-23) a `apt-proc-consulta-isr-tepic`, task 6.1**: el change se archiva con el drop pendiente porque los `TMP_` siguen sirviendo para comparar hasta ≈ 2026-11-28. El script queda en `archive/2026-11-23-apt-isr-intelsis-cruce-importes/sql-prod/`. Texto original: con ok propio, ejecutar `sql-prod/99-tmp-drop.sql` (19 sentencias: los 18 `TMP_` más `PROC_COBROS_ACT`, reemplazado por `PROC_CONSULTA_ISR_TEPIC`, con respaldo en `sql-prod/99-rollback-proc-cobros-act.sql`; antes, exportar `TMP_CUOTAS_INFLADAS`; `TMP_ISR_AJUSTES` ya está copiada en `ISR_AJUSTES`). Verificación: `RDB$RELATIONS`/`RDB$PROCEDURES` no devuelven ninguno de los 19 objetos.

## 6. Testing

- [x] 6.1 Testing automatizado (Playwright): no aplica. El change no toca ningún formulario de `JK3-ADA/Forms/` ni de `playwright/formularios.json`, así que no hay `npm test -- -g "<formulario>"` que correr. La verificación son las consultas SQL de cada task. Verificación: `git status` no muestra cambios fuera de `openspec/changes/apt-isr-intelsis-cruce-importes/` y `docs/explorations/`.
- [x] 6.2 Verificación manual: el desarrollador revisa el documento de diferencias y confirma que cada causa y cada corrección aplicada en producción son correctas desde el negocio. Verificación: confirmación explícita del desarrollador (captura del resumen final o descripción de lo revisado). Confirmado por el desarrollador el 2026-11-23.

## Workflow follow-up

- Archivado el 2026-11-23 con el ciclo cerrado; la eliminación de los `TMP_` pasó a `apt-proc-consulta-isr-tepic` (task 6.1). No hay scripts en `db-scripts/` ni filas de auditoría en DESARROLLO de este change: no corresponde subir migraciones.
- Proponer con `jkmate-propose` el arreglo definitivo de `PROC_COBROS_ACT` (DESARROLLO + `db-scripts/` + migración), con todos los ajustes de la copia `TMP_PROC_COBROS_ACT`. Ese change corre `JKMT_DONDE_SE_USA` sobre el SP.

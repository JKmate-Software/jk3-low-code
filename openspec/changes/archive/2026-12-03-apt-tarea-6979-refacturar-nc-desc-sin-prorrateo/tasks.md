# Tasks

Bases y scripts:

- **Bases** (`firebird-clientes`):
  - `base: "tepic-prod"`: relevamiento, refacturación y controles.
  - **La copia:** alias que informe el desarrollador (en la #6957 fue `tepic-isr`). Sirve para el ensayo y
    la comparación de asientos (design D4).
- **Scripts:** en `db-scripts/TEPIC_NCDESC_REHACER/otras-bases/`, son bases de cliente y quedan fuera del
  flujo de `pendientes/`:
  - [tepic-prod-01-relevamiento-nc-desc.sql](../../../db-scripts/TEPIC_NCDESC_REHACER/otras-bases/tepic-prod-01-relevamiento-nc-desc.sql);
  - [tepic-prod-02-refacturar-nc-desc.sql](../../../db-scripts/TEPIC_NCDESC_REHACER/otras-bases/tepic-prod-02-refacturar-nc-desc.sql);
  - [tepic-copia-03-regenerar-asientos-ncdesc.sql](../../../db-scripts/TEPIC_NCDESC_REHACER/otras-bases/tepic-copia-03-regenerar-asientos-ncdesc.sql);
  - [tepic-copia-04-comparacion-asientos-ncdesc.sql](../../../db-scripts/TEPIC_NCDESC_REHACER/otras-bases/tepic-copia-04-comparacion-asientos-ncdesc.sql).
- **Ejecución (design D8):**
  - **DDL:** con ok del desarrollador por script, lo corre el agente con el parámetro `change`. Si
    `validateSql` lo rechaza, lo corre el desarrollador a mano. No se reescribe.
  - **Ejecuciones de SPs que escriben en prod:** ok por corrida y parámetro `change`.
  - **Consultas de lectura:** sin parámetro `change`.
- **Excepción de tepic-prod:** vence alrededor del 2026-12-01. Si el change sigue abierto después de esa
  fecha, preguntar si sigue vigente antes de escribir en prod.

## 1. Relevamiento en tepic-prod

- [x] 1.1 Con ok, crear las tablas `TMP_NCP_*` y el SP `TMP_NCP_RELEVAR` (pasos 1 y 2 del script 01).
  Anotar los 4 objetos en `openspec/changes/apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md`
  (Confirmados).

  Verificación: `RDB$RELATIONS` muestra las 3 tablas y `RDB$PROCEDURES` muestra `TMP_NCP_RELEVAR` con
  `RDB$VALID_BLR = 1`; las 4 filas figuran en `objetos-a-borrar.md`.
- [x] 1.2 Prueba chica: `SELECT * FROM TMP_NCP_RELEVAR('2026-11-11', '2026-11-11')` y la consulta R4.
  Verificación:
  - N-0001-00006499 queda `MAL_REPARTO` con 2 líneas esperadas, ATAU-4200 + SERV-0007, que suman 125,27;
  - la factura de origen es F-0001-90003103, con `ORIGEN_TIPO = 'CUOTA'`;
  - se anota el tiempo de la corrida.
- [x] 1.3 Correr `TMP_NCP_RELEVAR` mes por mes, de 2025-01 a 2026-11. Si un mes tarda demasiado, lo corre
  el desarrollador en SQLHammer.

  Verificación: R1 muestra los 23 meses, y desde 2026-11-14 no aparecen NC `MAL_*` (corte del circuito
  corregido). Si aparecen, se investiga antes de seguir.

## 2. Validación del universo

- [x] 2.1 Revisar R1 y R3 y anotar en `docs/explorations/6979-refacturar-nc-desc-sin-prorrateo.md`:
  - conteos por categoría y período;
  - una muestra de 5 casos `MAL_REPARTO` y de todos los `MAL_IVA`;
  - los `DOBLE_DESC`.

  Verificación:
  - `DOBLE_DESC` coincide con los 12 casos de ene–sep/2025; si no, se revisa el criterio de D3;
  - `MAL_IVA` está cerca de los 4 casos y `MAL_*` cerca de las 1.176 facturas del análisis de #6768. Si la
    diferencia es grande, se explica en la nota.
- [x] 2.2 Si `SIN_ORIGEN`, `ORIGEN_AMBIGUO` o `TOTAL_DISTINTO` tienen más de un puñado de casos, revisar 2 o
  3 de cada uno con el desarrollador y decidir si se ajusta D2 (y se vuelve a relevar) o si quedan afuera.

  Verificación: la decisión queda anotada en la nota de 2.1 y, si cambia D2, también en design.md.
- [x] 2.3 El desarrollador valida el listado (R2 y la nota).

  Verificación: su ok explícito sobre la cantidad de NC a refacturar, anotado en la nota con la fecha.

## 3. Ensayo de la refacturación en la copia

- [x] 3.1 El desarrollador restaura un backup de tepic-prod posterior al relevamiento en la copia, o
  informa el alias. El agente corre los pasos 1 a 3 del script 02 en la copia y verifica que
  `TMP_NCP_UNIVERSO` coincide con prod (cantidad por categoría).

  Prueba con el caso testigo:
  `SELECT * FROM TMP_NCP_REFACTURAR(1, <cod_usuario>, NULL, NULL, 10280, 'N-0001-00006499')`.

  Verificación:
  - NC nueva con ATAU-4200 + SERV-0007 = 125,27;
  - alícuotas con 2 decimales y `ROUND(SUM)` igual al IVA;
  - original con `ANULADO = 1` y fila en `COMPROBANTES_CANCELADOS` con motivo 1 y reemplazo;
  - `ASIENTOS_MODULOS` y `CUOTAS` apuntan a la nueva;
  - cabecera de la nueva revisada contra la original: datos CFDI, `FECHA_CONTABLE` y que no herede el UUID
    (riesgo de design).
- [x] 3.2 En la copia, probar `TMP_NCP_REVERTIR(10280, 'N-0001-00006499')` y volver a refacturar.

  Verificación: después de revertir, la original vuelve a `ANULADO = 0`, sin fila de cancelación y con
  `CUOTAS`/`ASIENTOS_MODULOS` apuntando a ella. Después de refacturar de nuevo, `ESTADO = 'OK'`.
- [x] 3.3 En la copia, refacturar todo por período con
  `TMP_NCP_REFACTURAR(50, <cod_usuario>, <desde>, <hasta>, NULL, NULL)` hasta `PENDIENTES = 0`. Las NC que
  fallen se excluyen con el motivo del mensaje (`ESTADO = 'EXCLUIDA'`, `MOTIVO_EXCLUSION`).

  Verificación:
  - K1 da todo `OK` o `EXCLUIDA` con motivo;
  - K3 devuelve 0 filas;
  - se anota el tiempo por tanda para elegir el tamaño en prod (Open Question de design).

## 4. Comparación de asientos en la copia y entregable

- [x] 4.1 Correr los pasos 1 y 2 de `tepic-copia-03-...sql` en la copia.

  Verificación: las 3 tablas `TMP_NCP_ASI_*` y los SPs `TMP_NCP_CARGAR`/`TMP_NCP_REGENERAR` están con
  `RDB$VALID_BLR = 1`.
- [x] 4.2 Antes de regenerar, el desarrollador confirma para este change la excepción `WHEN ANY DO` de
  `TMP_NCP_REGENERAR` (design D7).

  Verificación: ok explícito, anotado en la nota de 2.1. Sin ok, se reemplaza por tandas sin `WHEN` y se
  actualiza design D7.
- [x] 4.3 Correr `SELECT * FROM TMP_NCP_CARGAR` y `TMP_NCP_REGENERAR(5)`; después, `TMP_NCP_REGENERAR(200)`
  en tandas hasta `PENDIENTES = 0`.

  Verificación: C1 de `tepic-copia-04-...sql` da todo `OK` o con el motivo explicado. N-0001-00006499
  regenerada queda balanceada y con el haber de 4104 = 125,27.
- [x] 4.4 Correr C2, C3 y B.

  Verificación:
  - C3: `ACTUAL_4104 = DEBIO_4104 = TOTAL_ORIGINAL = TOTAL_VIGENTE` (±0,01), porque la refacturación no
    cambia totales;
  - B: cada período cierra (debe = haber ±0,01);
  - cada NC de C2 tiene su motivo anotado.
- [x] 4.5 Generar `docs/explorations/6979-ajuste-asientos-nc-desc-prorrateo.xlsx` (Python + openpyxl, script
  en el scratchpad), con 4 hojas:
  - **Ajuste mensual:** B.
  - **Detalle:** A.
  - **Controles:** C2 y las NC excluidas o no refacturadas, por categoría.
  - **Notas:** criterio, signos, universo, exclusiones y aviso de que las cuentas salen de la
    configuración actual.

  Verificación: el agente relee el Excel; los totales por período de "Detalle" coinciden con "Ajuste
  mensual" y el conteo de NC coincide con C1.
- [x] 4.6 Completar la nota de 2.1 con el resultado (totales por período, cuentas que cambian, casos de
  control). Comentar la tarea #6979 con el resumen y la ruta del Excel (`agregar_comentario_tarea`, con el
  texto mostrado antes al desarrollador).

  Verificación: `listar_comentarios_tarea(6979)` muestra el comentario.

## 5. Refacturación en tepic-prod

- [x] 5.1 Con ok, crear en tepic-prod `TEPIC_NCDESC_REHACER`, `TMP_EX_NCP_CONTROL`, `TMP_NCP_REFACTURAR` y
  `TMP_NCP_REVERTIR` (pasos 1 y 2 del script 02). Anotar en `objetos-a-borrar.md` los SPs y la excepción.
  `TEPIC_NCDESC_REHACER` se anota como traza que no se borra.

  Verificación: objetos con `RDB$VALID_BLR = 1`, filas en `objetos-a-borrar.md`.
- [x] 5.2 Volver a correr `TMP_NCP_RELEVAR` en prod para los períodos del universo y comparar R1 con el
  validado en 2.3. Con ok sobre la diferencia, si la hay, correr la carga (paso 3 del script 02).

  Verificación: `TEPIC_NCDESC_REHACER` tiene la cantidad validada, en `PENDIENTE`.
- [x] 5.3 Refacturar en prod el caso testigo y después período por período (tanda según 3.3), con ok por
  período. Entre período y período:
  - K2: las NC nuevas del período anterior timbradas o en cola, sin rechazos del PAC;
  - K3: 0 filas.

  Si aparece un rechazo con una causa nueva, se para y se analiza.

  Verificación: K1 da todo `OK` o `EXCLUIDA` con motivo. K2 sin rechazos y K3 vacío al terminar cada
  período.
- [x] 5.4 Al terminar, K2 completo: las NC nuevas timbradas y las originales con la cancelación procesada.
  Las cancelaciones que el SAT deja pendientes de aceptación del receptor se listan en la nota como
  pendiente, sin bloquear.

  Verificación: la nota de 2.1 tiene el cierre (refacturadas, excluidas, timbradas, cancelaciones
  pendientes). Si el ensayo y prod difieren en la cantidad, se explica.

## Testing

- **Testing automatizado (Playwright):** no aplica. No se tocan formularios.
- **Verificación manual:**
  - el desarrollador abre en el formulario de comprobantes la NC nueva del caso testigo y su CFDI
    timbrado, y confirma con una captura que el detalle tiene las dos líneas;
  - la contadora revisa el Excel (fuera del change).

## Workflow follow-up

- Fuera de alcance: decidir en otra tarea qué hacer con las NC `DOBLE_DESC` (doble descuento de 2025) y
  con las `SIN_ORIGEN`/`ORIGEN_AMBIGUO` que hayan quedado afuera.
- La limpieza de los `TMP_NCP_*` de prod y de la copia la hace `apt-limpieza-fin-excepcion-tepic-prod`.
- Archivar con `jkmate-archive` cuando 4.6 y 5.4 estén entregados.

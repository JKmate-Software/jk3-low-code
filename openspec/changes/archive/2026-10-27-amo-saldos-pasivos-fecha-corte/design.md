## Context

Motivación en proposal.md. Estado actual relevante, verificado en DESARROLLO el 2026-10-19:

- `PROC_LLENAR_SEMI_PAGOS_PAS_JK3` (webservice homónimo) arma el universo de Pagos Pasivos Financieros en la
  tabla semi `SEMI_PAGOS_CUENTAS_PASIVOS` y calcula `MONTO_PASIVO = D.HABER − SUM(P.MONTO_PAGADO)` sobre
  todos los pagos con movimiento no revertido, sin mirar su fecha. Resuelve el tercero por proveedor, empleado
  o cliente (gana el último que no sea nulo) y filtra `NRO_DOCUMENTO_IN` después de resolverlo.
  `PROC_GET_SEMI_PAGOS_PASI_JK3` agrega Empresa (`EMPRESAS.RAZON_SOCIAL` por `TIPOS_COMPROBANTES.COD_EMPRESA`),
  Concepto y Comprobante (`COALESCE(NRO_COMPROBANTE, NRO_COMPROBANTE_FONDO)`).
- `MOVIMIENTOS_FONDOS.FECHA` es `TIMESTAMP`. El SP actual la compara con `BETWEEN` contra parámetros `DATE`.
  En DESARROLLO ningún movimiento desde 2025 tiene hora distinta de 00:00. En Plenitud no se pudo verificar
  (`firebird-lectura` sin conexión).
- `PAGOS_PASIVOS` (PK `COD_MOVIMIENTO_FONDO, COD_CUENTA, ITEM, COD_USUARIO, COD_MOVIMIENTO_FONDO_PAGO`)
  vincula cada pago con la línea del pasivo. Al revertir un pago, `PROC_SET_REVERTIR_MOV_FONDO_JK3` y
  `PROC_UPD_ANULAR_MOVIMIENTO_JK3` borran sus filas.
- Montos: `DET_MOVIMIENTOS_FONDOS.HABER` es `NUMERIC(18,2)` y `PAGOS_PASIVOS.MONTO_PAGADO` es `NUMERIC(12,3)`.
  Textos: `CUENTAS_FONDOS.DESCRIPCION`, `DET_MOVIMIENTOS_FONDOS.LEYENDA`, `MOVIMIENTOS_FONDOS.CONCEPTO` y
  `EMPRESAS.RAZON_SOCIAL` son `VARCHAR(50)`. `NRO_COMPROBANTE` es `CHAR(15)`.
- La base es `ISO8859_1`. El único tipo de comprobante que empieza con "Reversi" es "Reversión de fondos".
- El desplegable Cuenta de Pagos Pasivos Financieros (`COD_CUENTA`, SELECT AJAX) usa
  `DATASET = SELECT * FROM PROC_GET_CUENTAS_FONDOS_PASIVOS` (`COD_CUENTA`/`DESCRIPCION`).

## Goals / Non-Goals

**Goals:**
- Que con "Saldo al" igual a hoy el resultado sea el mismo que en Pagos Pasivos Financieros (mismo universo,
  misma resolución de tercero, mismo cálculo), cambiando solo el corte por fecha de los pagos.
- Que toda la lógica (validación, cálculo, totales) quede en la base (BD-01).

**Non-Goals:**
- Reutilizar o refactorizar `PROC_LLENAR_SEMI_PAGOS_PAS_JK3`: la lógica se duplica a propósito para no tocar
  el circuito de pago.
- Corregir que el SP actual no excluya las altas revertidas (observación aparte, fuera de alcance).

## Decisions

### D1 — SP público + privado, sin tabla semi
`PRV_GET_SALDOS_PASIVOS_CORTE` devuelve las filas con `SUSPEND`. `PROC_LIST_SALDOS_PASIVOS_CORTE`, el que
invoca el webservice, valida los parámetros, calcula los totales y reenvía las filas con el contrato
`RESULTADO`/`MENSAJE_ERROR` y los totales repetidos en cada fila. El privado confía en que el llamador validó.
- *Alternativa:* tabla semi + `FILTRO` como en el formulario de pagos. Descartada: es una consulta de solo
  lectura, sin selección ni edición de filas, y la tarea pide devolver las filas directo.

### D2 — Totales calculados en el SP (doble lectura del privado)
El público primero suma sobre `PRV_GET_SALDOS_PASIVOS_CORTE(...)` y después recorre el mismo privado para
devolver las filas con `TOTAL_MONTO_ORIGINAL`, `TOTAL_PAGADO_CORTE` y `TOTAL_SALDO_CORTE`. El JS toma los
totales de `res[0]`.
- *Alternativa:* sumar las columnas en JS. Descartada por BD-01 (montos calculados fuera de la base).
- *Alternativa:* una fila de totales al final del resultado. Descartada: mezclaría filas de pasivos con una
  fila de totales en la grilla y en el Excel.
- *Costo:* el privado se ejecuta dos veces. El universo está acotado (solo cuentas con
  `GENERA_PAGO_PASIVO = 1` y al menos un criterio), así que se acepta.

### D3 — Comparación de fechas por día completo
Sobre `MOVIMIENTOS_FONDOS.FECHA` (`TIMESTAMP`) se usan intervalos semiabiertos:
`FECHA >= desde AND FECHA < DATEADD(1 DAY TO hasta_efectivo)`, con `hasta_efectivo` = el menor entre
`FECHA_HASTA` y `FECHA_CORTE`, que deja afuera las altas posteriores al corte. Los pagos cuentan si
`FECHA < DATEADD(1 DAY TO FECHA_CORTE)`. Un extremo `FECHA_DESDE` vacío no limita.
- *Alternativa:* `BETWEEN` con `DATE`, como el SP actual. Descartada: si un movimiento tuviera hora, quedaría
  afuera un pago o un alta del mismo día del corte. Con los datos actuales, sin hora, los dos criterios dan
  lo mismo.

### D4 — Exclusión de "Reversión de fondos" sin literal acentuado
Se usa `NOT (T.TIPO_COMPROBANTE STARTING WITH 'Reversi')`, el mismo criterio que
`PRV_GET_CESIONES_X_CONTRATO` usa para `TIPO_CAMBIO`. Evita que el literal con "ó" cambie de bytes según el
charset con el que se guarde o ejecute el script en una base `ISO8859_1`.

### D5 — Saldo > 0
Se listan solo los pasivos con saldo al corte > 0, igual que el SP actual (`D.HABER > pagado`), confirmado
por el desarrollador el 2026-10-19. Así, con corte = hoy, la consulta y Pagos Pasivos Financieros listan los
mismos pasivos.

### D6 — Validaciones en el SP, el JS solo informa
`PROC_LIST_SALDOS_PASIVOS_CORTE` devuelve una única fila con `RESULTADO = 0` y `MENSAJE_ERROR` cuando:
falta `P_FECHA_CORTE`; faltan los otros cuatro criterios a la vez; o `P_FECHA_DESDE > P_FECHA_HASTA`.
`P_NRO_DOCUMENTO` en blanco se trata como nulo. El evento de búsqueda limpia la grilla y los totales, llama al
webservice y, si `res[0].RESULTADO == 0`, muestra `MENSAJE_ERROR` con `BSAlert`. Si el resultado viene vacío,
avisa que no hay pasivos.

### D7 — Formulario y controles
- Formulario en blanco: proceso `abm/consulta_saldos_pasivos` (prefijo `consulta_` como
  `abm/consulta_reasignaciones_saldos`), nombre "Saldos de pasivos financieros a fecha de corte", módulo
  `FONDOS`, categoría 421 "Consultas" (no la 419 "Movimientos" de 111741393, que es operativo) y plantilla 1.
  Sin `NOMBRE_TABLA`. Lo crea el desarrollador desde el IDE JK3: `crear_formulario` falló el 2026-10-19 sin
  detalle (el MCP tampoco encuentra `disCatProcesosJK3` para listar categorías).
- Filtros: `FECHA_DESDE`, `FECHA_HASTA`, `FECHA_CORTE` (FECHA, 27), `NRO_DOCUMENTO_IN` (INPUT TEXT, 1),
  `COD_CUENTA` (SELECT AJAX, 17, con el mismo `DATASET` que el de pagos, por CTRL-01). Botones `BTN_BUSCAR` y
  `BTN_EXPORTAR` (25).
- `GRILLA_SALDOS`: SELGRID (20) porque el formulario no es ABM (GRID-01). Sin selección ni edición. Columnas
  `FECHA`, `CUENTA_FONDO`, `TERCERO`, `NRO_DOCUMENTO`, `NRO_COMPROBANTE`, `LEYENDA`, `CONCEPTO`, `EMPRESA`,
  `MONTO_ORIGINAL`, `PAGADO_CORTE` y `SALDO_CORTE`. Las tres de importes llevan `CLASE` `jk_Numero` (GRID-02).
- Totales: `LBL_TOTAL_ORIGINAL`, `LBL_TOTAL_PAGADO` y `LBL_TOTAL_SALDO` (STATIC, 6) con `jk_Moneda` (CTRL-02).
  El JS escribe el número sin formato (EVT-01).
- Anchos solo por `RESPONSIVE`. Layout según el mockup de la tarea: fila 1 con fechas, fila 2 con Cuenta,
  Nro. documento y botones, grilla, y totales debajo.

### D8 — Eventos
- `SCRIPT` (`crear_evento_formulario`) con las funciones `limpiarResultado`, `buscarSaldos`, `mostrarTotales`
  y `exportarExcel`. Guarda el último resultado en una variable del formulario (`let ultimoResultado = []`).
- `onLoad`: carga `FECHA_CORTE` con la fecha del día.
- `click` de `BTN_BUSCAR` y de `BTN_EXPORTAR` (`crear_evento_control`): cada uno solo llama a su función.
  Antes de crearlos, confirmar el tipo de evento en `relaciones_controles` de `skills/esquema-eventos.json`.
- Parámetros nulos se omiten, no se mandan como `null` (convención de webservices).

### D9 — Exportación a Excel con `WebapiJKMT.exportar` (revisado 2026-10-21)
`exportarExcel` llama a `WebapiJKMT.exportar('PROC_LIST_SALDOS_PASIVOS_CORTE', <filtros de la última
búsqueda>, { _nombreArchivo_: 'Saldos pasivos al <fecha de corte>' }, ok, error)`. Es el "nuevo formato" de
exportación que pidió el desarrollador (fuente: `C:\Jakemate\ADA_VFS\Resources\api\cWebapiJKMT.js`, proyectado
en `api/` del formulario): el servidor (`Export/GenerarExcel`) vuelve a ejecutar el webservice con esos
filtros y devuelve el archivo para descargar. Mismo uso que `abm/mayor_contabilidad` y `abm/consulta_saldos`,
que solo pasan `_nombreArchivo_`.
- Se envían los filtros de la última búsqueda exitosa (no los controles en ese momento), para que el Excel
  tenga las mismas filas que la grilla. Se pasa una copia: `exportar` le agrega claves al objeto.
- Columnas y formato son los que arme el servidor, probablemente todas las columnas de salida del SP
  (`RESULTADO`, `MENSAJE_ERROR`, `COD_MOVIMIENTO_FONDO`, `ITEM` y `TOTAL_*` incluidos). El desarrollador lo
  aceptó así: "mientras el Excel muestre lo que dice el nuevo export, está bien". No se usan `_ocultarCod_` ni
  `_mapTitulo_` porque no hay documentación ni código del servidor que diga qué formato esperan.
- Siempre se pasa `callbackError` (muestra el error con `BSAlert`): sin él, `exportar` cae en `armarExcel(...)`,
  que se llama sin `this.` y tira ReferenceError.
- Sin filas, avisa con `BSAlert` y no llama al servidor.
- *Riesgo:* el change `amo-historial-reasignacion-saldos-favor` (2026-10-14) concluyó que `exportar` "no
  existe en el runtime". No se sabe si `Export/GenerarExcel` está publicado en DESARROLLO ni en Plenitud: lo
  confirma la prueba 4.4, y el desarrollador consulta con su superior si este formato es el definitivo.
- *Alternativa anterior:* `XLSX.utils.json_to_sheet` + `XLSX.writeFile` desde `ultimoResultado` con las 11
  columnas de la grilla (implementada y verificada el 2026-10-20). Reemplazada a pedido del desarrollador.

### D10 — Webservice y tipos de parámetro
Se usa `crear_webservice_desde_procedure` (`PROC_LIST_SALDOS_PASIVOS_CORTE`), que lo linkea al formulario.
Parámetros del SP: `P_FECHA_DESDE DATE`, `P_FECHA_HASTA DATE`, `P_FECHA_CORTE DATE`, `P_NRO_DOCUMENTO
VARCHAR(30)` y `P_COD_CUENTA INTEGER`. Después de crearlo, verificar con `consultar_parametros_webservice` los
nombres y tipos registrados (`Date`, `VarChar`, `Integer`) antes de escribir la llamada en JS: el nombre
registrado no siempre coincide con la firma del SP.

## Risks / Trade-offs

- [Pago revertido después del corte] Sus filas de `PAGOS_PASIVOS` se borran, así que el saldo al corte sale
  más alto que el real → limitación aceptada por el cliente; se documenta en la guía de usuario del HelpDesk
  al archivar (task 6.1).
- [Lógica duplicada con `PROC_LLENAR_SEMI_PAGOS_PAS_JK3`] Un cambio futuro en el universo o en la resolución
  de tercero del SP de pagos no se refleja acá → el encabezado del SP nuevo lo nombra como origen, y el
  criterio "corte = hoy coincide con pagos" sirve de prueba de regresión.
- [Movimientos con hora en Plenitud] Si `MOVIMIENTOS_FONDOS.FECHA` tuviera hora, con `FECHA_HASTA` cargada la
  consulta podría incluir altas del último día que el formulario de pagos (`BETWEEN` con `DATE`) excluye →
  verificar en Plenitud durante las pruebas del criterio 3. Si difieren, la diferencia viene del SP de pagos y
  se informa aparte.
- [Tercero sin documento] En el SP de pagos, `IF (:NRO_DOCUMENTO = COALESCE(:NRO_DOCUMENTO_IN, :NRO_DOCUMENTO))`
  da falso cuando el documento del tercero es nulo, así que esos pasivos nunca se listan, aunque no se filtre
  por documento. La consulta nueva filtra solo si `P_NRO_DOCUMENTO` viene cargado y los lista → en el
  criterio 3 puede haber pasivos de más en la consulta. Es un defecto del SP de pagos, fuera de alcance: se
  informa en la tarea si aparece.
- [Doble ejecución del privado] Con un rango muy amplio, la consulta tarda el doble → universo acotado;
  medir con el caso de Plenitud.
- [Caso de aceptación en Plenitud] Los datos del pagaré E-1023-00001613 existen solo en Plenitud, no en
  DESARROLLO → los escenarios con importes reales se validan en Plenitud después del pase. En DESARROLLO se
  prueba con datos propios (ver tasks).

## Migration Plan

1. Aplicar `01-prv-get-saldos-pasivos-corte.sql` y después `02-proc-list-saldos-pasivos-corte.sql` (el
   público depende del privado).
2. Crear el webservice, el formulario, los controles y los eventos; compilar.
3. Rollback: borrar el formulario y el webservice y correr los `DROP PROCEDURE` del encabezado de cada script
   en orden inverso (`PROC_LIST_SALDOS_PASIVOS_CORTE` primero). No hay datos que restaurar.

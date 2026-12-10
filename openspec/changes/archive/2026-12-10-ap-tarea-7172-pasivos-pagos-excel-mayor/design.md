## Context

Motivación en proposal.md. Estado actual (verificado en DESARROLLO el 2026-12-10):

- `PRV_GET_SALDOS_PASIVOS_CORTE` (versión de `aplicados/20261123-PRV_GET_SALDOS_PASIVOS_CORTE.sql`, con neteo de
  débitos vía `PRV_GET_NETEO_PASIVO_MOV`) devuelve una fila por renglón de pasivo con
  `MONTO_ORIGINAL = HABER − neteo`, `PAGADO_CORTE` y `SALDO_CORTE`, y solo emite las de `SALDO_CORTE > 0`.
  `PROC_LIST_SALDOS_PASIVOS_CORTE` valida filtros, calcula totales (doble lectura del privado, D2 del change
  `amo-saldos-pasivos-fecha-corte`) y reenvía las filas. Ninguno devuelve `COD_CUENTA` al formulario hoy (el
  privado sí lo tiene).
- `PAGOS_PASIVOS` vincula cada pago (`COD_MOVIMIENTO_FONDO_PAGO`, `MONTO_PAGADO`) con la línea del pasivo por
  `COD_MOVIMIENTO_FONDO, COD_CUENTA, ITEM, COD_USUARIO`. Un pago revertido borra sus filas.
- `PRV_GET_NETEO_PASIVO_MOV(mov, cuenta, item)` devuelve cuánto del HABER del renglón cancelan los DEBE del
  mismo movimiento, cuenta y tercero.
- `GRILLA_SALDOS` es SELGRID (20), `MULTISELECCION 0`, sin columna clave. Las filas de
  `FuncionesGrillas.llenarGrilla` conservan todos los campos del webservice aunque no sean columnas.
  Para SELGRID el único evento de selección del esquema es `SeleccionFila` (2010, parámetros `row`,
  `checked`); ejemplo real: `111161060-refinanciaciones`, `GRILLA_CTA_CTE_SELECCIONFILA.js`.
- `BTN_EXPORTAR` llama `WebapiJKMT.exportar("PROC_LIST_SALDOS_PASIVOS_CORTE", ultimosFiltros, ...)`: el
  servidor reejecuta el webservice y arma el Excel con su salida.

## Goals / Non-Goals

**Goals:**
- Una sola fuente para los pagos de un pasivo, usada por la grilla de pagos y por el Excel tipo mayor, para
  que los dos cuadren con Pagado al corte.
- Mantener toda la lógica en la base (BD-01); el JS solo arma parámetros y muestra resultados.

**Non-Goals:**
- Cambiar el cálculo del saldo, el universo de pasivos (salvo el check) o el orden de las filas.
- Corregir la limitación de pagos revertidos después del corte (aceptada en el spec vigente).
- Actualizar el requirement "Botones ocupados mientras procesan" del spec vigente (quedó desactualizado por
  la tarea #7158, que reemplazó `botonCargando` por el control `spinner`): fuera de este change.

## Decisions

### D1 — `P_INCLUIR_CANCELADOS SMALLINT DEFAULT 0` al final de la firma
En el privado y en el público. Con 0 el resultado es idéntico al actual; con 1 se emiten también las filas
con `SALDO_CORTE <= 0` (cancelados y sobrepagados, y renglones neteados por completo, con Monto original 0).
El `DEFAULT` deja válida cualquier llamada que no lo pase.
- *Alternativa:* listar solo `SALDO_CORTE = 0`. Descartada: un sobrepagado también está cancelado para el
  usuario, y ocultarlo descuadraría el Excel contra los pagos.

### D2 — Salida del público en el orden de la grilla, sin `EMPRESA`, con `COD_CUENTA`
`PROC_LIST_SALDOS_PASIVOS_CORTE` devuelve `RESULTADO, MENSAJE_ERROR, FECHA, NRO_DOCUMENTO, MONTO_ORIGINAL,
PAGADO_CORTE, SALDO_CORTE, NRO_COMPROBANTE, TERCERO, CUENTA_FONDO, CONCEPTO, LEYENDA`, luego las claves
(`COD_MOVIMIENTO_FONDO, COD_CUENTA, ITEM`) y los totales. Así el Excel de `BTN_EXPORTAR` sigue el orden de la
grilla. `COD_CUENTA` hace falta para identificar la línea del pasivo al pedir sus pagos. Único consumidor:
este formulario (`JKMT_DONDE_SE_USA`).
- *Alternativa:* dejar la salida como está y reordenar solo las columnas. Descartada: el Excel de la grilla
  seguiría mostrando Empresa y el orden viejo.

### D3 — Privado `PRV_GET_PAGOS_PASIVO_CORTE(P_COD_MOVIMIENTO_FONDO, P_COD_CUENTA, P_ITEM, P_FECHA_CORTE)`
Devuelve los pagos de la línea (join a `DET_MOVIMIENTOS_FONDOS` para tomar su `COD_USUARIO`) cuyo movimiento
de pago no está revertido y tiene fecha `< DATEADD(1 DAY TO P_FECHA_CORTE)` (día completo, como D3 del change
anterior), ordenados por fecha y movimiento: `FECHA`, `COD_MOVIMIENTO_FONDO_PAGO`, `NRO_COMPROBANTE`,
`TIPO_COMPROBANTE`, `CONCEPTO`, `MONTO_PAGADO`. Es el mismo filtro que el subselect de `PAGADO_CORTE` en
`PRV_GET_SALDOS_PASIVOS_CORTE`, por eso la suma coincide.
- *Alternativa:* que `PRV_GET_SALDOS_PASIVOS_CORTE` use este privado para calcular `PAGADO_CORTE`. Descartada
  en este change: tocaría el cálculo ya validado; se deja como posible refactor.

### D4 — Público `PROC_LIST_PAGOS_PASIVO_CORTE`
Valida que vengan las tres claves y la fecha de corte (`RESULTADO = 0` y `MENSAJE_ERROR` si falta alguna) y
reenvía las filas del privado con `RESULTADO = 1`. Sin pagos devuelve cero filas: el JS avisa que no hay
pagos al corte (caso válido, no error).

### D5 — Público `PROC_LIST_MAYOR_PASIVOS_CORTE` (mismos filtros que la consulta)
Repite las tres validaciones de `PROC_LIST_SALDOS_PASIVOS_CORTE` y recorre `PRV_GET_SALDOS_PASIVOS_CORTE` (con
el mismo `P_INCLUIR_CANCELADOS`, mismo orden). Por cada pasivo emite:
1. `TIPO_MOVIMIENTO = 'PASIVO'`: fecha y comprobante del alta, `HABER` = `MONTO_ORIGINAL + neteo` (es decir,
   `DET_MOVIMIENTOS_FONDOS.HABER` bruto; se recalcula con `PRV_GET_NETEO_PASIVO_MOV`), `DEBE` 0.
2. `TIPO_MOVIMIENTO = 'DEBITO NETEADO'`, solo si el neteo es > 0: misma fecha y comprobante, `DEBE` = neteo.
3. Un `'PAGO'` por fila de `PRV_GET_PAGOS_PASIVO_CORTE`: fecha, comprobante y concepto del pago, `DEBE` =
   `MONTO_PAGADO`.

Cada fila repite los datos del pasivo (`FECHA_PASIVO`, `NRO_DOCUMENTO`, `TERCERO`, `CUENTA_FONDO`,
`COMPROBANTE_PASIVO`) y lleva `SALDO` acumulado (Haber − Debe del pasivo hasta esa fila). La última fila de
cada pasivo cierra en su `SALDO_CORTE`. Los textos van sin acentos (base `ISO8859_1`, igual que los mensajes
de los SPs existentes).
- *Alternativa:* `UNION ALL` de altas, neteos y pagos con un `ORDER BY`. Descartada: el orden por pasivo y el
  saldo acumulado salen directos recorriendo el privado.
- *Alternativa:* armar el mayor en JS desde la grilla y una llamada por pasivo. Descartada: prohibido llamar
  un webservice en loop y la lógica va en la base.

### D6 — Selección en `GRILLA_SALDOS` con `SeleccionFila`
Evento `SeleccionFila` (2010) en `GRILLA_SALDOS`: con `checked`, toma la fila con
`FuncionesGrillas.fila("GRILLA_SALDOS", row)` y llama `PROC_LIST_PAGOS_PASIVO_CORTE` con sus claves y la
`P_FECHA_CORTE` de `ultimosFiltros` (la de la búsqueda, no la del control, que pudo cambiar); sin `checked`,
vacía `GRILLA_PAGOS`. Las funciones van en `FORM_SCRIPTS`; el evento solo las llama.

### D7 — `GRILLA_PAGOS` SELGRID de solo lectura y `BTN_EXPORTAR_MAYOR`
`GRILLA_PAGOS` (SELGRID, debajo de `GRILLA_SALDOS`, `col-md-12`) con columnas Fecha, Comprobante, Tipo de
comprobante, Concepto e Importe pagado (`jk_Numero`, GRID-02). `BTN_EXPORTAR_MAYOR` ("Excel detallado") junto
a `BTN_EXPORTAR`, con el mismo patrón que `exportarExcel()`: `WebapiJKMT.exportar` sobre
`PROC_LIST_MAYOR_PASIVOS_CORTE` con `ultimosFiltros`, `spinner` y `BSAlert` ante error. Nombre del archivo:
`Mayor pasivos al <fecha de corte>`. `CHK_INCLUIR_CANCELADOS` (INPUT CHECK, 2) en `DIV_FILTROS`; se envía
siempre como `P_INCLUIR_CANCELADOS` 1/0 y queda en `ultimosFiltros`.

## Risks / Trade-offs

- [`SeleccionFila` podría no dispararse con `MULTISELECCION 0`] → la task de la grilla lo verifica primero en
  la vista previa; si no se dispara, se activa la selección de la grilla (`MULTISELECCION`) y el evento
  deselecciona las demás filas para dejar una sola. Se resuelve en la implementación sin cambiar el spec.
- [Cambiar la firma de `PRV_GET_SALDOS_PASIVOS_CORTE` con `PROC_LIST_SALDOS_PASIVOS_CORTE` dependiendo de él]
  → solo se agrega un parámetro de entrada al final con `DEFAULT`, la salida no cambia; se aplica antes que el
  público. Si Firebird lo rechaza por dependencias, se para (la ejecución se detiene en el primer error) y se
  revisa el orden.
- [Excel tipo mayor grande con "Incluir cancelados" sobre rangos amplios] → usa los mismos filtros obligatorios
  que la consulta (al menos un criterio). Se acepta.
- [El Excel de `BTN_EXPORTAR` toma columnas de la salida del webservice] → D2 la deja en el orden de la
  grilla; las columnas técnicas (claves, totales, `RESULTADO`) siguen saliendo como hoy.

## Migration Plan

1. Respaldos en `rollback/` y scripts de `pendientes/` en orden (privados, luego públicos), con la
   confirmación de `jkmate-apply`.
2. Webservices: `modificar_webservice` + `agregar_parametro_webservice` en `PROC_LIST_SALDOS_PASIVOS_CORTE`;
   `crear_webservice_desde_procedure` para los dos nuevos.
3. Controles, columnas y eventos; `compilar_y_previsualizar`.
4. Llevar a Plenitud por migraciones (ClienteFlutterMigraciones) al archivar.

Rollback: restaurar los dos SPs desde `rollback/` y devolver el `SSQL`/parámetros del webservice a su estado
previo; los objetos nuevos se pueden dejar (no los usa nadie más) o borrar con los `DROP` de sus encabezados.

# Design

## Context

Ver proposal.md (Why). Estado relevado en tepic-prod el 2026-11-21 (CLIENTES CONTADO) y el 2026-11-25
(IVA TRASLADADO):

- `CUENTAS_FONDOS` 13650 "CLIENTES CONTADO" tiene `COD_CUENTA_CONTABLE = 4104` (`CUENTAS.CODIGO` 151).
- El mayor de la 4104 tiene dos orígenes. Los asientos de movimientos de fondos se vinculan por
  `MOVIMIENTOS_FONDOS.COD_ASIENTO_CONTABLE` (septiembre: haber 11.799.841,02 y debe 105.574,18). Los de
  `MOD_VENTAS` (facturas, ND, NC, notas de cancelación) no son cobros y quedan fuera del cruce de esa
  cuenta.
- "IVA TRASLADADO" es `CUENTAS.COD_CUENTA` 4003 (`CODIGO` 50). Hay otra cuenta con el mismo nombre
  (4002, código 49) sin movimientos en septiembre. La 4003 no es cuenta contable de ninguna
  `CUENTAS_FONDOS`. En septiembre de 2026, todos sus renglones son `TIPO_ASIENTO` 'Diario':
  - FAC VENTAS: 988 asientos, haber 663.301,59.
  - FAC COMPLEMENTARIAS (facturas hijas): 6.519 asientos, haber 432.248,80.
  - N/CTO VENTAS BONIFICACION / DEV X CANCEL: 8 asientos, debe 1.832,91.
  - "PROVISION IVA POR PAGAR SEP": 1 asiento vinculado a un movimiento de fondos, debe 1.093.717,48 (el
    neto del mes). No es cobro y no está en `ASIENTOS_MODULOS`.
- Los asientos de facturas se vinculan al comprobante por `ASIENTOS_MODULOS` (`COD_ASIENTO_CONTABLE` →
  `COD_TALONARIO` + `NRO_COMPROBANTE`, `MODULO = 'MOD_VENTAS'`, `COMPROBANTE_ANULADO`). En septiembre,
  cada asiento con renglón en la 4003 tiene una sola fila en `ASIENTOS_MODULOS`. `NRO_COMPROBANTE` es
  `CHAR` con relleno de espacios.
- `PROC_LIST_RECUPERO_IVA` devuelve `COD_MOVIMIENTO_FONDO` (el de la cuota) y, para traslados,
  `COD_TALONARIO_TRASLADO` + `NRO_COMPROBANTE_TRASLADO`, pero no el código del movimiento de traslado.
  Para un anticipo trasladado, el asiento a la 4104 está en el traslado: el anticipo va a ENGANCHES.
- El reporte también devuelve `IVA` y el comprobante facturado. CREDITOS y PUNITORIOS traen factura hija
  (`COD_TALONARIO_FACTURA_HIJA` + `NRO_COMPROBANTE_FACTURA_HIJA`, p. ej. H-0009-00075529).
  COMPROBANTES CONTADO y MANTENIMIENTO no la traen; su factura es el comprobante de origen
  (`COD_TALONARIO_ORIGEN` + `NRO_COMPROBANTE_ORIGEN`, p. ej. F-0000-00001881).
- Reversiones: el movimiento original guarda el código de su reversión en
  `MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO`. El reporte ya no trae el original, pero el mayor tiene
  ambos.
- Cruce manual del 18/09/2026 (CLIENTES CONTADO): todas las diferencias se explican por traslados,
  reversiones o un redondeo de 0,01.
- El exportador (`abm/exportador_excel`) lista los paneles de `PANELES`. Construye los parámetros desde
  `PARAMETROS_PANELES` (`TIPO_DATO` 'Fecha' → `YYYY-MM-DD`) y llama `WebapiJKMT.exportar` con el
  webservice de `PANELES.COD_METODO_WEBSERVICE` (`PROC_GET_WS_PANEL`). El panel 914 "Recupero de Iva"
  (webservice 170204) es el modelo.
- `jk3-TEPIC` apunta a `JARDINESTEPICDEV.FDB`, así que no sirve para dar de alta objetos en tepic-prod.

## Goals / Non-Goals

**Goals:**
- Listar en el exportador las diferencias entre el reporte y el mayor de CLIENTES CONTADO (por movimiento
  de fondos) y de IVA TRASLADADO (por comprobante), en una sola salida.
- Que una corrida mensual no dependa de un `JOIN` contra un SP seleccionable.

**Non-Goals:**
- Cambiar `PROC_LIST_RECUPERO_IVA` ni explicar o corregir las diferencias que el listado muestre: eso
  se analiza aparte con el resultado.
- Cruzar CLIENTES CONTADO contra la parte de `MOD_VENTAS` de su mayor.
- Cruzar IVA TRASLADADO contra asientos que no sean de `MOD_VENTAS` (la provisión mensual y otros
  asientos manuales).
- Otros períodos o cuentas distintos de los que se pasan por parámetro, la 13650 y la 4003.

## Decisions

**D1. Materializar en una GTT en lugar de un `JOIN`.** `TMP_CRUCES_RECUPERO_IVA (CUENTA CHAR(1),
COD_MOVIMIENTO_FONDO INTEGER, COD_TALONARIO INTEGER, NRO_COMPROBANTE VARCHAR(60), ORIGEN CHAR(1),
IMPORTE DECIMAL(18,3))`, `ON COMMIT DELETE ROWS`, con un índice por `COD_MOVIMIENTO_FONDO` y otro por
`COD_TALONARIO, NRO_COMPROBANTE`. `CUENTA` vale 'C' (CLIENTES CONTADO, clave `COD_MOVIMIENTO_FONDO`) o 'I'
(IVA TRASLADADO, clave `COD_TALONARIO` + `NRO_COMPROBANTE`, guardado con `TRIM`).

El SP vacía la GTT al empezar (`DELETE`). Recorre el reporte una sola vez e inserta dos filas por renglón,
'C' con `TOTAL` e 'I' con `IVA`, ambas con ORIGEN 'R'. Después inserta los renglones de ambos mayores
(ORIGEN 'M') y agrupa con `GROUP BY CUENTA, COD_MOVIMIENTO_FONDO, COD_TALONARIO, NRO_COMPROBANTE`.

Alternativas descartadas:
- `FULL JOIN` de derived tables: con el mes completo no respondió en 30 minutos, porque el optimizador
  vuelve a ejecutar el SP seleccionable.
- Una tabla real con `FILTRO` (patrón `SEMI_`): no hay un lote que se arme en varios pasos, y la GTT aísla
  por transacción y se limpia sola.

**D2. Clave del traslado (CLIENTES CONTADO).** Para cada fila del reporte con `NRO_COMPROBANTE_TRASLADO`,
el SP busca el movimiento en `MOVIMIENTOS_FONDOS` por `COD_TALONARIO` + `COALESCE(NRO_COMPROBANTE,
NRO_COMPROBANTE_FONDO)`, la misma expresión con la que el reporte arma el número. Si no se encuentra, usa
`COD_MOVIMIENTO_FONDO` y la diferencia queda visible.

Alternativa descartada: agregar `COD_MOVIMIENTO_TRAS_ANT` como salida de `PROC_LIST_RECUPERO_IVA`.
Cambiaría la firma de un SP usado por el panel 914 y por otros consumidores.

**D3a. Lado del mayor de CLIENTES CONTADO.** Asientos con `ASIENTOS.FECHA` en el período y renglón en la
cuenta contable de `CUENTAS_FONDOS` 13650 (se lee del registro, no se fija 4104 en el código), unidos a
`MOVIMIENTOS_FONDOS` por `COD_ASIENTO_CONTABLE`. Se excluyen dos casos con `NOT EXISTS`:
- el movimiento tiene `COD_MOVIMIENTO_REVERTIDO` no nulo (fue revertido);
- otro movimiento lo referencia en `COD_MOVIMIENTO_REVERTIDO` (es una reversión).

Con ambos `NOT EXISTS` se resuelven también los casos en que el original y la reversión caen en meses
distintos.

**D3b. Lado del mayor de IVA TRASLADADO.** Asientos con `ASIENTOS.FECHA` en el período y renglón en la
cuenta 4003, unidos a `ASIENTOS_MODULOS` por `COD_ASIENTO_CONTABLE`, con `MODULO = 'MOD_VENTAS'` y
`COALESCE(COMPROBANTE_ANULADO, 0) = 0`. La clave es `COD_TALONARIO` + `TRIM(NRO_COMPROBANTE)` y el neto,
`HABER - DEBE`. La provisión mensual y los asientos manuales quedan fuera porque no tienen fila en
`ASIENTOS_MODULOS`.

La cuenta 4003 va fija en una variable del SP: no hay un registro de configuración que la apunte, y por
nombre hay dos cuentas "IVA TRASLADADO". El SP valida que exista en `CUENTAS` y, si no, devuelve
`RESULTADO = 0`.

**D4. Clasificación.** Para cada cuenta y clave: `SOLO_REPORTE` si no hay filas 'M', `SOLO_MAYOR` si no
hay filas 'R', `REDONDEO` si ambos existen y `ABS(DIFERENCIA) <= 0.05`, y en el resto de los casos
`IMPORTE_DISTINTO`. Solo se devuelven filas con `DIFERENCIA <> 0`. Orden: `CUENTA` (primero CLIENTES
CONTADO) y después `ABS(DIFERENCIA)` descendente.

**D5. Contrato y nombres.** Prefijo `PROC_LIST_` (listado). Parámetros con `P_` y contrato
`RESULTADO`/`MENSAJE_ERROR`: el webservice lo invoca directamente. Se validan nulos y el rango invertido
con `IF`, sin `WHEN ... DO`. Montos `DECIMAL(18,3)`. El webservice lleva el mismo nombre que el SP. Como en
las validaciones de negocio el exportador vuelca la fila tal cual, el `MENSAJE_ERROR` queda visible en el
Excel.

La salida agrega `CUENTA` ('CLIENTES CONTADO' / 'IVA TRASLADADO') como primera columna. En las filas de
IVA, `TOTAL_REPORTE` es la suma de `IVA` del reporte y `COD_MOVIMIENTO_FONDO` va nulo. Fecha, tipo, número
y cliente salen de `COMPROBANTES` por `COD_TALONARIO` + `NRO_COMPROBANTE`.

**D6. Alta del webservice por script.** `crear_webservice_desde_procedure` es el camino oficial, pero
`jk3-TEPIC` apunta a desarrollo. En tepic-prod se usa `PROC_INS_METODOS_WEBSERVICES` +
`PROC_INS_PARAMS_METODOS_WEBSERV` dentro de un `EXECUTE BLOCK`, con usuario 1522 (`USUARIOPRO`, único
usuario desarrollador de la base: da el prefijo `SECUENCIAL_JKMT3` 17020). Parámetros `P_FECHA_DESDE` y
`P_FECHA_HASTA` con `TIPO 'Date'`, igual que el webservice 170204.

Un segundo `EXECUTE BLOCK` da de alta el panel "Control Recupero de IVA vs Mayor" con `GEN_PANELES` y sus
dos `PARAMETROS_PANELES` (`TIPO_DATO 'Fecha'`), y toma el código del webservice por nombre. Ambos bloques
son idempotentes: no insertan si el nombre ya existe.

**D7. Clave del IVA en el reporte.** Para cada fila del reporte, la clave de IVA es la factura hija
(`COD_TALONARIO_FACTURA_HIJA` + `NRO_COMPROBANTE_FACTURA_HIJA`) si la tiene. Si no, es el comprobante de
origen (`COD_TALONARIO_ORIGEN` + `NRO_COMPROBANTE_ORIGEN`): CONTADO y MANTENIMIENTO facturan en el
comprobante de origen.

Las notas de crédito que debitan la 4003 no están en el reporte: aparecen como `SOLO_MAYOR`, que es lo que
la contadora necesita ver. Una fila sin ninguno de los dos comprobantes queda con clave nula y su IVA
aparece como `SOLO_REPORTE`.

## Risks / Trade-offs

- [Rendimiento del mes completo] El reporte de septiembre tarda unos segundos solo. El cruce agrega dos
  `INSERT` por fila del reporte (unas 21.000 en total) y dos recorridos de mayor (unos 7.000 renglones de
  la 4104 y 7.500 de la 4003).
  → Verificación con un día primero y luego con el mes. Si se excede, se reevalúa antes de publicar el
  panel.
- [Asientos fuera de fecha] Un movimiento puede rendirse un día y asentarse otro, la cuota puede tener
  `FECHA_RENDICION` distinta de `ASIENTOS.FECHA`, y una factura hija puede emitirse en una fecha distinta
  de la del cobro.
  → Aparecen como `SOLO_REPORTE`/`SOLO_MAYOR`, que es justamente lo que el listado debe mostrar.
- [Traslado no resuelto por número] Si dos movimientos comparten talonario y número, `FIRST 1` elige uno.
  → Queda como diferencia visible. No se observó en el relevamiento.
- [Cuenta 4003 fija] Si contabilidad cambia la cuenta del IVA trasladado en los modelos de asiento, el
  listado sigue cruzando contra la 4003.
  → Queda documentado en el SP. Cambiarla es un `CREATE OR ALTER` de una línea.
- [Alta manual del webservice] Puede diferir de lo que haría la tool oficial (p. ej. no linkea a un
  formulario).
  → El exportador no requiere linkeo: invoca por nombre.
- [Divergencia tepic-prod ↔ DESARROLLO]
  → Esperable durante la excepción. El desarrollador sube el SP, la GTT, el webservice y el panel al
  repositorio de migraciones al terminar.

## Migration Plan

1. Aplicar en tepic-prod, en orden: GTT, SP, alta del webservice y alta del panel (con el ok del
   desarrollador sobre el grupo).
2. Verificar con el 18/09/2026 (solo diferencias esperadas en CLIENTES CONTADO) y con septiembre completo.
   La suma de diferencias de CLIENTES CONTADO debe ser 636,12. La de IVA TRASLADADO debe ser igual a
   `SUM(IVA)` del reporte menos el neto de la 4003 en asientos `MOD_VENTAS` sin anulados.
3. Rollback: borrar el panel (`PARAMETROS_PANELES` cae por `ON DELETE CASCADE`), el webservice y sus
   parámetros, `DROP PROCEDURE PROC_LIST_CRUCE_RECUPERO_IVA`, los dos índices y
   `DROP TABLE TMP_CRUCES_RECUPERO_IVA`. Cada script lleva su inverso en el encabezado.

## Open Questions

- Si la contadora quiere además un renglón de resumen con totales por cuenta (reporte / mayor /
  diferencia), se puede sumar sin cambiar el cruce.

# Design

## Context

Ver proposal.md (Why). Estado relevado en tepic-prod el 2026-11-21:

- `CUENTAS_FONDOS` 13650 "CLIENTES CONTADO" tiene `COD_CUENTA_CONTABLE = 4104` (`CUENTAS.CODIGO` 151).
- El mayor de la 4104 tiene dos orígenes. Los asientos de movimientos de fondos se vinculan por
  `MOVIMIENTOS_FONDOS.COD_ASIENTO_CONTABLE` (septiembre: haber 11.799.841,02 y debe 105.574,18). Los de
  `MOD_VENTAS` (facturas, ND, NC, notas de cancelación) no son cobros y quedan fuera del cruce.
- `PROC_LIST_RECUPERO_IVA` devuelve `COD_MOVIMIENTO_FONDO` (el de la cuota) y, para traslados,
  `COD_TALONARIO_TRASLADO` + `NRO_COMPROBANTE_TRASLADO`, pero no el código del movimiento de traslado.
  Para un anticipo trasladado, el asiento a la 4104 está en el traslado: el anticipo va a ENGANCHES.
- Reversiones: el movimiento original guarda el código de su reversión en
  `MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO`. El reporte ya no trae el original, pero el mayor tiene
  ambos.
- Cruce manual del 18/09/2026: todas las diferencias se explican por traslados, reversiones o un
  redondeo de 0,01.
- El exportador (`abm/exportador_excel`) lista los paneles de `PANELES`. Construye los parámetros desde
  `PARAMETROS_PANELES` (`TIPO_DATO` 'Fecha' → `YYYY-MM-DD`) y llama `WebapiJKMT.exportar` con el
  webservice de `PANELES.COD_METODO_WEBSERVICE` (`PROC_GET_WS_PANEL`). El panel 914 "Recupero de Iva"
  (webservice 170204) es el modelo.
- `jk3-TEPIC` apunta a `JARDINESTEPICDEV.FDB`, así que no sirve para dar de alta objetos en tepic-prod.

## Goals / Non-Goals

**Goals:**
- Listar en el exportador las diferencias por movimiento entre el reporte y el mayor de CLIENTES CONTADO.
- Que una corrida mensual no dependa de un `JOIN` contra un SP seleccionable.

**Non-Goals:**
- Cambiar `PROC_LIST_RECUPERO_IVA` ni explicar o corregir las diferencias que el listado muestre: eso
  se analiza aparte con el resultado.
- Cruzar contra la parte de `MOD_VENTAS` del mayor.
- Otros períodos o cuentas distintos de los que se pasan por parámetro y la 13650.

## Decisions

**D1. Materializar en una GTT en lugar de un `JOIN`.** `TMP_CRUCES_RECUPERO_IVA (COD_MOVIMIENTO_FONDO
INTEGER, ORIGEN CHAR(1), IMPORTE DECIMAL(18,3))`, `ON COMMIT DELETE ROWS`, con un índice por
`COD_MOVIMIENTO_FONDO`. El SP vacía la GTT al empezar (`DELETE`), inserta una fila por cada fila del
reporte (ORIGEN 'R') y una por renglón del mayor (ORIGEN 'M'), y después agrupa con `GROUP BY` sobre la
GTT. Alternativa descartada: `FULL JOIN` de derived tables. Con el mes completo no respondió en 30
minutos: el optimizador vuelve a ejecutar el SP seleccionable. Alternativa descartada: una tabla real
con `FILTRO` (patrón `SEMI_`). No hay un lote que se arme en varios pasos; la GTT aísla por
transacción y se limpia sola.

**D2. Clave del traslado.** Para cada fila del reporte con `NRO_COMPROBANTE_TRASLADO`, el SP busca el
movimiento en `MOVIMIENTOS_FONDOS` por `COD_TALONARIO` + `COALESCE(NRO_COMPROBANTE, NRO_COMPROBANTE_FONDO)`,
la misma expresión con la que el reporte arma el número. Si no se encuentra, usa `COD_MOVIMIENTO_FONDO`
y la diferencia queda visible. Alternativa descartada: agregar `COD_MOVIMIENTO_TRAS_ANT` como salida de
`PROC_LIST_RECUPERO_IVA`. Cambiaría la firma de un SP usado por el panel 914 y por otros consumidores.

**D3. Lado del mayor.** Asientos con `ASIENTOS.FECHA` en el período y renglón en la cuenta contable de
`CUENTAS_FONDOS` 13650 (se lee del registro, no se fija 4104 en el código), unidos a `MOVIMIENTOS_FONDOS`
por `COD_ASIENTO_CONTABLE`. Se excluyen dos casos con `NOT EXISTS`:
- el movimiento tiene `COD_MOVIMIENTO_REVERTIDO` no nulo (fue revertido);
- otro movimiento lo referencia en `COD_MOVIMIENTO_REVERTIDO` (es una reversión).

Con ambos `NOT EXISTS` se resuelven también los casos en que el original y la reversión caen en meses
distintos.

**D4. Clasificación.** `SOLO_REPORTE` si no hay filas 'M', `SOLO_MAYOR` si no hay filas 'R', `REDONDEO`
si ambos existen y `ABS(DIFERENCIA) <= 0.05`, y en el resto de los casos `IMPORTE_DISTINTO`. Solo se
devuelven filas con `DIFERENCIA <> 0`. Orden: `ABS(DIFERENCIA)` descendente.

**D5. Contrato y nombres.** Prefijo `PROC_LIST_` (listado). Parámetros con `P_` y contrato
`RESULTADO`/`MENSAJE_ERROR`: el webservice lo invoca directamente. Se validan nulos y el rango
invertido con `IF`, sin `WHEN ... DO`. Montos `DECIMAL(18,3)`. El webservice lleva el mismo nombre que el
SP. Como en las validaciones de negocio el exportador vuelca la fila tal cual, el `MENSAJE_ERROR` queda
visible en el Excel.

**D6. Alta del webservice por script.** `crear_webservice_desde_procedure` es el camino oficial, pero
`jk3-TEPIC` apunta a desarrollo. En tepic-prod se usa `PROC_INS_METODOS_WEBSERVICES` +
`PROC_INS_PARAMS_METODOS_WEBSERV` dentro de un `EXECUTE BLOCK`, con usuario 1522 (`USUARIOPRO`, único
usuario desarrollador de la base: da el prefijo `SECUENCIAL_JKMT3` 17020). Parámetros `P_FECHA_DESDE` y
`P_FECHA_HASTA` con `TIPO 'Date'`, igual que el webservice 170204. Un segundo `EXECUTE BLOCK` da de alta
el panel con `GEN_PANELES` y sus dos `PARAMETROS_PANELES` (`TIPO_DATO 'Fecha'`), y toma el código del
webservice por nombre. Ambos bloques son idempotentes: no insertan si el nombre ya existe.

## Risks / Trade-offs

- [Rendimiento del mes completo] El reporte de septiembre tarda unos segundos solo. El cruce agrega un
  `INSERT` por fila (unas 10.500) y un recorrido del mayor de la 4104 del período (unos 7.000 renglones).
  → Verificación con un día primero y luego con el mes. Si se excede, se reevalúa antes de publicar el
  panel.
- [Asientos fuera de fecha] Un movimiento puede rendirse un día y asentarse otro, o la cuota puede tener
  `FECHA_RENDICION` distinta de `ASIENTOS.FECHA`. → Aparece como `SOLO_REPORTE`/`SOLO_MAYOR`, que es
  justamente lo que el listado debe mostrar.
- [Traslado no resuelto por número] Si dos movimientos comparten talonario y número, `FIRST 1` elige
  uno. → Queda como diferencia visible. No se observó en el relevamiento.
- [Alta manual del webservice] Puede diferir de lo que haría la tool oficial (p. ej. no linkea a un
  formulario). → El exportador no requiere linkeo: invoca por nombre.
- [Divergencia tepic-prod ↔ DESARROLLO] → Esperable durante la excepción; el desarrollador sube el SP,
  la GTT, el webservice y el panel al repositorio de migraciones al terminar.

## Migration Plan

1. Aplicar en tepic-prod, en orden: GTT, SP, alta del webservice y alta del panel (con el ok del
   desarrollador sobre el grupo).
2. Verificar con el 18/09/2026 (solo diferencias esperadas) y con septiembre completo (suma de
   diferencias = 636,12).
3. Rollback: borrar el panel (`PARAMETROS_PANELES` cae por `ON DELETE CASCADE`), el webservice y sus
   parámetros, `DROP PROCEDURE PROC_LIST_CRUCE_RECUPERO_IVA` y `DROP TABLE TMP_CRUCES_RECUPERO_IVA`. Cada
   script lleva su inverso en el encabezado.

## Open Questions

- Si la contadora quiere además un renglón de resumen con totales (reporte / mayor / diferencia), se
  puede sumar sin cambiar el cruce.

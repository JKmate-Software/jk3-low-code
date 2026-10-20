## 1. Preparar el script de base de datos

- [x] 1.1 Escribir el script en
  `db-scripts/cobranza_mantenimiento/pendientes/rg-cobranza-mantenimiento-sucursal-cobro.sql` con el
  nuevo cuerpo de `PROC_LIST_COBROS_MANTENIMIENTO` (`CREATE OR ALTER PROCEDURE`, misma firma de
  parámetros y `RETURNS` que
  `db-scripts/cobranza_mantenimiento/aplicados/20260916-rg-cobranza-mantenimiento-cobrador-real.sql`),
  implementando: (a) join `M.COD_TIPO_COMPROBANTE` → `TIPOS_COMPROBANTES` y filtro
  `(:FILTRO_SUCURSAL IS NULL OR TC.COD_SUCURSAL = :FILTRO_SUCURSAL)` en la totalización y en el
  listado, eliminando todo uso de `C.COD_SUCURSAL` como filtro; (b) reemplazo del `FOR` anidado
  (contratos → comprobantes) por un único `FOR SELECT` guiado por `MOVIMIENTOS_FONDOS` del período,
  agrupado por `C.COD_CONFIGURACION, M.NRO_COMPROBANTE, M.FECHA` y ordenado por
  `C.COD_CONFIGURACION, M.FECHA` (design.md, Decisión 2); (c) sin cambios en: resolución del
  Cobrador por asignación de folios, "Caja y otros" por defecto, encabezados
  PERIODO/SUCURSAL/COBRADOR, formato de importes, `MEDIO_COBRO`/`ZONA_COBRANZA` y
  `GESTION_COBRADOR`. Verificar completitud comparando campo por campo de `RETURNS` contra la
  versión aplicada, y dejar como comentario en el script los resultados esperados de las tareas
  3.1-3.4.

## 2. Aplicar el script (requiere confirmación del desarrollador)

- [x] 2.1 Pedir confirmación explícita al desarrollador antes de aplicar el script contra Tepic. Una
  vez confirmado y aplicado, mover el archivo a
  `db-scripts/cobranza_mantenimiento/aplicados/AAAAMMDD-rg-cobranza-mantenimiento-sucursal-cobro.sql`
  y verificar que ya no queda en `pendientes/`.

## 3. Verificación funcional (SQL contra Tepic + reporte)

- [x] 3.1 Período 17/09/2026-17/09/2026, sin Cobrador: con Sucursal = CENTRO (2010) no aparecen
  `R-0002-00007182` ni `R-0002-00007204` y sí aparece `R-0001-00014618`; con Sucursal = FRESNOS
  (2009) aparecen `R-0002-00007182` y `R-0002-00007204`. Confirmar con el desarrollador (captura del
  reporte o resultado del SQL).
- [x] 3.2 Período 01/09/2026-30/09/2026: para "sin Cobrador" y para Cobrador = José Juan Villa Arias
  (300172), la suma de filas e importe de PARQUE (1) + CANTERA (108) + FRESNOS (2009) + CENTRO
  (2010) + VALLARTA (2011) coincide con el resultado sin Sucursal, y la totalización de cada
  sucursal coincide con la suma de sus filas. Confirmar con el desarrollador el resultado.
- [x] 3.3 Regresión del change anterior: `R-0001-00014232` sigue en una sola fila de $5000;
  `A-O002-00049865`/`A-O002-00049912` siguen saliendo bajo José Juan Villa Arias; el total sin
  Sucursal para septiembre 2026 sin Cobrador sigue siendo $865,555.26 (250 comprobantes) y con
  José Juan Villa Arias $215,001.00 (134 comprobantes), salvo cobros nuevos registrados desde el
  16/09/2026. Confirmar con el desarrollador.
  - `R-0001-00014232` = 1 fila de $5,000.00 y `A-O002-00049865`/`A-O002-00049912` bajo JOSE JUAN
    VILLA ARIAS: OK (SQL contra Tepic, 23/09/2026).
  - **Conciliación al mismo corte (01/09-16/09/2026)** contra los números del 16/09:

    | Caso | 16/09 | 23/09 | Diferencia | Cargados desde 16/09 (`FECHA_HORA_CARGA`) | Comprobantes con 2 contratos (fila extra, $0 extra) | Sin explicar |
    |---|---|---|---|---|---|---|
    | Sin Cobrador | 250 / $865,555.26 | 259 / $884,135.26 | +9 / +$18,580 | 4 / $18,080 | 4 (`R-0002-00006957`, `R-0001-00014241`, `R-0001-00014419`, `R-0001-00014537`) | 1 fila / $500 |
    | Cobrador 300172 | 134 / $215,001.00 | 145 / $222,501.00 | +11 / +$7,500 | 9 / $7,500 | 2 | 0 |

    Los números del 16/09 contaban comprobantes; hoy se cuentan filas (una por contrato dentro de
    cada comprobante), de ahí las filas extra sin importe. La 3.2 descarta duplicación (totalizado =
    suma de filas en todas las sucursales). La diferencia residual de $500 (0.06%, sin Cobrador) no
    se atribuye a la reestructuración: sin filtro de Sucursal el procedure nuevo usa los mismos joins
    y filtros que el anterior, y el único join nuevo (`TIPOS_COMPROBANTES`, FK obligatoria 1 a 1) no
    puede agregar ni quitar filas; se asume un cambio de datos posterior al 16/09 sin cambio de
    `FECHA_HORA_CARGA` (cuota imputada después a un recibo existente o anulación revertida).
    Candidato a revisar si hiciera falta: `R-0002-00007087` (14/09/2026, $500.00, FRESNOS).
    Aceptado por el desarrollador el 23/09/2026.
- [x] 3.4 Verificación manual: el encabezado del reporte sigue mostrando el nombre de la Sucursal
  filtrada ("Todas" si no se filtró) y el orden de filas no cambia respecto a la versión actual.
  Requiere confirmación del desarrollador con captura.
  - Capturas del desarrollador (`workspace/Cobranza de Mantenimiento/Observaciones/Captura 01.png` y
    `Captura 02.png`, período 01/09-30/09/2026, sin Cobrador): con FRESNOS el encabezado muestra
    "SUCURSAL: FRESNOS" y todas las filas son serie `R-0002` (Recibo FR CAJA); sin Sucursal muestra
    "SUCURSAL: Todas" y mezcla series `R-0000`/`R-0001`/`R-0002`. Orden por contrato/propuesta y,
    dentro de cada uno, por fecha (ej. propuesta 842: 04, 08, 11 y 11/09), igual que la versión
    anterior (captura original `imagen.png`).

## 4. Verificación manual del filtro por Sucursal (en reemplazo de Playwright)

- [x] 4.1 A pedido del desarrollador, la ejecución de Playwright se reemplaza por una verificación
  manual en Tepic desde `abm/cobranza_mantenimiento` (período 01/09-30/09/2026). En cada caso se
  revisa: encabezado con la sucursal/cobrador elegidos, todas las filas de series de esa sucursal,
  SUMAS igual a la totalización de la 3.2, y ninguna fila repetida por comprobante + propuesta
  (SQL `GROUP BY NRO_COMPROBANTE, PROPUESTA HAVING COUNT(*) > 1` sobre
  `PROC_LIST_COBROS_MANTENIMIENTO`). El caso agregado en
  `playwright/specs/cobranza_mantenimiento.spec.js` (Sucursal: sin duplicados por comprobante +
  propuesta y suma de filas = totalización) queda escrito pero sin ejecutar.
  - Resultado 2 (`workspace/Cobranza de Mantenimiento/Resultados Manual/Resultado 2.pdf`), PARQUE, sin
    Cobrador: encabezado "PARQUE"; series `R-0000` (Recibo MT CAJA), `A-F000` y `E-N000`; SUMAS
    $276,068.90 = 3.2. OK.
  - Resultado 3 (`Resultado 3.pdf`), FRESNOS + JOSE JUAN VILLA ARIAS: encabezado correcto; todas las
    filas serie `A-O002`; SUMAS $259,633.00 = 3.2. OK.
  - Resultado 1 (`Resultado 1.pdf`), CENTRO, sin Cobrador: encabezado "CENTRO"; series `R-0001` y
    `A-H001` (Recibo CT CAJA AH), sin `R-0002`. El PDF tiene solo 2 páginas (~50 de ~247 filas) y no
    incluye el pie SUMAS; se completa por SQL contra Tepic (24/09/2026): encabezado "CENTRO" /
    "Caja y otros", totalizado $995,824.38 = suma de filas $995,824.38 (256 filas), 0 filas de tipos
    de comprobante de otra sucursal, series `R-0001` (242), `A-H001` (13) y `A-P000` (1, "Recibo MT
    CAJA AP", configurado en CENTRO; ver Riesgos en design.md). OK.
    La diferencia contra el valor de la 3.2 ($947,519.38, 23/09) es +9 filas / +$48,305.00 y se
    explica por cobros cargados el 23/09 después de esa medición: `FECHA_HORA_CARGA` >= 23/09 suma
    11 comprobantes / $61,107.00, todos del 23/09 (ninguno del 24/09); 2 comprobantes / $12,802.00
    ya estaban incluidos en la medición de la 3.2.
  - SQL de repetidos: 0 filas en las tres combinaciones (confirmado por el desarrollador).

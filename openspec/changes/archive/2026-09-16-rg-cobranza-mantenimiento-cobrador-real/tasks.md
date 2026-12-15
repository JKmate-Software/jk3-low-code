## 1. Preparar el script de base de datos

- [x] 1.1 Escribir el nuevo cuerpo de `PROC_LIST_COBROS_MANTENIMIENTO` (`CREATE OR ALTER PROCEDURE`,
  misma firma de parámetros y `RETURNS` que la versión actual) en
  `db-scripts/cobranza_mantenimiento/pendientes/rg-cobranza-mantenimiento-cobrador-real.sql`,
  implementando: (a) agrupación por `NRO_COMPROBANTE` con `SUM` de `MONTO`/`DESCUENTO` dentro de
  cada `COD_CONFIGURACION`; (b) resolución del Cobrador (columna `COBRADOR` y filtro
  `FILTRO_COBRADOR`) vía `MOVIMIENTOS_FONDOS` → `ASIGNACIONES_COMP_NO_EMITIDOS` (`RE_ASIGNADO = 0`)
  → `RECEPTORES` → `COBRADORES`; (c) cuando `FILTRO_COBRADOR` es NULL, incluir solo filas cuyo
  Cobrador resuelto es NULL (Caja/Otros); cuando tiene valor, filtrar por ese Cobrador resuelto; (d)
  mantener sin cambios el cálculo de `MEDIO_COBRO`/`ZONA_COBRANZA` (siguen usando
  `MEDIOS_COBROS`/`ZONA_COBRANZA` como hoy) y del encabezado `COBRADOR` ("Caja y otros" cuando no se
  filtró, nombre real cuando sí). Verificar completitud comparando línea por línea contra el
  procedure actual (`webservices/PROC_LIST_COBROS_MANTENIMIENTO.md` del formulario) para no perder
  ningún campo de salida.
- [x] 1.2 Ejecutar mentalmente (o contra un entorno de pruebas si está disponible) el script contra
  los casos reales ya confirmados en la exploración, y dejar los resultados esperados anotados en el
  propio script como comentario de verificación:
  - Comprobante `R-0001-00014232` (cliente 22401, García Gutiérrez Pedro) → una sola fila con Total
    $5000 (hoy son 4 filas: 725+1125+1575+1575).
  - Comprobantes `A-O002-00049865` y `A-O002-00049912` (cliente 94462, Villanueva Meza Adela) →
    Cobrador resuelto = José Juan Villa Arias (`COD_COBRADOR` 300172), no Pablo.
  - Filtro sin Cobrador para septiembre 2026 → total de filas/importe coincide con el bucket
    "Caja/Otros" medido en la exploración (702 movimientos / $982,121.96).
  - Filtro con Cobrador = José Juan Villa Arias para septiembre 2026 → total coincide con el bucket
    "Cobrador" medido (221 movimientos / $205,388).

## 2. Aplicar el script (requiere confirmación del desarrollador)

- [x] 2.1 Pedir confirmación explícita al desarrollador antes de aplicar el script contra Tepic
  (regla de seguridad de datos del repo). Una vez confirmado y aplicado, mover el archivo de
  `db-scripts/cobranza_mantenimiento/pendientes/` a `db-scripts/cobranza_mantenimiento/aplicados/`
  con prefijo de fecha (`AAAAMMDD-rg-cobranza-mantenimiento-cobrador-real.sql`).
  - Confirmado y aplicado por el desarrollador. Archivo movido a
    `db-scripts/cobranza_mantenimiento/aplicados/20260916-rg-cobranza-mantenimiento-cobrador-real.sql`.

## 3. Verificación funcional del reporte

- [x] 3.1 Verificación manual: generar el reporte desde `abm/cobranza_mantenimiento` para el período
  01/09/2026-30/09/2026 sin filtro de Cobrador, y confirmar con el desarrollador (captura o
  confirmación explícita) que el total de filas/importe coincide con el bucket "Caja/Otros" medido
  en la exploración.
  - **Nota de reconciliación**: el número de referencia original ($982,121.96) quedó desactualizado —
    verificado por SQL directo contra Tepic (3 métodos cruzados: por bucket, universo completo y
    agrupado por comprobante, todos coincidentes entre sí), el total real correcto es **731 cuotas /
    250 comprobantes / $865,555.26**, que es exactamente lo que devuelve el reporte. Sin bugs de
    duplicación (se descartó fan-out de `ASIGNACIONES_COMP_NO_EMITIDOS` y cuotas huérfanas de
    `CONFIG_CUOTAS_PERIODICAS` para este período).
- [x] 3.2 Verificación manual: generar el mismo reporte filtrando Cobrador = José Juan Villa Arias, y
  confirmar con el desarrollador que el total coincide con el bucket "Cobrador" medido y que incluye
  los comprobantes `A-O002-00049865`/`A-O002-00049912`.
  - **Nota de reconciliación**: mismo caso que 3.1 — el número de referencia original ($205,388)
    estaba desactualizado; el total real correcto y verificado es **262 cuotas / 134 comprobantes /
    $215,001.00**. Los comprobantes `A-O002-00049865` y `A-O002-00049912` (cliente 94462, Villanueva
    Meza Adela) están incluidos, confirmado visualmente en el PDF generado.
- [x] 3.3 Verificación manual: confirmar que el comprobante `R-0001-00014232` aparece como una sola
  fila con Total $5000, no desglosado en 4 filas.
- [x] 3.4 Verificación manual: confirmar que el encabezado del reporte muestra "Caja y otros" cuando
  no se filtra Cobrador, y el nombre real del cobrador cuando sí se filtra.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Crear/actualizar `playwright/specs/cobranza_mantenimiento.spec.js`: loguear, ir a
  `abm/cobranza_mantenimiento`, interceptar la respuesta del webservice
  `PROC_LIST_COBROS_MANTENIMIENTO` al generar el reporte (en vez de parsear el render de
  Stimulsoft) y cubrir dos casos: (a) sin filtro de Cobrador, todas las filas devueltas tienen
  `COBRADOR` = "Caja y otros" (ninguna resuelve a un cobrador de mantenimiento); (b) filtrando por
  un cobrador conocido con datos de prueba, todas las filas devueltas tienen ese `COBRADOR` y
  ninguna aparece duplicada por comprobante (una fila por `NRO_COMPROBANTE`).
  - Agregados los dos casos al spec existente `playwright/specs/cobranza_mantenimiento.spec.js`
    (interceptando la respuesta de `PROC_LIST_COBROS_MANTENIMIENTO` en la pestaña del reporte).
    No se ejecutó el spec en esta sesión (a pedido explícito del desarrollador, sin correr comandos
    de test).

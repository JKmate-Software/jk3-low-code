## 1. Base de datos

- [x] 1.1 Escribir el script en `db-scripts/salidas_funeraria/pendientes/componer-observaciones-proc-get-salidas-fun-dia.sql`
      con un `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` que cambia el `SELECT` de
      `OBSERVACIONES_DEST_FINAL` (mismo nombre/tipo de columna de salida, sin agregar columnas
      nuevas al `RETURNS`) en ambos branches del `UNION ALL` (Cierre y Sin coordinación), para que
      devuelva `'Coronas: ' || COALESCE(CAST(S.CANTIDAD_CORONAS AS VARCHAR(10)), '0') || ' | Utiliza
      minibus: ' || (CASE WHEN COALESCE(S.UTILIZA_MINIBUS, 0) = 1 THEN 'Si' ELSE 'No' END) || ' |
      Obs: ' || COALESCE(S.OBSERVACIONES_DEST_FINAL, '')`. No ejecutar contra la base: queda
      pendiente de confirmación explícita del desarrollador (ver `db-scripts/README.md`). Cuando el
      desarrollador confirme que lo aplicó (o el agente lo ejecute vía `query_database` tras la
      confirmación), mover el archivo a `db-scripts/salidas_funeraria/aplicados/` con prefijo
      `AAAAMMDD-`.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Actualizar `playwright/specs/salidasFuneraria.spec.js`: ajustar cualquier assertion
      existente sobre el texto de la fila de observaciones al nuevo formato compuesto
      `"Coronas: xx | Utiliza minibus: Si/No | Obs: <texto>"`.
- [x] 2.2 Agregar un caso que cargue un servicio con `CANTIDAD_CORONAS`/`UTILIZA_MINIBUS` en null (o
      sin setear) y sin observación de texto, y verifique que la fila muestra
      `"Coronas: 0 | Utiliza minibus: No | Obs: "`.
- [x] 2.3 Agregar un caso con los tres datos cargados (coronas > 0, minibus = Si, observación con
      texto) y verificar el texto compuesto completo.

## 3. Verificación manual

- [x] 3.1 Con Claude in Chrome (o el desarrollador), abrir `abm/salidasFuneraria` contra la instancia
      real, ubicar un servicio con coronas/minibus/observación cargados y confirmar visualmente que
      la fila de observaciones del listado TV muestra el texto compuesto en el formato esperado, sin
      romper el layout responsive existente (horizontal y vertical).

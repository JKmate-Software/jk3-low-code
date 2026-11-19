## 1. Base de datos

- [x] 1.1 Resguardar el estado actual de `PROC_GET_CALE_CIERRE_FUT`, `PROC_GET_CALE_CIERRE_FUT_CRE`
      y `PROC_GET_CALE_CIERRE_FUT_INH` (ya extraído en
      `db-scripts/funeraria_calendario_cierre/rollback/estado-anulado-servicios-rollback.sql`).
- [x] 1.2 Aplicar `db-scripts/funeraria_calendario_cierre/pendientes/estado-anulado-servicios.sql`
      (los 3 `CREATE OR ALTER PROCEDURE` con el `CASE` de `ESTADO_DESTINO_FINAL` corregido) contra
      DESARROLLO, con confirmación explícita previa del programador.

## 2. Verificación

- [x] 2.1 Testing automatizado (Playwright): `abm/funeraria_calendario_cierre` ya está en
      `playwright/formularios.json`, cubierto por el spec genérico de smoke
      (`npm test -- -g "funeraria_calendario_cierre"`). El smoke solo valida que el formulario abre
      y sus controles responden, no el valor de ESTADO mostrado.
- [x] 2.2 Verificación manual: con un servicio de sepelio que tenga `FECHA_ANULACION` cargada
      (cualquiera de servicios/inhumaciones/cremaciones), confirmar en
      `abm/funeraria_calendario_cierre` que su fila muestra "ANULADO" en la columna ESTADO de la
      grilla correspondiente, y que servicios no anulados siguen mostrando CERRADO/PENDIENTE sin
      cambios. Requiere confirmación del desarrollador (captura o descripción explícita de lo
      visto).

## 1. Script de base de datos

- [x] 1.1 Escribir el script de modificación de `PROC_GET_SALIDAS_FUN_DIA` (agregar `S.ANULADO = 0`
      al `WHERE` de la rama "Cierre" y de la rama "Sin coordinación" del `UNION`, actualizando además
      "Última modificación" en el encabezado de comentario del SP) en
      `db-scripts/salidas_funeraria/pendientes/fix-filtro-anulados-salidas-fun-dia.sql`, sin
      ejecutarlo contra la base.
- [x] 1.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script. Si el agente
      puede ejecutarlo (`query_database`), correrlo recién tras la confirmación y mover el archivo a
      `db-scripts/salidas_funeraria/aplicados/` con prefijo de fecha (`AAAAMMDD-`). Si no puede,
      pedirle al desarrollador que lo corra manualmente y mover el archivo recién cuando confirme que
      lo aplicó.

## 2. Testing

- [x] 2.1 Verificación manual (DB): con `query_database`, ejecutar
      `SELECT * FROM PROC_GET_SALIDAS_FUN_DIA(:PFECHA)` para una fecha con al menos un
      `SERVICIO_SEPELIO` anulado (`ANULADO = 1`) en cada rama (uno retirado desde sala y uno sin
      `COD_SALA`/`COD_ENTIDAD_DESTINO` cargados) antes y después de aplicar el script, confirmando que
      esas filas desaparecen del resultado y que las filas de servicios no anulados (`ANULADO = 0`)
      se siguen devolviendo igual que antes.
- [x] 2.2 Testing automatizado (Playwright): no aplica -- `playwright/specs/salidasFuneraria.spec.js`
      mockea la respuesta de `PROC_GET_SALIDAS_FUN_DIA` (ver comentario en el spec), por lo que un
      test de UI no ejercita el filtro `ANULADO` real del SP; la verificación de este cambio queda
      cubierta por 2.1.

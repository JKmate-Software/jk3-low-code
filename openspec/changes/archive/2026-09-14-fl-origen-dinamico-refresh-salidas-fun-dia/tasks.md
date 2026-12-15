## 1. Base de datos (PROC_GET_SALIDAS_FUN_DIA)

- [x] 1.1 Escribir el script SQL (ALTER PROCEDURE de `PROC_GET_SALIDAS_FUN_DIA`, branch
      `TIPO_SALIDA = 'Cierre'`) en `db-scripts/salidas_funeraria/pendientes/<nombre>.sql`: el
      subquery de `ORIGEN` pasa a devolver `SALAS_SEPELIO.NOMBRE` de la sala del servicio y, cuando
      ese nombre sea `'DOMICILIO PARTICULAR'`, en su lugar `LOCALIDADES.NOMBRE` resuelto vía
      `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP`.
- [x] 1.2 Esperar confirmación explícita del desarrollador antes de ejecutar el script contra la
      base. Confirmado: ejecutarlo (vía `query_database` si es posible, o pedirle al desarrollador
      que lo corra) y mover el archivo a `db-scripts/salidas_funeraria/aplicados/` con prefijo de
      fecha (`AAAAMMDD-<nombre>.sql`).

## 2. Frontend (auto-refresh del dashboard)

- [x] 2.1 Editar directamente `eventos/1125813951-FORM_SCRIPTS.js`: cambiar el intervalo del
      `setInterval` de `sfCargarSalidas` de 5 a 1 minuto.
- [x] 2.2 Correr `compilar_y_previsualizar` y, con la respuesta `exitoso: true`, releer en frío
      `form.html`/`form.json` del formulario `1125813951-salidasFuneraria` para confirmar que el
      cambio de JS se sirve correctamente.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): actualizar `playwright/specs/salidasFuneraria.spec.js`
      agregando casos para la columna Origen -- muestra `SALAS_SEPELIO.NOMBRE` cuando la sala no es
      domicilio particular, y muestra `LOCALIDADES.NOMBRE` cuando la sala es
      `'DOMICILIO PARTICULAR'`.
- [x] 3.2 Verificación manual: confirmar con el desarrollador, con captura del dashboard real, que
      ambos casos de Origen se ven correctos y que el auto-refresh a 1 minuto no genera carga
      perceptible sobre el servidor.

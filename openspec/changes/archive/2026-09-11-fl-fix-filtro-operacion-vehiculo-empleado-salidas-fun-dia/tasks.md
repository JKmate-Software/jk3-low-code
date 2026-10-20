## 1. Preparar el script de base de datos

- [x] 1.1 Escribir el script en `db-scripts/salidas_funeraria/pendientes/fix-filtro-operacion-vehiculo-empleado-salidas-fun-dia.sql`
  con un `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` que agrega
  `AND SSO.OPERACION = 'Traslado Destino Final'` al `WHERE` de la subquery de `VEHICULO_EMPLEADO`
  en el branch `'Cierre'`, dejando el resto del procedure (parámetros, columnas de salida, branch
  `'Sin coordinación'`, `ORDER BY`) sin cambios.
- [x] 1.2 Pedir confirmación explícita del desarrollador antes de aplicar el script contra la base.
- [x] 1.3 Una vez confirmado y aplicado (por el agente vía `query_database` si está autorizado, o
  manualmente por el desarrollador), mover el archivo a
  `db-scripts/salidas_funeraria/aplicados/AAAAMMDD-fix-filtro-operacion-vehiculo-empleado-salidas-fun-dia.sql`
  con el prefijo de fecha real de aplicación.

## 2. Verificación funcional

- [x] 2.1 Con `extract_ddl` (tipo `procedure`, nombre `PROC_GET_SALIDAS_FUN_DIA`), releer en frío el
  procedure ya aplicado para confirmar que el filtro `SSO.OPERACION = 'Traslado Destino Final'`
  quedó persistido en la subquery de `VEHICULO_EMPLEADO`.
- [x] 2.2 No hace falta recompilar el formulario (`compilar_y_previsualizar`): no se tocó ningún
  control ni evento, solo el procedure de backend.

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/salidasFuneraria.spec.js`, agregar un caso que cargue un servicio de
  prueba con operadores en `SERVICIOS_SEPELIOS_OPERADORES` para dos operaciones distintas (una
  `'Traslado Destino Final'` y otra, p. ej. `'Traslado Terrestre'`) y verifique que la columna
  "Vehículo / Empleado" del tablero solo muestra los operadores de `'Traslado Destino Final'`.
  (Nota: dado que esta suite mockea la respuesta del webservice y el front-end no filtra por
  operación -- eso vive 100% en el WHERE del SP, ya verificado vía `extract_ddl` en 2.1 -- el caso
  agregado es una regresión de display: dado un `VEHICULO_EMPLEADO` ya filtrado por el SP, la
  grilla muestra exactamente esos pares y ninguno más. Decisión confirmada con el desarrollador.)

## 4. Verificación manual

- [x] 4.1 El desarrollador confirma en la instancia real (captura o descripción explícita) que,
  para un servicio con operadores de más de una operación, el tablero de salidas ya no mezcla
  vehículos/empleados de operaciones distintas a "Traslado Destino Final".

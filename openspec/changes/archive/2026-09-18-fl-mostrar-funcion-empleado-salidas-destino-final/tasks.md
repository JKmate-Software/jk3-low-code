## 1. Base de datos

- [x] 1.1 Escribir el script en `db-scripts/salidas_funeraria/pendientes/agregar-funcion-operador-vehiculo-empleado.sql`
      con el `ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` que agrega un `LEFT JOIN` a
      `FUNCIONES_OPERACIONES_SERV_SEP` (por `SSO.COD_FUNCION_OPERACION_SERV_SEP =
      FOP.COD_FUNCION_OPERACION_SERV_SEP`) en la subquery que arma `VEHICULO_EMPLEADO`, y compone
      cada par como `COALESCE(A.DESCRIPCION, 'Sin auto') || ' | ' || COALESCE(EMP.APELLIDO_NOMBRE,
      'Sin empleado') || COALESCE(' [' || FOP.DESCRIPCION || ']', '')` (sin sufijo cuando
      `COD_FUNCION_OPERACION_SERV_SEP` es `NULL`).
- [x] 1.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script contra la base.
      Tras confirmar y aplicarlo (por `query_database` si el agente puede, o manualmente el
      desarrollador), mover el archivo a `db-scripts/salidas_funeraria/aplicados/` con prefijo de
      fecha (`AAAAMMDD-agregar-funcion-operador-vehiculo-empleado.sql`).

## 2. Verificación

- [x] 2.1 Verificación manual: con el script ya aplicado, abrir `salidasFuneraria` y confirmar que
      un servicio con operador con función cargada muestra `<vehículo> | <empleado> [<función>]`
      en la grilla, y uno sin función muestra el par igual que antes (sin sufijo). Confirmado por
      el desarrollador: se ve bien.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar `playwright/specs/salidasFuneraria.spec.js`: en los mocks de
      `PROC_GET_SALIDAS_FUN_DIA` que ejercitan la columna Vehículo/Empleado (test "la columna
      Vehículo / Empleado muestra únicamente los pares que vienen en VEHICULO_EMPLEADO..."),
      agregar un caso con `VEHICULO_EMPLEADO` incluyendo el sufijo `[<función>]` (ej.
      `'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL [Chofer]'`) y
      assertions sobre `.sf-empleado` verificando que el texto completo (nombre + `[función]`) se
      muestra tal cual viene del mock, y otro caso sin función (par sin sufijo) confirmando que no
      rompe el parseo existente.

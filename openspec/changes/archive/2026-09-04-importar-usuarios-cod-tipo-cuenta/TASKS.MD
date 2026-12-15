## 1. Base de datos

- [x] 1.1 Escribir el script en
  `db-scripts/importar_usuarios_empleados_vendedores/pendientes/01-alter-domain-tipo-cuenta-banco.sql`
  con `ALTER DOMAIN T_TIPO_CUENTA_BANCO TYPE VARCHAR(20)` y el `CHECK` reemplazado para incluir los
  dos valores nuevos: `CHECK (VALUE IS NULL OR (VALUE IN ('Cuenta Corriente','Caja de Ahorro',
  'Tarjeta de Debito','Cuenta de Cheques','Cuenta clave','Cuenta Vista','Chequera Electrónica')))`.
- [x] 1.2 Escribir el script en
  `db-scripts/importar_usuarios_empleados_vendedores/pendientes/02-alter-empleados-tipo-cuenta.sql`
  con `ALTER TABLE EMPLEADOS ADD TIPO_CUENTA T_TIPO_CUENTA_BANCO` (nullable, sin FK — el dominio ya
  valida los valores permitidos).
- [x] 1.3 Mostrarle los dos scripts al desarrollador y esperar su confirmación explícita antes de
  ejecutarlos (nunca ejecutar DDL directo). Solo si el agente puede ejecutarlos (`query_database`)
  y el desarrollador confirma, correrlos y mover cada archivo a `aplicados/` con prefijo de fecha
  (`AAAAMMDD-nombre.sql`); si no puede ejecutarlos, pedirle al desarrollador que los corra
  manualmente y mover el archivo recién cuando confirme que lo aplicó.

## 2. Stored procedures

- [x] 2.1 Escribir el script en
  `db-scripts/importar_usuarios_empleados_vendedores/pendientes/03-alter-proc-val-semi-usr-emp-vend.sql`
  con `CREATE OR ALTER PROCEDURE PROC_VAL_SEMI_USR_EMP_VEND`: agregar `V_TIPO_CUENTA VARCHAR(20)`
  a las variables declaradas y al `FOR SELECT`/`INTO` sobre `SEMI_USR_EMP_VEND`, y agregar la
  validación condicional (mismo patrón que `COD_PERFIL_SEG`/`COD_PROFESION`, sección "2) Codigos de
  catalogo"): `IF (V_ERROR = '' AND V_TIPO_CUENTA IS NOT NULL) THEN BEGIN IF (V_TIPO_CUENTA NOT IN
  ('Cuenta Corriente','Caja de Ahorro','Tarjeta de Debito','Cuenta de Cheques','Cuenta clave',
  'Cuenta Vista','Chequera Electrónica')) THEN V_ERROR = 'El TIPO_CUENTA ''' || :V_TIPO_CUENTA ||
  ''' no es válido'; END`.
- [x] 2.2 Escribir el script en
  `db-scripts/importar_usuarios_empleados_vendedores/pendientes/04-alter-proc-ins-usr-emp-vend.sql`
  con `CREATE OR ALTER PROCEDURE PROC_INS_USR_EMP_VEND`: agregar `V_TIPO_CUENTA VARCHAR(20)` a las
  variables declaradas y al `FOR SELECT`/`INTO` sobre `SEMI_USR_EMP_VEND`, y agregar `TIPO_CUENTA`
  a la lista de columnas y valores del `INSERT INTO EMPLEADOS` (paso "2) Empleado"), con valor
  `:V_TIPO_CUENTA`.
- [x] 2.3 Mostrarle los dos scripts al desarrollador y esperar confirmación explícita antes de
  ejecutarlos, siguiendo el mismo flujo de confirmación/aplicado que 1.3.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): agregar/actualizar caso en
  `playwright/specs/importar_usuarios_empleados_vendedores.spec.js` (crear el spec si no existe)
  cubriendo: carga de un Excel con `TIPO_CUENTA` válido (incluir un caso con uno de los dos valores
  nuevos, `'Cuenta Vista'` o `'Chequera Electrónica'`) → validar → guardar → el `EMPLEADOS`
  resultante tiene `TIPO_CUENTA`; carga con `TIPO_CUENTA` con un valor no permitido por el dominio
  → `btnValidar_CLICK` marca error en la grilla de preview; carga sin `TIPO_CUENTA` (campo vacío) →
  se importa igual, sin error, con `TIPO_CUENTA` en `NULL`.
- [x] 3.2 Verificación manual: confirmar con el desarrollador (captura o descripción explícita) que
  un Excel de prueba con la columna `TIPO_CUENTA` (incluyendo alguno de los dos valores nuevos) se
  procesa correctamente end to end contra una instancia real, dado que este flujo depende de un
  archivo Excel externo que Playwright no genera por sí solo.

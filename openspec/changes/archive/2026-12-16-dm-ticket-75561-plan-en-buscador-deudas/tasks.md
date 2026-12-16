## 1. Estado previo

- [x] 1.1 Extraer el DDL vigente de `PROC_GET_DEUDAS_X_CLIE` en DESARROLLO (`extract_ddl` de `jk3-DESARROLLO`, envuelto en `SET TERM`) a `db-scripts/imputyfacturacion/rollback/AAAAMMDD-01-PROC_GET_DEUDAS_X_CLIE-plan-carnet-rollback.sql`, con el `HASH()` de `RDB$PROCEDURE_SOURCE` en el encabezado. Verificar que contiene la macro `ESTREACORI` (versión del script central 94) y actualizar la ruta del rollback en el encabezado del script de `pendientes/`.

## 2. Base de datos

- [x] 2.1 Revisar `db-scripts/imputyfacturacion/pendientes/01-PROC_GET_DEUDAS_X_CLIE-plan-carnet.sql` contra el DDL de la task 1.1: la única diferencia tiene que ser el encabezado y las tres asignaciones de `DESCRIPCION_CONTRATO` en las ramas de `CUOTAS_PERIODICAS` (verificar con `diff -w`). Aplicarlo en DESARROLLO con la confirmación del desarrollador y moverlo a `aplicados/`.
- [x] 2.2 Verificar en DESARROLLO que `SELECT * FROM PROC_GET_DEUDAS_X_CLIE(NULL, NULL, <cliente>, NULL, NULL)` devuelve, para un carnet con integrantes con plan, la lista de planes en `DESCRIPCION_CONTRATO`; para uno sin plan, `DESCRIPCION_CONTRATO = DESCRIPCION`; y para créditos y documentos de fondos, lo mismo que antes. Comparar la cantidad de filas con la versión previa (mismos parámetros) y anotar el tiempo de la consulta.

## 3. Verificación en la base de OMSA

- [x] 3.1 Con la versión nueva aplicada en una base de OMSA (no en `omsasersoc-test`, que es una copia local; la base la indica el desarrollador), abrir `abm/imputyfacturacion`, buscar al cliente 17316 y abrir el buscador de deudas: "Descripción contrato" tiene que mostrar "PLAN COMUNIDAD" en el legajo 13483 y "PLAN OMSA" en el 13498. Seleccionar uno y confirmar que `GRILLACUOTAS` carga sus cuotas. Antes de desplegar, comparar el hash del fuente en la base destino con el de la task 1.1 y el de OMSA de prueba (`7536710032106760372`, previo al script 94).

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): `abm/imputyfacturacion` ya está en `playwright/formularios.json`, así que el smoke genérico lo cubre y no hay spec que escribir. Correr `npm test -- -g "imputyfacturacion"` y verificar que pase (exit code 78 = entorno inalcanzable, no es falla).
- [x] 4.2 Verificación manual: captura del buscador de deudas con el plan en "Descripción contrato" (task 3.1), confirmada por el desarrollador. El cambio es solo de contenido de una columna del browser, que el smoke no valida.

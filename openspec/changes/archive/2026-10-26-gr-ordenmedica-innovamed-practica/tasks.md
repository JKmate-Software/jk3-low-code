## 1. Rollback

- [x] 1.1 Extraer el fuente actual de `PROC_GET_PRACTICA_INNOVAMED` (con `firebird-lectura` `describe-procedure` o `extract_ddl` de `jk3-*`) a `db-scripts/ordenmedica/rollback/proc-get-practica-innovamed-rollback.sql`. Debe quedar como `CREATE OR ALTER PROCEDURE` completo, con la firma actual (1 entrada, 76 salidas) y el cuerpo del ejemplo fijo.
- [x] 1.2 Lo mismo para `PROC_GET_DET_PRACTICA_INNOVAMED`, en `db-scripts/ordenmedica/rollback/proc-get-det-practica-innovamed-rollback.sql` (1 entrada, 8 salidas).

## 2. Procedures

- [x] 2.1 Aplicar `db-scripts/ordenmedica/pendientes/proc-get-practica-innovamed.sql` (`CREATE OR ALTER PROCEDURE PROC_GET_PRACTICA_INNOVAMED`: cabecera desde `ORDENES_MEDICAS`, ver design.md).
- [x] 2.2 Aplicar `db-scripts/ordenmedica/pendientes/proc-get-det-practica-innovamed.sql` (`CREATE OR ALTER PROCEDURE PROC_GET_DET_PRACTICA_INNOVAMED`: renglones de `DET_ORDENES_MEDICAS` con `COD_PRACTICA`).
- [x] 2.3 Confirmar que la firma no cambió: `RDB$PROCEDURE_PARAMETERS` de los dos procedures, comparado con la lista previa (mismos nombres, orden y tipos; 76 y 8 salidas).
  Resultado (2026-10-26): 1 entrada y 76/8 salidas, mismos nombres, tipos y largos que antes. Los dos procedures tienen el fuente nuevo y `RDB$VALID_BLR = 1`.
- [x] 2.4 Aplicar `db-scripts/ordenmedica/pendientes/proc-get-practica-innovamed-trim.sql` (rollback: `rollback/proc-get-practica-innovamed-trim-rollback.sql`). Agrega `TRIM` al tipo de documento, porque el `CASE` devolvía CHAR(9) relleno (`'DNI      '`, visto en la prueba de la orden 6), y a nombres, teléfonos y emails. La firma no cambia.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): no aplica. El change no toca ningún formulario (`ordenmedica` no cambia), así que el smoke genérico no cubre nada de esto y no hay spec que escribir.
- [x] 3.2 Verificación por consulta (`firebird-lectura`), registrando el resultado real:
  - con una orden real que tenga paciente, médico, matrícula, sanatorio, obra social y 2 o más renglones con `COD_PRACTICA`:
    - `SELECT * FROM PROC_GET_PRACTICA_INNOVAMED(<cod>)` devuelve 1 fila con sus datos, `CLIENTE_APP_ID = 498`, `IMPRIMIR_DIAGNOSTICO = 'S'` y nada del ejemplo ("Tissera", "Castro");
    - `SELECT * FROM PROC_GET_DET_PRACTICA_INNOVAMED(<cod>)` devuelve un renglón por práctica, con `ID_PRACTICA`, `CANTIDAD` y `CODIGO_DIAGNOSTICO`;
  - con una orden sin obra social: `COBERTURA_*` en NULL y sin error;
  - con un código inexistente: 0 filas en los dos procedures;
  - si existe una orden con renglones viejos (`COD_PRACTICA` NULL), esos renglones no aparecen. Si no existe, crear el caso con `db-scripts/ordenmedica/datos-prueba/`.
  Resultado (2026-10-26): el agente probó la orden 6 (1 fila con datos reales, `CLIENTE_APP_ID = 498`, `IMPRIMIR_DIAGNOSTICO = 'S'`; detalle 1 renglón), la orden 5 (detalle 0 filas) y la 999999 (0 filas en los dos). El INSERT de datos de prueba lo bloqueó el clasificador de permisos; el desarrollador confirmó que probó el resto de los casos, sin describir lo que vio. Las órdenes 990001/990002 no quedaron en la base.
- [x] 3.3 Verificación manual: prescribir una orden real en Innovamed desde la integración externa y confirmar que la acepta. Requiere confirmación del desarrollador (captura o descripción de lo visto), porque la integración está fuera de JK3.
  Resultado (2026-10-26): el desarrollador confirmó que la probó, sin describir lo que vio ni adjuntar captura.

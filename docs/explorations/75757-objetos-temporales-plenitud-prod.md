# Ticket #75757: objetos temporales en plenitud-prod

Tablas y SP auxiliares de la conciliación CxC contra Balance por tercero. Autorizados el 16/12/2026, con prefijo
`TMP_75757_`. **Se borran al terminar la conciliación.** No los usa ningún formulario, SP ni reporte del sistema.

| Objeto | Tipo | Creado | Contenido | Estado |
|---|---|---|---|---|
| `TMP_75757_DOC` | Tabla | 16/12/2026 | Un registro por documento a clasificar (transacción 3722439), con importes por hipótesis y causa | Creada |
| `TMP_75757_MOV` | Tabla | 16/12/2026 | Movimientos de esos documentos en la 13050501, ejercicio 20, hasta el 16/12/2026 (índice `TMP_75757_MOV_I1`) | Creada |
| `TMP_75757_MOV25` | Tabla | 16/12/2026 | Movimientos de 2025 en la 13050501 de los documentos cuyo saldo viene de ese año | Creada |
| `TMP_75757_DOC_REF` | Tabla | 16/12/2026 | Documento de la factura por asiento (change `ap-tarea-7277-corregir-documento-terceros-2026`) | Creada |
| `TMP_75757_DOC_CORR` | Tabla | 16/12/2026 | Plan y respaldo de la corrección de documentos de 2026: valor anterior y nuevo por línea. Sin ella no hay rollback. También la usa el rollback de las 4 notas de crédito (script 11) | Creada |
| `TMP_75757_CLI_PLAN` | Tabla | 17/12/2026 | Plan y respaldo de las correcciones de clientes (scripts 12 a 19 de `PLENITUD_TERCEROS_DOC_T7277`) | Creada |
| `TMP_75757_CLI_RESP` | Tabla | 17/12/2026 | Respaldo de los maestros 4794489 y 7534047 (datos personales) | Creada |
| `TMP_75757_DEV_RESP` | Tabla | 17/12/2026 | Estado previo de los 1.102 saldos a favor devueltos del Excel de diciembre (change `ap-ticket-75757-devolucion-saldos-favor-xls-dic`). Sin ella no hay rollback | Creada |
| `EX_TMP_75757` | Excepción | 16/12/2026 | Error de las validaciones de esa corrección | Creada |

## Borrado al cerrar

Antes de borrar, confirmar que la lista coincide con la base:

```sql
SELECT RDB$RELATION_NAME FROM RDB$RELATIONS WHERE RDB$RELATION_NAME STARTING WITH 'TMP_75757_';
SELECT RDB$PROCEDURE_NAME FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME STARTING WITH 'TMP_75757_';
```

```sql
DROP TABLE TMP_75757_DEV_RESP;
DROP TABLE TMP_75757_CLI_PLAN;
DROP TABLE TMP_75757_CLI_RESP;
DROP TABLE TMP_75757_DOC_CORR;
DROP TABLE TMP_75757_DOC_REF;
DROP EXCEPTION EX_TMP_75757;
DROP TABLE TMP_75757_MOV25;
DROP TABLE TMP_75757_MOV;
DROP TABLE TMP_75757_DOC;
```

Además, las corridas del control dejaron datos en `SEMI_CONTROL_INFORMES` (transacciones 3722409, 3722439, 3724747, 3724754,
3724790, 3724813, 3725124, 3728034, 3728096, 3728395 y 3728621). Es la tabla
de trabajo normal del informe: no se borran sin decidirlo aparte.

## Mantenimiento nocturno (`TABLAS_A_BORRAR`)

Revisado el 17/12/2026: el mantenimiento (`JKMT_BUSCAR_SEMI_TEMP`) vacía las tablas listadas en `TABLAS_A_BORRAR`. Ni
`SEMI_CONTROL_INFORMES` ni las `TMP_75757_*` están en la lista, así que no se quitó nada. Sí se vacían `TABLA_TEMPORAL_FILTRO`,
`TABLA_TEMPORAL_FILTRO_ART` y `TABLA_TEMPORAL_FILTRO_COMP`, que se usaron en los pasajes: no hacen falta, porque los asientos creados
quedan identificados por su rango (3140371 a 3143051).

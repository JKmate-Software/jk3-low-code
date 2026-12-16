# Ticket #75757: objetos temporales en plenitud-prod

Tablas y SP auxiliares de la conciliación CxC contra Balance por tercero. Autorizados el 16/12/2026, con prefijo
`TMP_75757_`. **Se borran al terminar la conciliación.** No los usa ningún formulario, SP ni reporte del sistema.

| Objeto | Tipo | Creado | Contenido | Estado |
|---|---|---|---|---|
| `TMP_75757_DOC` | Tabla | 16/12/2026 | Un registro por documento a clasificar (transacción 3722439), con importes por hipótesis y causa | Creada |
| `TMP_75757_MOV` | Tabla | 16/12/2026 | Movimientos de esos documentos en la 13050501, ejercicio 20, hasta el 16/12/2026 (índice `TMP_75757_MOV_I1`) | Creada |
| `TMP_75757_MOV25` | Tabla | 16/12/2026 | Movimientos de 2025 en la 13050501 de los documentos cuyo saldo viene de ese año | Creada |

## Borrado al cerrar

Antes de borrar, confirmar que la lista coincide con la base:

```sql
SELECT RDB$RELATION_NAME FROM RDB$RELATIONS WHERE RDB$RELATION_NAME STARTING WITH 'TMP_75757_';
SELECT RDB$PROCEDURE_NAME FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME STARTING WITH 'TMP_75757_';
```

```sql
DROP TABLE TMP_75757_MOV25;
DROP TABLE TMP_75757_MOV;
DROP TABLE TMP_75757_DOC;
```

Además, las corridas del control dejaron datos en `SEMI_CONTROL_INFORMES` (transacciones 3722409 y 3722439). Es la tabla
de trabajo normal del informe: no se borran sin decidirlo aparte.

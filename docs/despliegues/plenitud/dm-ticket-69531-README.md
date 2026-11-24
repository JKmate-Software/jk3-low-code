# Despliegue en Plenitud: ticket #69531 (pagos a titulares retirados)

Change: `openspec/changes/dm-ticket-69531-pagos-titulares-retirados/`. Base de referencia: `plenitud-test` (comparada
el 2026-11-19). Lo corre el desarrollador a mano, con su ok, en cada base de Plenitud. Los scripts de `db-scripts/`
se aplican solo en DESARROLLO, así que este despliegue va aparte.

## Antes de empezar: verificar que la base no cambió

Los scripts 05, 06 y el de `PROC_PROCESAR_PAGOS_YF` reemplazan el SP completo. Si el fuente de la base no es el que se
comparó, hay que volver a compararlo antes de seguir.

```sql
SELECT TRIM(RDB$PROCEDURE_NAME) N, CAST(HASH(RDB$PROCEDURE_SOURCE) AS VARCHAR(30)) H, OCTET_LENGTH(RDB$PROCEDURE_SOURCE) O
FROM RDB$PROCEDURES
WHERE RDB$PROCEDURE_NAME IN ('PROC_CONSULTA_DEUDA_CONFIG', 'PROC_GET_DEUDAS_X_CLIE', 'PROC_PROCESAR_PAGOS_YF');
```

| SP | HASH esperado (plenitud-test, 2026-11-19) | Bytes |
|---|---|---|
| `PROC_CONSULTA_DEUDA_CONFIG` | 7891713366123577268 | 4.739 |
| `PROC_GET_DEUDAS_X_CLIE` | 469245596744239668 | 9.161 |
| `PROC_PROCESAR_PAGOS_YF` | 727851008525573940 | 36.806 |

Y que la configuración esté (`ESTREACORI = '2008,5000'`, `ESTREACDES = 1` activo):

```sql
SELECT MACRO, VALOR_CARACTER, VALOR_NUMERICO FROM CONFIGURACION_GENERAL WHERE MACRO IN ('ESTREACORI', 'ESTREACDES');
```

## Orden

| # | Script | Qué hace |
|---|---|---|
| 1 | `db-scripts/imputyfacturacion/aplicados/20261119-01-tipos-vencimientos-reactiva-al-dia.sql` | Columna `TIPOS_VENCIMIENTOS.REACTIVA_AL_DIA` |
| 2 | `db-scripts/imputyfacturacion/aplicados/20261119-02-PRV_REACTIVAR_CONFIG_AL_DIA.sql` | SP nuevo de reactivación |
| 3 | `db-scripts/imputyfacturacion/aplicados/20261119-05-PROC_GET_DEUDAS_X_CLIE-estados-reactivables.sql` | Lista de deudas: incluye los estados de `ESTREACORI` |
| 4 | `db-scripts/imputyfacturacion/aplicados/20261119-06-PROC_CONSULTA_DEUDA_CONFIG-version-plenitud.sql` | Consulta de cuotas: la versión de Plenitud más `ESTREACORI` |
| 5 | `docs/despliegues/plenitud/dm-ticket-69531-PROC_PROCESAR_PAGOS_YF-plenitud.sql` | Motor de cobro: la versión de Plenitud más la reactivación |
| 6 | `UPDATE TIPOS_VENCIMIENTOS SET REACTIVA_AL_DIA = 1 WHERE COD_TIPO_VENCIMIENTO IN (1, 4);` | Marca Venc. 1 y 4 |

**No aplicar en Plenitud** los scripts 03 ni 04 de `db-scripts/imputyfacturacion/aplicados/` (son versiones de
DESARROLLO), ni las migraciones #32 y #38 de ClienteFlutterMigraciones: el 04, el #32 y el #38 llaman a
`PROC_PROCESAR_PAGOS_YF_GENNC` (24 parámetros) y `PROC_PROCESAR_PAGOS_YF_DET_COMP` (12), que en Plenitud tienen 21 y 11,
y traen los cambios de la tarea 6768 y del #38.

Respaldos (versión de Plenitud al 2026-11-19, por si hay que volver atrás): paso 3
`dm-ticket-69531-PROC_GET_DEUDAS_X_CLIE-plenitud-rollback.sql`, paso 4
`dm-ticket-69531-PROC_CONSULTA_DEUDA_CONFIG-plenitud-rollback.sql`, paso 5
`dm-ticket-69531-PROC_PROCESAR_PAGOS_YF-plenitud-rollback.sql`. Valen solo si el HASH de la tabla de arriba coincidió.
Los pasos 1 y 2 se revierten con `DROP PROCEDURE PRV_REACTIVAR_CONFIG_AL_DIA` y
`ALTER TABLE TIPOS_VENCIMIENTOS DROP REACTIVA_AL_DIA`, después de restaurar el paso 5.

## Después de aplicar

```sql
SELECT TRIM(RDB$PROCEDURE_NAME) N, RDB$VALID_BLR V, CAST(HASH(RDB$PROCEDURE_SOURCE) AS VARCHAR(30)) H, OCTET_LENGTH(RDB$PROCEDURE_SOURCE) O
FROM RDB$PROCEDURES
WHERE RDB$PROCEDURE_NAME IN ('PRV_REACTIVAR_CONFIG_AL_DIA', 'PROC_GET_DEUDAS_X_CLIE', 'PROC_CONSULTA_DEUDA_CONFIG',
  'PROC_PROCESAR_PAGOS_YF', 'PROC_CONSULTA_DEUDA_AGRUP', 'PROC_CONSULTA_DEUDA_AGRUP_SEMI', 'PROC_CONSULTA_DEUDA_AGRUP_SEMI2');
```

Todos con `V = 1`. El HASH depende de los saltos de línea con que la herramienta envíe el script:

| SP | HASH con LF | HASH con CRLF |
|---|---|---|
| `PRV_REACTIVAR_CONFIG_AL_DIA` | 622283833563063812 (3.053 bytes) | 1146282883626055764 (3.121) |
| `PROC_GET_DEUDAS_X_CLIE` | 929798468503588916 (10.403) | 4513144397684243684 (10.669) |
| `PROC_CONSULTA_DEUDA_CONFIG` | 1014900706066640932 (5.828) | 618667478867306276 (5.941) |
| `PROC_PROCESAR_PAGOS_YF` | 4878143424725778324 (36.804) | 84771791223968884 (37.751) |

Prueba funcional: configuración 476844 (contrato FW147541, cliente 4940420, estado 2008, Vencimiento 1, cuotas 10 a
12). Buscar por documento, elegir la solicitud, ver las 3 cuotas, cobrarlas completas y verificar que quede en estado
1 con `FECHA_BAJA` y `COD_USUARIO_BAJA` en NULL.

## Fuera de este despliegue

- Búsqueda por carnet: sigue mostrando solo solicitudes activas (design, Non-Goals).
- Cambios de DESARROLLO en el motor de cobro que Plenitud no tiene (tarea 6768, propuesta en la factura, #38, fecha
  de rendición `PRJ_PLENITUD`): se llevan aparte, con aviso al cliente. Cuando se lleve la versión de DESARROLLO de
  `PROC_PROCESAR_PAGOS_YF`, la reactivación ya viene incluida.

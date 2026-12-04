# Relevamiento TEPIC: objetos de `abm/refacturar_comprobante`

Change: `rg-refacturar-comprobante-correcciones` (task 5.1). Fecha: 2026-11-30. Solo lectura, con
`firebird-clientes`.

## Bases consultadas

| Alias | Base | Resultado |
|---|---|---|
| `tepic-test` | `127.0.0.1:C:\JAKEMATE\BASE\JARDINESTEPIC_TEST.FDB` | Consultada |
| `tepic-remote-test` | `192.168.70.19:D:\JAKEMATE\BASE\JARDINESTEPICTEST.FDB` | Sin conexión (timeout en 3050) |

## Resultado en `tepic-test`

| Objeto | Tipo | En TEPIC | En DESARROLLO | Qué falta |
|---|---|---|---|---|
| `SEMI_FILTRO_DATOS_COMPROBANTE` | tabla | existe, 9 columnas | 9 columnas | nada |
| `CFDI_MOTIVO_CANCEL_COMP` | tabla | existe, 5 filas | seed `aplicados/20261117-seed-cfdi-motivo-cancel-comp.sql` | nada (comparar filas si hace falta) |
| `PROC_GENERAR_FILTRO` | SP | existe | existe | nada |
| `PROC_INS_SEMI_FIL_DATCOMP` | SP | existe, 3 entradas | 3 entradas | nada |
| `PROC_UPD_SEMI_FIL_DATCOMP` | SP | existe, 9 entradas | 9 entradas | nada |
| `PROC_REFACTURAR_COMP` | SP | existe, 7 entradas, **sin** `RESULTADO=1;` | 7 entradas, con `RESULTADO=1` (este change) | el cambio de este change |
| `PROC_GET_FORMATO_COMPROBANTE`, `PROC_VER_COMPROBANTE`, `PROC_GET_CLIENTES_FILTRO` | SP | existen | existen | nada |
| Webservice `PROC_REFACTURAR_COMP` | `METODOS_WEBSERVICES` | **versión vieja**: `SELECT * FROM PROC_REFACTURAR_COMP(@PCOD_TALONARIO, @PNRO_COMPROBANTE, @PFECHA_COMP)` (modificado 2026-02-13) | 7 parámetros (`@PCOD_USUARIO`, `@PFECHA_NUEVA`, ...) | actualizar el webservice |
| Webservice `PROC_GENERAR_FILTRO` | `METODOS_WEBSERVICES` | existe | existe | nada |
| Webservice `PROC_INS_SEMI_FIL_DATCOMP` | `METODOS_WEBSERVICES` | **no existe** | existe | dar de alta |
| Webservice `PROC_UPD_SEMI_FIL_DATCOMP` | `METODOS_WEBSERVICES` | **no existe** | existe | dar de alta |

## Conclusiones

- En `tepic-test`, los objetos de BD ya están: tabla, SPs nuevos y `PROC_REFACTURAR_COMP` de 7
  parámetros. Lo que la revisión vio como "el SP tiene solo 3 entradas" corresponde al **webservice**
  `PROC_REFACTURAR_COMP`, que sigue con el SQL de febrero, o a otra base TEPIC (`tepic-remote-test`
  no respondió).
- Para que el formulario funcione en TEPIC hace falta:
  1. El SP `PROC_REFACTURAR_COMP` con `RESULTADO=1`: migración de este change.
  2. El webservice `PROC_REFACTURAR_COMP` actualizado a 7 parámetros.
  3. Los webservices `PROC_INS_SEMI_FIL_DATCOMP` y `PROC_UPD_SEMI_FIL_DATCOMP` dados de alta.
  4. El formulario publicado con sus eventos nuevos y el browser `PROC_GET_CLIENTES_FILTRO` linkeado.
- Al archivar: adoptar las filas de `DB_AUDITORIA_CAMBIOS` 1378-1382, 1494, 1495, 1500, 1501, 1517 y
  1518 y la de la task 2.2. La tabla y los SPs ya existen en `tepic-test`, así que esa migración tiene
  que ser idempotente (`CREATE OR ALTER` / tabla ya existente) o limitarse a
  `PROC_REFACTURAR_COMP`. Hay que decidirlo al armar la migración, según el estado de la base TEPIC
  real (no la de test).
- Pendiente: repetir el relevamiento en `tepic-remote-test` cuando haya conexión, y confirmar cómo
  viajan los webservices a TEPIC (con la publicación del formulario o aparte). Es la pregunta abierta
  de design.md.

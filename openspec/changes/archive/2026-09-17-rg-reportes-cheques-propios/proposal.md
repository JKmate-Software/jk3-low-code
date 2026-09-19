**Tarea JKmate:** #6033 -- Reportes JK3 de cheques propios (con numero y sin numero) y alta en FORMATOS_IMPRESION

## Why

Hoy la impresión de cheques propios en JK3 solo cuenta con los formatos `imprimirChequeVista`
(`COD_REPORTE_WEB` 1111614) e `imprimirChequeDiferido` (1111613). El cliente sigue usando en
Delphi dos formatos de cheque propio adicionales -- "con número" y "sin número" -- que no tienen
equivalente en JK3, por lo que las chequeras que hoy usan esos formatos en Delphi no tienen un
formato de impresión JK3 válido al que apuntar.

## What Changes

- El desarrollador crea manualmente en el IDE JK3, fuera de la ejecución de este change, dos
  Reportes Web que replican campo por campo el layout de los reportes Delphi
  `ReporteFormatoChequesCortes` (con número) y `ReporteFormatoChequesCortesSinNro` (sin número):
  `imprimirChequePropioConNumero` e `imprimirChequePropioSinNumero`. Este change documenta el
  layout y confirma que la fuente de datos ya existe, pero no ejecuta el alta de los reportes.
- Análisis de datos: el procedure ya existente `PROC_GET_DATOS_CHEQUE` cubre casi todos los campos
  de ambos layouts, salvo el alias del usuario que emitió el cheque (`QRDBUSUARIO` en Delphi). Ese
  campo se agrega a `PROC_GET_DATOS_CHEQUE` (`ALTER PROCEDURE`, agregar columna de salida
  `USUARIO`) -- ver Impact. El desarrollador crea manualmente el/los webservice(s) que consumen el
  procedure ya modificado.
- Se dan de alta dos filas nuevas en `FORMATOS_IMPRESION` (una por reporte, una vez que el
  desarrollador haya cargado ambos reportes y tenga su `NOMBRE_REPORTE_WEB` definitivo), con
  `ES_FORMATO_CHEQUE = 1` y `MODULO_FONDOS = 1`, para que ambos formatos aparezcan en el combo de
  selección de formato del ABM de chequeras (que ya lee `FORMATOS_IMPRESION` sin cambios).
- No se modifica ningún otro objeto existente además de `PROC_GET_DATOS_CHEQUE`: el resto es alta
  pura (2 reportes manuales + 2 filas de `FORMATOS_IMPRESION`).

## Capabilities

### New Capabilities
- `formatos_impresion/reportes-cheques-propios`: alta de dos formatos de impresión de cheque
  propio (con número / sin número) como Reportes Web JK3, disponibles para asignar a una chequera
  vía `FORMATOS_IMPRESION`.

### Modified Capabilities
(ninguna -- no cambia el comportamiento de ningún objeto existente)

## Impact

- **Código/formulario afectado:** ninguno existente. No se modifica ningún formulario Low-Code
  (en particular, el ABM "Chequeras WEB", proceso 1073742430, no recibe cambios de controles --
  solo consumirá las dos filas nuevas a través del combo que ya tiene armado).
- **Tools MCP:** ninguna de creación de reporte/webservice a cargo del agente -- el desarrollador
  crea manualmente `imprimirChequePropioConNumero`/`imprimirChequePropioSinNumero` y el webservice
  correspondiente en el IDE JK3. El agente solo usa `query_database`/`extract_ddl`/`search_objects`
  para el análisis de datos y `query_database` para el `ALTER PROCEDURE` (con confirmación) y el
  `INSERT` en `FORMATOS_IMPRESION`.
- **Cambios de BD:**
  - `ALTER PROCEDURE PROC_GET_DATOS_CHEQUE` (DDL) para agregar la columna de salida `USUARIO`
    (alias del usuario que emitió el cheque, hoy ausente pese a que Delphi sí lo imprime).
    `JKMT_DONDE_SE_USA('PROC_GET_DATOS_CHEQUE', NULL, NULL, NULL)` encontró 2 consumidores
    existentes -- reportes `CR_DatosCheques` y `reporteFormatoMexico` -- riesgo **BAJO** (agregar
    columna de salida, no se quita ni renombra nada existente).
  - Alta de 2 filas en `FORMATOS_IMPRESION` (tabla maestra, sin generador propio detectado en su PK
    `COD_FORMATO_IMPRESION`). El script queda escrito en
    `db-scripts/formatos_impresion/pendientes/alta-formatos-cheques-propios.sql` como referencia,
    pero el desarrollador lo aplica manualmente en la base del cliente -- no vía el flujo
    `pendientes/` → `aplicados/` de este repo, que asume ejecución sobre la misma base que ve el
    agente.
  - El `ALTER PROCEDURE` sí siguió el flujo `db-scripts/formatos_impresion/pendientes/` →
    `aplicados/` de este repo (confirmación explícita del desarrollador antes de ejecutarse, ver
    `db-scripts/README.md`), porque se aplicó en esta misma instancia.
- **Dependencias nuevas a declarar:** el webservice sobre `PROC_GET_DATOS_CHEQUE` (que el
  desarrollador crea o ajusta manualmente) deberá quedar linkeado como dependencia de ambos
  reportes nuevos -- gestión manual del desarrollador, no aplica a
  `dependencias/dependencias.json` de ningún formulario de este repo.

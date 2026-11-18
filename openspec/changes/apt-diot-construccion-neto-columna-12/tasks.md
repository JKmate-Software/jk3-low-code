# Tasks

Base destino de todo el change: **tepic-prod** (design.md D3). El script de `pendientes/` lo aplica el agente
por `firebird-clientes` (base `tepic-prod`), con el ok puntual del desarrollador, y pasa a `aplicados/` con
"Base: tepic-prod | Modo: firebird-clientes". Nada se aplica en DESARROLLO.

## 1. Respaldo y aplicación

- [ ] 1.1 Verificar que `PROC_EXPORTAR_DIOT` de tepic-prod sigue con 7445 caracteres
      (`CHAR_LENGTH(RDB$PROCEDURE_SOURCE)`) y con el encabezado "2026-11-17 -
      apt-tarea-6831-diot-comprobante-construccion" (si cambió, regenerar el script desde la versión vigente
      antes de seguir). Extraer su DDL con `extract_ddl` de `jk3-*` o armarlo desde `RDB$PROCEDURE_SOURCE` y
      `RDB$PROCEDURE_PARAMETERS` por `firebird-clientes`, y guardarlo en
      `db-scripts/exportar_diot/rollback/tepic-prod-01-proc_exportar_diot_construccion_col12-rollback.sql`.
      Verificar que su cuerpo coincide con `aplicados/20261118-04-proc_exportar_diot_no_computable.sql`.
- [ ] 1.2 Antes de aplicar, guardar como línea de base la salida de `PROC_EXPORTAR_DIOT(10, 2026, 1)` (todas las
      columnas numéricas por RFC) para comparar en 2.2.
- [ ] 1.3 Aplicar `db-scripts/exportar_diot/pendientes/01-proc_exportar_diot_construccion_col12.sql` y verificar en
      `RDB$PROCEDURE_PARAMETERS` 3 entradas y 54 salidas con los mismos nombres, orden y tipos (spec: "Tipo de la
      columna 38").

## 2. Verificación en la DIOT de octubre de 2026

- [ ] 2.1 `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` con dos factores distintos: MLC890417H47 (10352) con
      `VALOR_TOTAL_ACTOS_16` = 1928264, `P_COL_16` = 0 y `P_COL_38` = 248181.26; SIO020814TB0 (10436) con
      `VALOR_TOTAL_ACTOS_16` = 3644, `P_COL_16` = 0, `P_COL_38` = 583.09 y 22/23/36 en 0 (spec: "Proveedor con
      facturas de construcción en octubre", "Proveedor solo con construcción").
- [ ] 2.2 Comparar contra la línea de base de 1.2: solo cambian `VALOR_TOTAL_ACTOS_16` y `P_COL_16` de esos dos
      proveedores; el resto de las columnas y de los proveedores da igual (spec: "Construcción fuera de las
      columnas del 16%", "Proveedor sin comprobantes marcados").
- [ ] 2.3 Generar la DIOT de octubre desde el exportador genérico `abm/exportador_excel` (webservice
      `PROC_EXPORTAR_DIOT`) en tepic-prod y verificar que el renglón de MLC890417H47 trae 1928264 en la columna 12
      y vacío/0 en la 16. Verificación manual: confirmación del desarrollador con captura o descripción del renglón.

## Testing automatizado (Playwright)

No hay cambios estructurales de formulario ni formulario propio de la DIOT (se exporta con el genérico
`abm/exportador_excel`), así que no hay smoke que correr ni specs nuevos. La verificación funcional es la del
grupo 2.

## Workflow follow-up

- Archivar con `jkmate-archive`. La subida de los SP de DIOT al repositorio de migraciones la hace el
  desarrollador al terminar la excepción DIOT (~2026-12-01).

# Tasks

Base destino: **tepic-prod** (design.md D1). El script de `pendientes/` lo aplica el agente por
`firebird-clientes` (base `tepic-prod`) con el ok puntual del desarrollador, y pasa a `aplicados/` con
"Base: tepic-prod | Modo: firebird-clientes". Nada se aplica en DESARROLLO.

## 1. Estado previo

- [x] 1.1 Verificar que `PROC_EXPORTAR_DIOT_BORRADOR` de tepic-prod sigue con 19105 caracteres
      (`CHAR_LENGTH(RDB$PROCEDURE_SOURCE)`) y encabezado "2026-11-17 -
      apt-tarea-6831-diot-comprobante-construccion", igual a
      `db-scripts/exportar_diot/rollback/tepic-prod-01-proc_exportar_diot_borrador_tipo_iva_omitidos-rollback.sql`.
      Si cambió, regenerar el rollback y `pendientes/01-...` desde la versión vigente antes de seguir.
- [x] 1.2 Guardar la línea base: en `PROC_EXPORTAR_DIOT_BORRADOR(11, 2026)` y `(10, 2026)`, cantidad de filas
      y conteo por `ARTICULO`/`TIPO_IVA` de los renglones con artículo `OMITIR_EN_DIOT = 1` (hoy: nov ND-0004
      y ND-0005 con 'EXENTO', 2 c/u; COMB-0003 85 NULL) y de los no omitidos; y los totales de las columnas
      de `PROC_EXPORTAR_DIOT(11, 2026, 1)` (cantidad de renglones y suma de 8, 12, 22, 23, 36, 50, 51 y 52).
      **2026-11-18, línea base:** borrador nov: 429 filas, 334 con `TIPO_IVA`, 89 omitidos (4 con tipo:
      ND-0004 y ND-0005 'EXENTO'), base 2234740.822, IVA 196693.396, `PORC_IVA` 4416, tasa 0 31869.4, no
      gravado 36989.85. Borrador oct: 1286 filas, 1113 con tipo, 136 omitidos (0 con tipo), base
      5093686.029, IVA 789136.739. DIOT nov: 69 renglones; 12 = 1229319, 16 = 0, 22 = 81661.07,
      23 = 76581.92, 36 = 0, 38 = 38450.44, 48 = 33832, 50 = 944304, 51 = 31869, 52 = 26600.

## 2. Borrador

- [x] 2.1 Aplicar `db-scripts/exportar_diot/pendientes/01-proc_exportar_diot_borrador_tipo_iva_omitidos.sql`
      y verificar en `RDB$PROCEDURE_PARAMETERS` 2 entradas y 39 salidas sin cambios de nombre, orden ni tipo.
- [x] 2.2 Verificar contra la línea base de 1.2 (escenarios de `exportar_diot/articulos-omitidos-diot`):
      misma cantidad de filas en ambos meses; todos los renglones de artículos con `OMITIR_EN_DIOT = 1` con
      `TIPO_IVA` NULL e importes iguales; los no omitidos y las comisiones con el mismo `TIPO_IVA`; y
      `PROC_EXPORTAR_DIOT(11, 2026, 1)` con los mismos totales.
      **2026-11-18:** aplicado en tepic-prod (`aplicados/20261118-05-...`; el primer intento dio timeout de
      conexión y no se había aplicado). 2 entradas / 39 salidas. Nov: 429 filas, 330 con tipo (334 − los 4 de
      ND-0004/ND-0005), 0 omitidos con tipo, base/IVA/`PORC_IVA`/tasa 0/no gravado iguales. Oct: igual a la
      línea base. DIOT nov: 69 renglones y las 10 columnas iguales.
- [x] 2.3 Exportar el borrador de noviembre de 2026 desde `abm/exportador_excel` en tepic-prod y confirmar
      que los renglones de ND-0004/ND-0005 salen con la columna de tipo de IVA vacía. Verificación manual:
      confirmación del desarrollador, con captura o descripción del renglón.
      **2026-11-18:** el desarrollador confirmó que los renglones de ND-0004 y ND-0005 salen con el tipo de
      IVA vacío en el borrador exportado (sin captura).

## Testing automatizado (Playwright)

No hay cambios estructurales de formulario ni formulario propio de la DIOT (se exporta con el genérico
`abm/exportador_excel`): no hay smoke ni specs nuevos. La verificación funcional es la del grupo 2.

## Workflow follow-up

- Archivar con `jkmate-archive`. La subida de los SP de DIOT al repositorio de migraciones la hace el
  desarrollador al terminar la excepción DIOT.

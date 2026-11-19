# Tasks

Base destino de todo el change: **tepic-prod** (design.md D1). Los scripts de `pendientes/` los aplica el
agente por `firebird-clientes` (base `tepic-prod`), con el ok puntual del desarrollador para cada grupo, y
pasan a `aplicados/` con "Base: tepic-prod | Modo: firebird-clientes". El script de `otras-bases/` lo corre
el desarrollador a mano en IBExpert/isql. Nada se aplica en DESARROLLO. Todas las rutas son relativas a
`db-scripts/exportar_diot/`.

## 1. Configuración de IVA de los conceptos

- [x] 1.1 Relevar de nuevo en tepic-prod `CONDICION_IMPUESTO_VENTA` y `ARTICULOS_TIPOS_ALICUOTAS` de
      `CPRO-0002`, `CPRO-0003` y `CPRO-0004`, y confirmar que coinciden con
      `rollback/tepic-prod-01-articulos_cpro_excel-rollback.sql`. Si no coinciden, actualizar el rollback.
      Si `CPRO-0004` cambió otra vez, consultar al desarrollador antes de seguir (design.md, Risks).
- [x] 1.2 Aplicar `pendientes/01-articulos_cpro_excel.sql` y verificar con un `SELECT`: los tres en
      'Gravado', cada uno con una única fila. `CPRO-0002` tiene que quedar con (55, 102, 102, 1), y
      `CPRO-0003` y `CPRO-0004` con (1, 77, 77, 1). `CPRO-0001`, `CPRO-0009` y `CPRO-0012` no cambian
      (1, 77).

## 2. Cambio de tipo

- [x] 2.1 Confirmar que los 110 códigos de `pendientes/02-tipo_comprobante_construccion_excel.sql` siguen
      sin anular y con su tipo original: 11 en 10432 y 99 en 10700. Confirmar también que no tienen filas
      en `DET_COMPROBANTES_PROV_ALICUOTAS`.
- [x] 2.2 Aplicar `pendientes/02-tipo_comprobante_construccion_excel.sql`. El primer `UPDATE` tiene que
      afectar 11 filas y el segundo 99. Verificar que el tipo 10941 queda con 119 comprobantes (los 9 de
      antes más 110) y que los 118 de la planilla tienen tipo 10941. Los comprobantes de otros proveedores
      con el mismo número tienen que conservar su tipo (9570, 12139, 14695, 15494, 15585, 16900, 19089 y
      22984).
- [x] 2.3 Aplicar `pendientes/03-concepto_1bda3bd_supervision.sql` (design.md D7): el renglón de
      0-0000-1BDA3BD (10187) pasa de `CPRO-0004` a `CPRO-0009`. Verificar que queda con `CPRO-0009`, con
      NETO 18850, IVA 3016, la misma fila de alícuota 77 y el asiento 582068 sin cambios (cuenta 4244).

## 3. Discriminación del IVA (a mano, `otras-bases/tepic-prod-correccion-construccion-excel.sql`)

- [x] 3.1 Confirmar que `TMP_CORREGIR_IVA_CONSTRUCCION` sigue en tepic-prod con 6027 caracteres
      (`CHAR_LENGTH(RDB$PROCEDURE_SOURCE)`). Si no existe o cambió, frenar: hay que recrearlo desde el paso
      3 de `otras-bases/tepic-prod-tmp-corregir-iva-construccion.sql`.
- [x] 3.2 El desarrollador corre el paso 1: tienen que salir exactamente 110 renglones, de los 110 códigos,
      107 con '1:77' y 3 (`CPRO-0002`) con '55:102'. Después corre el paso 2 y guarda la salida en
      `rollback/tepic-prod-tmp-iva-construccion-excel-<AAAAMMDD>-rollback.sql` (330 sentencias, con
      encabezado y `COMMIT;`). El agente verifica que el archivo existe y tiene 110 `DELETE` y 220 `UPDATE`
      antes del paso 3.
- [x] 3.3 El desarrollador corre el paso 3. Tiene que dar `RESULTADO` 1, `RENGLONES` 110, `COMPROBANTES`
      110, `IMPORTE_IVA` 3177592.27 y `RENGLONES_EXCLUIDOS` 0. Después corre el paso 4: 4a con los totales
      por concepto del script, 4b sin filas y 4c sin renglones. Recién ahí hace el `COMMIT`.
- [x] 3.4 Después del `COMMIT`, el agente verifica en tepic-prod los escenarios del spec:
      - 0-0000-00002401 (10352): 208644.94 / 33383.19 con alícuota 77.
      - 0-0000-00000111 (11422): 97500 / 0 con alícuota 102.
      - 0-0000-00041428 (10712): 40344.83 / 6455.17.
      - 0-0000-9FA08BE1: 28000.00 / 4480.00.
      - 0-0000-72A3AE20: 9425.00 / 1508.00.
      - Los 8 ya corregidos siguen igual.
      Verificar también que `TOTAL` de los 110 no cambió: suma 23241543.44.

## 4. Verificación en la DIOT

- [x] 4.1 `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` en tepic-prod: el 10352 tiene que seguir con
      `P_COL_38` = 248181.26, porque los comprobantes de octubre ya estaban corregidos. Correr
      `PROC_EXPORTAR_DIOT(9, 2026, <factor>)` y verificar que los proveedores 10352, 10155, 10712, 11422,
      10436 y 13615 informan en `P_COL_38` el IVA de sus facturas del tipo 10941 pagadas en septiembre, y
      que ya no lo suman en `P_COL_50`. Anotar los importes.
- [x] 4.2 Verificación manual: el desarrollador genera la DIOT de septiembre desde el exportador genérico
      `abm/exportador_excel` (webservice `PROC_EXPORTAR_DIOT`) en tepic-prod y confirma que sale sin error y
      que la columna 38 coincide con 4.1 (captura o descripción del renglón).

## Testing automatizado (Playwright)

No hay cambios estructurales de formulario ni formulario propio de la DIOT (se exporta con el genérico
`abm/exportador_excel`), así que no hay smoke que correr ni specs nuevos. La verificación funcional es la de
los grupos 3 y 4.

## Workflow follow-up

- Informar al cliente que las DIOT de enero a octubre de 2026 de estos proveedores cambian, por si alguna
  ya se presentó.
- Hallazgos fuera de alcance, para el desarrollador:
  - El tipo 10941 tiene hoy el asiento modelo 71 y no el 88 con el que se creó.
- El desarrollador borra `TMP_CORREGIR_IVA_CONSTRUCCION` al terminar la excepción DIOT (~2026-12-01).
- Archivar con `jkmate-archive`.

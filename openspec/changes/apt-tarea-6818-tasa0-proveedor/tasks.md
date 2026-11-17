# Tasks

Script único: `db-scripts/exportar_diot/otras-bases/tepic-prod-tmp-corregir-tasa0-proveedor.sql`.
Base destino: **tepic-prod, a mano por el desarrollador** (design.md D7). Nada de este change se aplica
en DESARROLLO ni pasa por `pendientes/` → `aplicados/`. Los pasos que contienen `UPDATE`/`DELETE`
como texto (paso 2) no pasan el filtro de `firebird-clientes`: se corren en IBExpert/isql.

## 1. Validación previa (proveedor 10258)

- [ ] 1.1 Correr el paso 1a del script en tepic-prod para el 10258 desde el 2026-10-01 y verificar que
      coincide con el conteo del 2026-11-16 (185 renglones en 92 comprobantes; 10 artículos 'Exento' +
      CAFE-1030 'No gravado'; importe 38185; ningún renglón `EXCLUIDO`). Si difiere, revisarlo antes de
      seguir.
- [ ] 1.2 Correr el paso 1b y confirmar con el desarrollador/contadora que los 11 artículos son tasa 0%
      (no exentos reales). Hoy solo afecta a CAFE-0898 del proveedor 10642 (3 renglones del 2026-09-26,
      fuera del rango).

## 2. Respaldo (rollback) del proveedor 10258

- [ ] 2.1 Inmediatamente antes de la corrección, correr el paso 2 en tepic-prod y guardar la columna
      `SQL_TXT`, en orden, en `db-scripts/exportar_diot/rollback/tepic-prod-tmp-tasa0-prov-10258-rollback.sql`,
      con encabezado (change, proveedor, fecha, base) y `COMMIT;` al final. Verificar que trae 1
      `DELETE` de alícuotas, 185 `UPDATE` de renglones, 92 de cabeceras y 11 de artículos, y ningún
      `DELETE` de `PROVEEDORES_TIPOS_ALICUOTAS` (el 10258 ya tiene el tipo 55).

## 3. Corrección del proveedor 10258

- [ ] 3.1 Crear el SP en tepic-prod (paso 3 del script) y verificar que existe con
      `SELECT 1 FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'TMP_CORREGIR_TASA0_PROVEEDOR'`.
- [ ] 3.2 Ejecutar el paso 4 para el 10258 desde el 2026-10-01 y verificar la salida: `RESULTADO` 1,
      `ARTICULOS` 11, `RENGLONES` 185, `COMPROBANTES` 92, `IMPORTE` 38185, `RENGLONES_EXCLUIDOS` 0 y
      `PROVEEDOR_ASOCIADO` 0.
- [ ] 3.3 Correr el paso 5 antes del `COMMIT` y verificar: 5a = 185 filas; 5b sin filas; 5c, los 11
      artículos en 'Gravado' con una sola fila (55/102/102/1); 5d, el 10258 sin cambios (tipo 1
      `LIQUIDA` 1, tipo 55 `LIQUIDA` 0). Si todo cierra, `COMMIT`; si no, `ROLLBACK` y revisar.
- [ ] 3.4 Reejecutar el paso 4 (después del `COMMIT`) y verificar que devuelve `RENGLONES` 0 y
      `ARTICULOS` 0 (idempotencia).
- [ ] 3.5 Generar el borrador DIOT de octubre de 2026 en tepic-prod (`PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)`)
      y verificar que los renglones del 10258 de esos artículos traen `IMPORTE_TASA_0` > 0. En
      `PROC_EXPORTAR_DIOT(10, 2026, <factor>)`, el 10258 debe tener esos importes en la columna 51 y
      no en la 50.

## 4. Otros proveedores y cierre

- [ ] 4.1 Por cada proveedor adicional que indique el desarrollador, repetir 1.1, 1.2, 2.1 (rollback
      `tepic-prod-tmp-tasa0-prov-<cod>-rollback.sql`), 3.2 y 3.3 con su código y fecha desde. Verificar
      con la salida del SP y el paso 5 de cada uno.
- [ ] 4.2 Al terminar, borrar el SP (paso 6, `DROP PROCEDURE TMP_CORREGIR_TASA0_PROVEEDOR`) y verificar
      que la consulta de 3.1 no devuelve filas.

## Testing automatizado (Playwright)

No aplica: el change no toca ningún formulario. `exportar_diot` sigue cubierto por el smoke genérico
(`npm test -- -g "exportar_diot"`), sin cambios.

## Workflow follow-up

- Archivar con `jkmate-archive` cuando se terminen los proveedores y se borre el SP.

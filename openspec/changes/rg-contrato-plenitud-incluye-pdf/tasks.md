## 1. Respaldo y línea base (plenitud-test)

- [x] 1.1 Extraer el SP vigente de `plenitud-test` a
  `db-scripts/generacion_servicios_sociales/rollback/proc-get-contrato-ventasstmp-incluye-pdf-plenitud-rollback.sql`
  (hecho al proponer, 2026-11-04: mismo contenido sin espacios y mismas 278 líneas que `RDB$PROCEDURE_SOURCE`).
- [ ] 1.2 Justo antes de aplicar, re-extraer `PROC_GET_CONTRATO_VENTASSTMP` de `plenitud-test` con
  `firebird-clientes` y comparar con el respaldo (largo sin espacios = 8737). Si difiere, regenerar respaldo y
  pendiente sobre la versión nueva antes de seguir. Guardar además la salida actual del SP para 727779, 610042 y
  727784 (todas las columnas salvo `DETALLE_POLIZA`) como línea base para 3.2.

## 2. Corrección del SP (base Plenitud)

- [ ] 2.1 Aplicar
  `db-scripts/generacion_servicios_sociales/pendientes/proc-get-contrato-ventasstmp-incluye-pdf-plenitud.sql` en
  `plenitud-test`. Lo corre el **desarrollador a mano** (base de cliente: el agente no lo ejecuta; `jkmate-apply`
  muestra el script y pide su confirmación). Verificar que compila sin error y que
  `RDB$PROCEDURE_SOURCE` contiene `ABREVIATURA CONTAINING 'PDF'`.

## 3. Verificación de datos (firebird-clientes, solo lectura)

- [ ] 3.1 `SELECT INCLUYE_PDF FROM PROC_GET_CONTRATO_VENTASSTMP(n)` en `plenitud-test`: 727779 (PDF como plan
  principal, plan 204) → `'X'`; 610042 (PDF como adicional, plan 94) → `'X'`; 727784 (plan 99, sin PDF) → `NULL`.
- [ ] 3.2 Para las mismas tres solicitudes, todas las demás columnas coinciden con la línea base de 1.2.

## 4. Testing

- [ ] 4.1 Testing automatizado (Playwright): `generacion_servicios_sociales` (111161007) ya está en
  `playwright/formularios.json`; el smoke genérico lo cubre (`npm test -- -g "generacion_servicios_sociales"`).
  No hay cambios estructurales ni spec nuevo; el smoke no valida el contrato impreso.
- [ ] 4.2 Verificación manual en Plenitud test (desarrollador, con captura): en Generación de Servicios Sociales,
  abrir la solicitud 727779 → "Generar PDF" (`btnGenerarPdf`) → el contrato muestra la X en "Incluye PDF". Repetir
  con 727784 y confirmar que no aparece.

## 5. Producción Plenitud

- [ ] 5.1 Tras 3 y 4 OK, el desarrollador aplica el mismo script en la base de producción de Plenitud (re-extrayendo
  antes el SP como en 1.2 contra esa base) y confirma con la solicitud del ticket o una equivalente.

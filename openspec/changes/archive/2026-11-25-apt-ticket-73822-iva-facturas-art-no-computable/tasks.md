# Tasks

Base: **tepic-prod** (`firebird-clientes`, `base: "tepic-prod"`), excepción DIOT vigente hasta ~2026-12-01.
Script: `db-scripts/exportar_diot/otras-bases/tepic-prod-tmp-corregir-iva-facturas-art-no-computable.sql`
(fuera de `pendientes/`, design D9). Cada aplicación en tepic-prod necesita el ok puntual del
desarrollador.

## 1. Respaldo del SP vigente

- [x] 1.1 Extraer el fuente actual de `TMP_CORREGIR_IVA_FACTURAS_ART` en tepic-prod (`SELECT RDB$PROCEDURE_SOURCE` y parámetros por `firebird-clientes`) y guardarlo como `CREATE OR ALTER` ejecutable en `db-scripts/exportar_diot/rollback/tepic-prod-tmp-corregir-iva-facturas-art-sp-20261124-rollback.sql`. Se verifica comparando el cuerpo del archivo contra el paso 3 de `otras-bases/tepic-prod-tmp-corregir-iva-facturas-art.sql` (versión 2026-11-17).

## 2. SP con el bloque C

- [x] 2.1 Revisar el paso 3 del script contra design D1–D8 (alcance por tipo en A, B y excluidos; destino D2; alineado D3; rearmado D4; chequeo de cuenta D5; proveedor D6; cabecera D7; sin `WHEN ANY DO`).
- [x] 2.2 Con ok del desarrollador, aplicar el paso 3 en tepic-prod. Se verifica con `SELECT RDB$PROCEDURE_SOURCE` (contiene 'bloque C') y con `RDB$PROCEDURE_PARAMETERS`, que debe incluir `RENGLONES_NO_COMPUTABLE`, `IMPORTE_NO_COMPUTABLE` y `RENGLONES_EXCL_CUENTA`.

## 3. Corrida desde 2026-10-01

- [x] 3.1 Correr el paso 1 (conteo del bloque C) y los pasos 1 de A/B del script original con el filtro `IVA_NO_COMPUTABLE = 0`. Se verifica que el resultado cierre con el conteo de referencia o que las diferencias se expliquen. Referencia del 2026-11-24: 13 CORRIGE_G16, 4 CORRIGE_NG, 0 EXCL_CUENTA. Mostrar el detalle por renglón al desarrollador.
- [x] 3.2 Armar el respaldo de datos (paso 2) con `SELECT` de los valores previos y guardarlo en `db-scripts/exportar_diot/rollback/tepic-prod-tmp-iva-facturas-art-<AAAAMMDD>-rollback.sql`. Se verifica que tenga una línea por renglón, cabecera, fila de IVA borrada y proveedor a asociar.
- [x] 3.3 Con ok del desarrollador, ejecutar el paso 4. Se verifica que `RENGLONES_NO_COMPUTABLE` y `RENGLONES_EXCL_CUENTA` coincidan con el conteo de 3.1.
- [x] 3.4 Verificar con los pasos 5a–5e:
  - no quedan CORRIGE_*;
  - IVA del renglón = importe de su fila;
  - cabeceras = suma del detalle;
  - TOTAL sin cambios contra el respaldo;
  - una segunda corrida da 0.
- [x] 3.5 Confirmar que el asiento no cambió en un comprobante corregido de cada tipo (10731 y 10940): comparar `DET_ASIENTOS_MODULOS` del asiento contra la suma de `T` por `COD_CUENTA_COMPRA` después de la corrida.
- [x] 3.6 Correr `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` y `(11, 2026)` y revisar con el desarrollador los renglones corregidos. Los de 16% deben salir con IVA 16% y las filas 77 con `COD_CUENTA_TRASLADO_IVA_1` completo. Los de no gravado no deben tener IVA.

## 4. Documentación del script

- [x] 4.1 En el encabezado de `otras-bases/tepic-prod-tmp-corregir-iva-facturas-art.sql`, anotar que el paso 3 quedó reemplazado por `tepic-prod-tmp-corregir-iva-facturas-art-no-computable.sql` y que sus pasos 1–2 aplican solo a tipos con IVA computable. Registrar la corrida de 3.3 (renglones, importe, rollback) en el encabezado del script nuevo.

## 5. Validación contra la planilla de la contadora

- [x] 5.1 Leer `workspace/Diot/Correcion Articulos No Deducibles.xlsx` (hoja COME-004) con openpyxl y volcar las filas a un CSV en el scratchpad. Se verifica que haya 69 comprobantes sin la fila TOTALES y que se marquen A CONFIRMAR las filas que no cierran consigo mismas (design D11).
- [x] 5.2 Consultar en tepic-prod (`SELECT` por `firebird-clientes`, `IN (...)` con los 69 códigos) tipo, anulado, cabecera, renglones con artículo e importes, filas de alícuota y asiento. Se verifica que vuelvan los 69 o que los faltantes queden como INEXISTENTE.
- [x] 5.3 Comparar con tolerancia ±0.05 y clasificar según D11. Dejar el informe en `docs/explorations/ticket-73822-validacion-planilla-no-deducibles.md` con el resumen por clasificación y el detalle por comprobante con diferencias (planilla vs tepic-prod).
- [x] 5.4 Revisar el informe con el desarrollador y confirmar qué comprobantes se corrigen (D12).
- [x] 5.5 Escribir `db-scripts/exportar_diot/otras-bases/tepic-prod-correccion-planilla-no-deducibles.sql` (una sentencia por renglón, cabecera y fila de alícuota) y su respaldo `rollback/tepic-prod-correccion-planilla-no-deducibles-<AAAAMMDD>-rollback.sql` armado con `SELECT` de los valores previos.
- [x] 5.6 Con ok del desarrollador, aplicar el script en tepic-prod, una sentencia por `execute-query`, parando al primer error.
- [x] 5.7 Volver a correr 5.2–5.3: los corregidos quedan OK, el `TOTAL` sin cambios contra el respaldo y el asiento cerrando por cuenta (criterio D5). Actualizar el informe con el resultado final.

## Testing

- **Testing automatizado (Playwright)**: no aplica. El cambio es un SP descartable sin formulario.
- **Verificación manual**: 3.6 (revisión del borrador DIOT con el desarrollador o la contadora).

## Workflow follow-up

- Al vencer la excepción de tepic-prod (~2026-12-01), o cuando ya no haga falta, borrar el SP con el paso 6.
- No se sube al repositorio de migraciones: es un objeto `TMP_` solo de tepic-prod.

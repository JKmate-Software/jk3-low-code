# Tasks

Base de trabajo: **tepic-prod** (firebird-clientes, base `tepic-prod`), dentro de la excepción acordada
hasta ~2026-12-01 para `PROC_LIST_RECUPERO_IVA`. `jkmate-apply` pide la confirmación del desarrollador
antes de aplicar el script. `registrar-aplicado.ps1` solo admite DESARROLLO: para tepic-prod el registro
en `aplicados/` se hace a mano, con el encabezado `Base: tepic-prod | Modo: firebird-clientes`. Evitar
`WHERE EXISTS` correlacionados en tepic-prod. `PROC_LIST_RECUPERO_IVA` de un mes tarda más de 2 minutos.

## 1. Respaldo y aplicación del SP

- [ ] 1.1 Verificar que `PROC_LIST_RECUPERO_IVA` en tepic-prod sigue en la versión de partida:
  `SELECT CHAR_LENGTH(RDB$PROCEDURE_SOURCE) FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_LIST_RECUPERO_IVA'`
  devuelve 24298. Si no coincide, parar y rehacer el script sobre la versión vigente.
- [ ] 1.2 Antes de aplicar, anotar la línea base de septiembre de 2026:
  `SELECT TIPO, COUNT(*), SUM(TOTAL), SUM(PLAZO_MESES) FROM PROC_LIST_RECUPERO_IVA('2026-09-01', '2026-09-30') GROUP BY TIPO`.
- [ ] 1.3 Extraer el estado actual a
  `db-scripts/PROC_LIST_RECUPERO_IVA/rollback/20261123-tepic-prod-03-proc-list-recupero-iva-plazo-meses-credito-rollback.sql`
  (`CREATE OR ALTER` completo, con la fuente de `RDB$PROCEDURE_SOURCE` y la firma). Verificar que el
  cuerpo mide 24298 caracteres.
- [ ] 1.4 Aplicar `db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/03-proc-list-recupero-iva-plazo-meses-credito.sql`
  (con el parámetro `change`) y verificar `RDB$VALID_BLR = 1`.
- [ ] 1.5 Verificar los escenarios de `plazo-meses-recupero-iva` en filas `CREDITOS`/`PUNITORIOS`: crédito
  142301 (contrato 124848) → `PLAZO_MESES = 12`; 148007 (134064) → 46; 139881 (124983) → 0; contrato
  134523 (contado) → 0.
- [ ] 1.6 Correr de nuevo la consulta de 1.2 y comprobar que la cantidad de filas y `SUM(TOTAL)` por
  `TIPO` no cambian, y que solo cambia `SUM(PLAZO_MESES)` en `CREDITOS`/`PUNITORIOS`. Pasar el script a
  `aplicados/20261123-03-proc-list-recupero-iva-plazo-meses-credito.sql`, con el encabezado de
  trazabilidad y los números verificados.

## 2. Consulta de control para IT

- [ ] 2.1 Revisar `docs/auditorias/creditos-migrados-sin-condicion-venta.md` y correr su consulta en
  tepic-prod. Verificar los escenarios de `control-creditos-migrados-sin-condicion`: 1.581 filas (una
  por crédito), está 139881, no está 142301, y 139401 trae `CANT_CUOTAS = 172` con vencimientos del
  31/07/2025 al 17/03/2029. Si el total cambió, actualizar la sección "Resultado" del documento.
- [ ] 2.2 Entregarle al desarrollador la consulta (y, si la pide, el resultado exportado) para que se la
  pase al personal de IT del cliente. El desarrollador confirma la entrega.

## 3. Verificación manual

- [ ] 3.1 El usuario de contabilidad corre el panel 914 del exportador para un mes con contratos
  migrados (ej. septiembre de 2026) y confirma que los contratos 124848 y 129132 muestran
  `PLAZO_MESES = 12`. Los contratos de contado siguen en 0. El desarrollador lo confirma con captura o
  con la descripción de lo que vio.

## Testing automatizado (Playwright)

No aplica: el change no toca ningún formulario de `JK3-ADA/Forms/`. El reporte sale del panel 914 del
exportador, que no está en `playwright/formularios.json`.

## Workflow follow-up

- Mensaje al usuario: el 0 de contado es correcto. Los migrados con condición en el crédito ya muestran
  el plazo. Los demás aparecen en la lista que configura IT.
- Al cerrar la excepción de tepic-prod, el desarrollador sube `PROC_LIST_RECUPERO_IVA` al repositorio de
  migraciones.
- Archivar con `jkmate-archive`.

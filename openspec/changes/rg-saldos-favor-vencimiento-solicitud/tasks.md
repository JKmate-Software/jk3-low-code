## 1. Preparar los scripts de base de datos

- [ ] 1.1 Extraer el estado actual de `PROC_SALDOS_FAVOR` en DESARROLLO con `extract_ddl` (`jk3-DESARROLLO`)
  a `db-scripts/saldos_favor_clientes/rollback/rg-saldos-favor-vencimiento-solicitud-rollback.sql`
  (`CREATE OR ALTER` completo con `SET TERM`). Verificar que su `RETURNS` tiene 21 campos y no incluye
  `VENCIMIENTO`.
- [ ] 1.2 Revisar `db-scripts/saldos_favor_clientes/pendientes/rg-saldos-favor-vencimiento-solicitud.sql`
  contra el rollback de 1.1: comparando campo por campo, `RETURNS` debe tener 22 campos (los 21 actuales
  más `VENCIMIENTO VARCHAR(200)` justo después de `ESTADO_CLIENTE`), y el cuerpo debe diferir solo en el
  bloque `VENCIMIENTO` antes del `SUSPEND` (design.md, Decisión 2).
- [ ] 1.3 Antes de aplicar, medir en DESARROLLO la línea de base de `PROC_SALDOS_FAVOR` para
  01/01/2021-31/12/2025 y para 18/10/2024-23/10/2024: cantidad de filas y sumas de `MONTO` y `SALDO`.
  Anotarlas en esta tarea.
  - Pre-chequeo de la consulta de la Decisión 2 ya hecho (2026-11-05, solo lectura): cliente 470589 en
    DESARROLLO → `prueba 1`; cliente 4965966 en `plenitud-test` → `Vencimiento 1 - Vencimiento 2`.

## 2. Aplicar el script (requiere confirmación del desarrollador)

- [ ] 2.1 Con el ok explícito del desarrollador (flujo de `jkmate-apply`), aplicar el script en DESARROLLO y
  moverlo a `db-scripts/saldos_favor_clientes/aplicados/AAAAMMDD-rg-saldos-favor-vencimiento-solicitud.sql`
  con encabezado de trazabilidad. Verificar que no queda en `pendientes/` y que `extract_ddl` devuelve
  `VENCIMIENTO` en `RETURNS`.

## 3. Verificación funcional (SQL)

- [ ] 3.1 DESARROLLO: `SELECT COD_CLIENTE, ESTADO_CLIENTE, VENCIMIENTO FROM PROC_SALDOS_FAVOR('2024-10-18','2024-10-23')`
  → las filas del cliente 470589 (2 solicitudes activas, mismo tipo) tienen `VENCIMIENTO` = `prueba 1`,
  una fila por saldo (sin duplicar). Las filas de clientes sin solicitudes activas, o con solicitudes
  activas sin tipo, tienen `VENCIMIENTO` nulo. Anotar el resultado.
- [ ] 3.2 Regresión en DESARROLLO: los dos rangos de 1.3 tienen la misma cantidad de filas y las mismas sumas
  de `MONTO` y `SALDO` que la línea de base.
- [ ] 3.3 `plenitud-test` (solo lectura, `firebird-clientes`): para los 595 clientes con saldo abierto,
  calcular `VENCIMIENTO` con la consulta de la Decisión 2 y confirmar: 7 clientes con dos tipos, todos
  `Vencimiento 1 - Vencimiento 2` (4965966, 5115931, 5123915, 5269421, 5285571, 6652248, 7158007); vacío
  para los clientes sin solicitudes activas; ningún valor con espacios de relleno ni truncado a 200.

## 4. Testing automatizado (Playwright)

- [ ] 4.1 Extender `playwright/specs/saldos_favor_clientes.spec.js` (formulario `abm/saldos_favor_clientes`,
  ya en `playwright/formularios.json`): en el caso del Excel, exportar 18/10/2024-23/10/2024 y verificar
  que (a) existe la columna `VENCIMIENTO` inmediatamente después de `ESTADO_CLIENTE`; (b) las filas del
  cliente 470589 tienen `prueba 1`; (c) la cantidad de filas coincide con 3.1; (d) siguen sin aparecer
  `MOTIVO_USO`, `RECEPTOR`, `EQUIPO_VENTA`, `EXPEDIENTE`, `TIPO_COMPROBANTE`. El caso de `btnConsultar`
  sigue verificando que `grillaSaldos` no suma columnas.
- [ ] 4.2 Correr solo ese spec con el toolchain externo (`playwright/README.md`, sin `npm install` en el
  repo): `npm test -- -g "saldos_favor_clientes"`. Confirmar que pasan los dos casos.

## 5. Verificación manual

- [ ] 5.1 Una vez publicado en Plenitud testing, exportar un rango que incluya un saldo de alguno de los
  clientes de 3.3 y confirmar que la columna `VENCIMIENTO` muestra `Vencimiento 1 - Vencimiento 2` en una
  sola fila y aparece a la derecha de `ESTADO_CLIENTE`. Requiere confirmación del desarrollador con
  captura o descripción explícita (DESARROLLO no tiene clientes con tipos distintos).

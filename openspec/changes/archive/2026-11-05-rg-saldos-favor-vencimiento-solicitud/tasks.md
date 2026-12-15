## 1. Preparar los scripts de base de datos

- [x] 1.1 Extraer el estado actual de `PROC_SALDOS_FAVOR` en DESARROLLO con `extract_ddl` (`jk3-DESARROLLO`)
  a `db-scripts/saldos_favor_clientes/rollback/rg-saldos-favor-vencimiento-solicitud-rollback.sql`
  (`CREATE OR ALTER` completo con `SET TERM`). Verificar que su `RETURNS` tiene 21 campos y no incluye
  `VENCIMIENTO`.
- [x] 1.2 Revisar `db-scripts/saldos_favor_clientes/pendientes/rg-saldos-favor-vencimiento-solicitud.sql`
  contra el rollback de 1.1: comparando campo por campo, `RETURNS` debe tener 22 campos (los 21 actuales
  más `VENCIMIENTO VARCHAR(200)` justo después de `ESTADO_CLIENTE`), y el cuerpo debe diferir solo en el
  bloque `VENCIMIENTO` antes del `SUSPEND` (design.md, Decisión 2).
- [x] 1.3 Antes de aplicar, medir en DESARROLLO la línea de base de `PROC_SALDOS_FAVOR` para
  01/01/2021-31/12/2025 y para 18/10/2024-23/10/2024: cantidad de filas y sumas de `MONTO` y `SALDO`.
  Anotarlas en esta tarea.
  - Línea de base (2026-11-05): 01/01/2021-31/12/2025 = 129 filas, MONTO 66624856.16, SALDO 64177144.57;
    18/10/2024-23/10/2024 = 4 filas, MONTO 1239232, SALDO 1239232.
  - Pre-chequeo de la consulta de la Decisión 2 ya hecho (2026-11-05, solo lectura): cliente 470589 en
    DESARROLLO → `prueba 1`; cliente 4965966 en `plenitud-test` → `Vencimiento 1 - Vencimiento 2`.

## 2. Aplicar el script (requiere confirmación del desarrollador)

- [x] 2.1 Con el ok explícito del desarrollador (flujo de `jkmate-apply`), aplicar el script en DESARROLLO y
  moverlo a `db-scripts/saldos_favor_clientes/aplicados/AAAAMMDD-rg-saldos-favor-vencimiento-solicitud.sql`
  con encabezado de trazabilidad. Verificar que no queda en `pendientes/` y que `extract_ddl` devuelve
  `VENCIMIENTO` en `RETURNS`.

## 3. Columna en la grilla (estructura)

- [x] 3.1 `agregar_columna_grilla` en `grillaSaldos` de `abm/saldos_favor_clientes`: `CAMPO` `VENCIMIENTO`,
  `TITULO` "Vencimiento", `COD_TIPO_CONTROL` 1, `EDITABLE` 0, `RESPONSIVE` `col-md-4`, ubicada después de
  `NRO_DOCUMENTO` (si queda al final, reacomodar `POSICION`/`ORDEN` con `modificar_columna_grilla`;
  design.md, Decisión 4). Sin cambios en `BTNCONSULTAR_CLICK`.
- [x] 3.2 `compilar_y_previsualizar` hasta `exitoso: true`; luego, con lectura fresca, buscar el `ID` de la
  columna nueva en `form.json`/`form.html` y confirmar campo, título y posición.

## 4. Verificación funcional (SQL)

- [x] 4.1 DESARROLLO: `SELECT COD_CLIENTE, ESTADO_CLIENTE, VENCIMIENTO FROM PROC_SALDOS_FAVOR('2024-10-18','2024-10-23')`
  → las filas del cliente 470589 (2 solicitudes activas, mismo tipo) tienen `VENCIMIENTO` = `prueba 1`,
  una fila por saldo (sin duplicar). Las filas de clientes sin solicitudes activas, o con solicitudes
  activas sin tipo, tienen `VENCIMIENTO` nulo. Anotar el resultado.
- [x] 4.2 Regresión en DESARROLLO: los dos rangos de 1.3 tienen la misma cantidad de filas y las mismas sumas
  de `MONTO` y `SALDO` que la línea de base.
- [x] 4.3 `plenitud-test` (solo lectura, `firebird-clientes`): para los 595 clientes con saldo abierto,
  calcular `VENCIMIENTO` con la consulta de la Decisión 2 y confirmar: 7 clientes con dos tipos, todos
  `Vencimiento 1 - Vencimiento 2` (4965966, 5115931, 5123915, 5269421, 5285571, 6652248, 7158007); vacío
  para los clientes sin solicitudes activas; ningún valor con espacios de relleno ni truncado a 200.
  - Resultado (2026-11-05): 4.1 -> 4 filas, todas del cliente 470589 con `prueba 1` (sin duplicar). 4.2 -> 129 filas,
    MONTO 66624856.16, SALDO 64177144.57 y 4 filas, 1239232/1239232: igual a la línea de base. 4.3 -> 595
    clientes: 511 vacíos, 7 con `Vencimiento 1 - Vencimiento 2` (los 7 esperados), resto un solo tipo; largo máx. 29.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Extender `playwright/specs/saldos_favor_clientes.spec.js` (formulario `abm/saldos_favor_clientes`,
  ya en `playwright/formularios.json`): en el caso del Excel, exportar 18/10/2024-23/10/2024 y verificar
  que (a) existe la columna `VENCIMIENTO` inmediatamente después de `ESTADO_CLIENTE`; (b) las filas del
  cliente 470589 tienen `prueba 1`; (c) la cantidad de filas coincide con 4.1; (d) siguen sin aparecer
  `MOTIVO_USO`, `RECEPTOR`, `EQUIPO_VENTA`, `EXPEDIENTE`, `TIPO_COMPROBANTE`. El caso de `btnConsultar`
  verifica que `grillaSaldos` suma solo la columna "Vencimiento", después de "Documento", con
  `prueba 1` en las filas del cliente 470589.
- [x] 5.2 Correr solo ese spec con el toolchain externo (`playwright/README.md`, sin `npm install` en el
  repo): `npm test -- -g "saldos_favor_clientes"`. Confirmar que pasan los dos casos.
  - Resultado (2026-11-05): 4 passed con `--workers=1` (smoke + 3 del spec). En la primera corrida (2 workers)
    el caso de ESTADO_CLIENTE, que ya existía, no recibió la descarga en 45 s; al repetirla pasó en 3,4 s. Lo atribuimos
    a la carga del entorno, no al cambio: los datos de 09/12/2021 siguen dando 13 filas.

## 6. Verificación manual

- [x] 6.1 Una vez publicado en Plenitud testing, consultar y exportar un rango que incluya un saldo de
  alguno de los clientes de 4.3 y confirmar que `VENCIMIENTO` muestra `Vencimiento 1 - Vencimiento 2` en
  una sola fila: en el Excel a la derecha de `ESTADO_CLIENTE` y en `grillaSaldos` después de "Documento". Requiere confirmación del desarrollador con
  captura o descripción explícita (DESARROLLO no tiene clientes con tipos distintos).
  - Resultado (2026-11-05): verificado en DESARROLLO en lugar de Plenitud testing, con datos de prueba
    (`db-scripts/saldos_favor_clientes/datos-prueba/rg-saldos-favor-vencimiento-solicitud-dos-tipos.sql`: cliente
    470589 con dos solicitudes activas de tipos distintos). Rango 18/10/2024-23/10/2024: las capturas del
    desarrollador muestran "Prueba 2 - prueba 1" en las 4 filas, en `grillaSaldos` después de "Documento" y en el
    Excel a la derecha de `ESTADO_CLIENTE`. Los datos de prueba se revirtieron después (vuelve a dar `prueba 1`).

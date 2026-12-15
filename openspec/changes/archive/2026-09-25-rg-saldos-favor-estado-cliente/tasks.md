## 1. Preparar el script de base de datos

- [x] 1.1 Validar el criterio en la base destino: consultar
  `SELECT COD_ESTADO_DEUDA, ESTADO, ACTIVA FROM ESTADOS_DEUDAS` y confirmar con el desarrollador que
  los estados "Activa" tienen `ACTIVA = 1` y "Retirada" `ACTIVA = 0` (design.md, Riesgos). Si no
  coincide, frenar y revisar la Decisión 2 antes de seguir.
  - Base Plenitud (resultados del desarrollador, 25/09/2026): no hay estados con el texto
    "Activa"/"Retirada"; hay 18 estados, y algunos con `ACTIVA = 1` parecen de baja (CANCELADO 2011,
    RECESADO 2013, UTILIZADO 1500).
  - Pero en `CONFIG_CUOTAS_PERIODICAS` solo se usan 8: ACTIVO (1, 2006, 2007, 2009) y VIGENTE (2014)
    con `ACTIVA = 1` y todas sin `FECHA_BAJA`; BAJA (2008, 5000) y ANULADO (2) con `ACTIVA = 0` y todas
    con `FECHA_BAJA`. CANCELADO, RECESADO y UTILIZADO no tienen solicitudes.
  - Sobre los 592 clientes con saldo a favor > 0, la clasificación por `ACTIVA` coincide 100% con la
    clasificación por `FECHA_BAJA` (59 ACTIVO, 396 INACTIVO, 137 sin solicitudes), y no hay
    solicitudes donde la marca y la fecha de baja se contradigan. Se mantiene la Decisión 2 sin
    cambios.
- [x] 1.2 Escribir `db-scripts/saldos_favor_clientes/pendientes/rg-saldos-favor-estado-cliente.sql`
  con `CREATE OR ALTER PROCEDURE PROC_SALDOS_FAVOR`: misma firma de entrada
  (`FECHA_DESDE`, `FECHA_HASTA`), mismo cuerpo actual (obtenido con `extract_ddl`), y además
  (a) `ESTADO_CLIENTE VARCHAR(10)` en `RETURNS`, inmediatamente después de `CLIENTE`
  (design.md, Decisión 3); (b) dentro del `DO`, antes del `SUSPEND`, el cálculo de la Decisión 2
  (reiniciar `ESTADO_CLIENTE = NULL` en cada fila). Incluir al pie, comentado, el cuerpo actual como
  respaldo de rollback. Verificar comparando campo por campo `RETURNS` contra la versión actual: solo
  debe aparecer `ESTADO_CLIENTE` como agregado.
  - Script escrito (25/09/2026). `RETURNS` verificado: 21 campos, igual al actual más
    `ESTADO_CLIENTE` después de `CLIENTE`. Rollback documentado al pie como las dos
    modificaciones a revertir (en lugar de repetir el cuerpo completo, que es idéntico al de arriba).
  - Línea de base (DESARROLLO, antes de aplicar): rango 2021-01-01/2025-12-31 → 129 filas, `MONTO`
    66624856.16, `SALDO` 64177144.57; rango 2021-12-09 → 13 filas.
  - Pre-chequeo de la lógica con un SELECT equivalente sobre `PROC_SALDOS_FAVOR('2021-12-09','2021-12-09')`:
    resultado idéntico al esperado en 3.1.

## 2. Aplicar el script (requiere confirmación del desarrollador)

- [x] 2.1 Mostrar el script y pedir confirmación explícita antes de aplicarlo. Una vez aplicado,
  moverlo a `db-scripts/saldos_favor_clientes/aplicados/AAAAMMDD-rg-saldos-favor-estado-cliente.sql`
  y verificar que ya no queda en `pendientes/`.
  - El desarrollador lo aplicó a mano en DESARROLLO (25/09/2026). Movido a
    `aplicados/20260925-rg-saldos-favor-estado-cliente.sql`; `pendientes/` vacío.
- [x] 2.2 Corrección detectada por Playwright (4.2): `ESTADO_CLIENTE` salía como `'ACTIVO  '`, con
  relleno, porque el `CASE` toma tipo `CHAR(8)`. Se agregó `TRIM(...)` al `CASE`.
  - El desarrollador aplicó la versión con `TRIM` en DESARROLLO y en Plenitud (25/09/2026). A pedido
    del desarrollador, en `aplicados/` queda un único script definitivo
    (`20260925-rg-saldos-favor-estado-cliente.sql`, con `TRIM`), que reemplaza a la primera versión.
    `pendientes/` vacío.
  - DESARROLLO: rango 2021-12-09 → `[ACTIVO]` ×7, `[INACTIVO]` ×1, NULL ×5, sin espacios; regresión
    sin cambios (129 filas, `MONTO` 66624856.16, `SALDO` 64177144.57).
  - Plenitud (resultados del desarrollador): regresión 1236 filas, `MONTO` 155687835, `SALDO`
    138565226.505, igual que antes de aplicar; cruce contra el cálculo directo = 0 diferencias;
    40 clientes ACTIVO, 331 INACTIVO y 131 sin solicitudes.

## 3. Verificación funcional (SQL contra DESARROLLO)

- [x] 3.1 `SELECT COD_CLIENTE, CLIENTE, ESTADO_CLIENTE FROM PROC_SALDOS_FAVOR('2021-12-09','2021-12-09')`
  devuelve 13 filas con:
  - `ACTIVO`: 57944 (una solicitud activa), 187599 (2 solicitudes, una activa y otra no),
    401451, 465457 (2 filas) y 470067 (2 filas).
  - `INACTIVO`: 265415 (única solicitud en estado no activo).
  - Vacío: 437123, 470085 y 470087 (3 filas), sin solicitudes en `CONFIG_CUOTAS_PERIODICAS`.
  Registrar el resultado en esta tarea.
  - OK (25/09/2026, SP aplicado): 13 filas; ACTIVO 57944, 187599, 401451, 465457 ×2, 470067 ×2;
    INACTIVO 265415; vacío 437123, 470085, 470087 ×3.
- [x] 3.2 Regresión: para el rango 01/01/2021-31/12/2025, la cantidad de filas y la suma de `MONTO` y
  `SALDO` de `PROC_SALDOS_FAVOR` coinciden con las medidas antes de aplicar el script (medirlas y
  anotarlas en la tarea 1.2).
  - OK (25/09/2026): 129 filas, `MONTO` 66624856.16, `SALDO` 64177144.57, igual a la línea de base.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Crear `playwright/specs/saldos_favor_clientes.spec.js`: abrir `abm/saldos_favor_clientes`,
  cargar `fechaDesde`/`fechaHasta` = 09/12/2021, presionar `btnExportar`, capturar la descarga
  `saldos_favor_clientes.xlsx` y verificar que (a) existe la columna `ESTADO_CLIENTE` junto a
  `CLIENTE`; (b) 57944/187599 → `ACTIVO`, 265415 → `INACTIVO`, 437123 → vacío; (c) siguen sin
  aparecer `MOTIVO_USO`, `RECEPTOR`, `EQUIPO_VENTA`, `EXPEDIENTE`, `TIPO_COMPROBANTE`. Agregar un
  caso de `btnConsultar` que verifique que `grillaSaldos` no suma columnas.
- [x] 4.2 Correr solo ese spec con el toolchain externo (`playwright/README.md`, sin `npm install` en
  el repo) y confirmar que pasa.
  - 25/09/2026: 2 passed (Excel 45.9s, grilla 12.4s). En la primera corrida el caso Excel falló por el
    timeout de 30s del test (se subió a 90s) y después por el relleno `'ACTIVO  '` (corregido en 2.2).
    El `.xlsx` se parsea con la `window.XLSX` del propio formulario (sin dependencias nuevas).

## 5. Verificación manual

- [x] 5.1 Abrir el Excel exportado para el 09/12/2021 y confirmar visualmente que la columna
  `ESTADO_CLIENTE` aparece a la derecha de `CLIENTE`, con celdas vacías para los clientes sin
  solicitudes. Requiere confirmación del desarrollador con captura o descripción explícita.
  - Evidencia del desarrollador (25/09/2026): `workspace/saldos_favor_clientes.xlsx`, exportado en
    Plenitud testing, rango 04/08/2026-05/08/2026. Hoja "Saldos a favor Clientes", 34 filas;
    `ESTADO_CLIENTE` inmediatamente a la derecha de `CLIENTE`; valores `ACTIVO` (17 filas / 14
    clientes), `INACTIVO` (15 / 15) y vacío (2 / 2), sin espacios de relleno. Casos de muestra:
    5211264 → ACTIVO, 5252735 → INACTIVO, 6653545 → vacío (coinciden con la consulta 2.d). Siguen sin
    aparecer `MOTIVO_USO`, `RECEPTOR`, `EQUIPO_VENTA`, `EXPEDIENTE`, `TIPO_COMPROBANTE`.

**Tarea JKmate:** #6422 -- Movimientos de fondos: buscar cuenta por código o descripción (PROC_BUSCAR_CUENTAS_FONDOS_JK3)
**Ticket JKmate:** #74937 -- Ajuste a formulario en la búsqueda

## Why

En Plenitud, al cargar un pago a proveedores, el crédito se elige en el modal de Movimiento de Fondos
(`abm/movimientosfondos`). La cuenta se elige en el browser de cuentas de fondos, donde hoy solo se
puede buscar por nombre ("Cuenta") o tipo de cuenta. Con tantas cuentas parecidas (varios bancos y
cajas) es fácil elegir mal. El cliente pidió poder buscarla por número, tipeándolo en un solo campo
(ticket #74937; necesidad confirmada por Diego Quintana en
`docs/explorations/74937-busqueda-cuenta-contable-pago-proveedores-validacion.md`). Con Andrés se
definió resolverlo por el código interno de la cuenta de fondos (`CUENTAS_FONDOS.CODIGO`) y por la
descripción, donde en Plenitud figura el número bancario.

## What Changes

- Nuevo SP `PROC_BUSCAR_CUENTAS_FONDOS_JK3`: misma lógica, parámetros y salida que
  `PROC_BUSCAR_CUENTAS_FONDOS`, más el parámetro `CRITERIO_BUSQUEDA`:
  - vacío o NULL: no filtra (comportamiento actual);
  - solo dígitos: `CODIGO` igual exacto **o** `DESCRIPCION` contiene el criterio;
  - con algún carácter no numérico: `DESCRIPCION` contiene el criterio (sin distinguir mayúsculas).
- `PROC_BUSCAR_CUENTAS_FONDOS` pasa a ser un envoltorio que llama internamente a
  `PROC_BUSCAR_CUENTAS_FONDOS_JK3` con `CRITERIO_BUSQUEDA = NULL`. Firma y salida sin cambios: su
  lógica queda en un solo lugar.
- Nuevo browser `PROC_BUSCAR_CUENTAS_FONDOS_JK3` sobre el SP nuevo, con los 10 parámetros de entrada
  del browser `PROC_BUSCAR_CUENTAS_FONDOS` (1111218) más `CRITERIO_BUSQUEDA`, y las columnas de salida
  "Código", "Cuenta" y "Tipo Cuenta".
- El usuario tipea el código o parte de la descripción en el campo de la cuenta y, al hacer clic en la
  lupa, el browser nuevo abre ya filtrado por ese texto:
  - `abm/movimientosfondos` y `abm/movimientosfondosV2`: columna "Cuenta"
    (`SELECCIONARCUENTADEBE`/`SELECCIONARCUENTAHABER`) de las grillas de debe y haber; sus
    `CLICKBUSCAR` llaman a `seleccionarCuentaDebe`/`seleccionarCuentaHaber` de `FORM_SCRIPTS`, que
    pasan a abrir el browser nuevo con `CRITERIO_BUSQUEDA` = texto de la celda.
  - `abm/ModificarMovimientoFondo`: control `CUENTA` (111122967); su `CLICKBUSCAR` llama a
    `buscarCuenta()` de `FORM_SCRIPTS`, que pasa a abrir el browser nuevo con `CRITERIO_BUSQUEDA` =
    texto del control. Las columnas "Cuenta" de sus grillas son de solo lectura y no buscan.
- Fuera de alcance: búsqueda o visualización del código contable (`CUENTAS.CODIGO_JERARQUICO`) y del
  campo `NRO_CUENTA`; el browser 1111218 y los otros browsers sobre el SP (`BUSCAR_CUENTAS_FONDOS`
  1111217, `browCuentasFondos` 100201036) quedan como están; no se toca el buscador genérico.

## Capabilities

### New Capabilities
- `movimientos_fondos/busqueda-cuenta-fondos`: búsqueda de la cuenta de fondos por código interno o
  descripción, tipeada en el campo de la cuenta de los formularios de movimientos de fondos.

### Modified Capabilities
_Ninguna._

## Impact

**Formularios afectados** (los tres ya están montados en `JK3-ADA/Forms/`)
- `1002011621-movimientosfondos/`: `eventos/1002011621-FORM_SCRIPTS.js`, `seleccionarCuentaDebe` y
  `seleccionarCuentaHaber` (grillas `GRILLA_CUENTAS_DEBITAR` 100202273 y `GRILLA_CUENTAS_ACREDITAR`
  100202342). Se abre como modal desde Pago a Proveedores (1111210176) y otros formularios: todos
  heredan la búsqueda nueva.
- `1126613965-movimientosfondosV2/`: `eventos/1126613965-FORM_SCRIPTS.js`, mismas funciones (grillas
  112661632 y 112661636).
- `1111210266-ModificarMovimientoFondo/`: `eventos/1111210266-FORM_SCRIPTS.js`, `buscarCuenta()`
  (control `CUENTA` 111122967).
- **Superposición:** el change `ap-movfondos-concepto-sin-default-y-fecha-carga` (en curso) modifica
  `eventos/1002011621-FORM_SCRIPTS.js` de `movimientosfondos`. Hay que coordinar y partir de su última
  versión.
- **Aviso:** el browser 1111218 tiene la salida `CODIGO` activa dos veces (registros 44571 y 44572),
  modificada por el desarrollador 111746 el 2026-10-07. Queda fuera de alcance, pero hay que avisarle
  para no duplicar trabajo.

**Tools MCP para el cambio estructural**
- `crear_browser` (`PROC_BUSCAR_CUENTAS_FONDOS_JK3`), `agregar_parametro_entrada_browser` (11),
  `agregar_columna_salida_browser` (3), `linkear_browser_formulario` en los tres formularios.
- Edición del `.js` existente de `FORM_SCRIPTS` en los tres formularios (código completo, relectura en
  frío).
- `compilar_y_previsualizar` por formulario.

**Cambios de BD** (scripts en `db-scripts/movimientosfondos/`)
- Nuevo: `PROC_BUSCAR_CUENTAS_FONDOS_JK3` (`pendientes/proc_buscar_cuentas_fondos_jk3.sql`).
- Modificado: `PROC_BUSCAR_CUENTAS_FONDOS`
  (`pendientes/proc_buscar_cuentas_fondos_envoltorio.sql`, respaldo en
  `rollback/proc_buscar_cuentas_fondos-rollback.sql`). Sin cambios de esquema de tablas.

**Consumidores de `PROC_BUSCAR_CUENTAS_FONDOS`**. Solo cambia su lógica interna, con la misma firma,
así que el riesgo es MEDIO para todos:
- Browser `PROC_BUSCAR_CUENTAS_FONDOS` (1111218), usado hoy por los tres formularios (deja de usarse en
  ellos con este change), y browsers `BUSCAR_CUENTAS_FONDOS` (1111217) y `browCuentasFondos`
  (100201036): SSQL sobre el SP.
- Webservice `PROC_BUSCAR_CUENTAS_FONDOS` (111741156): `abm/pagos_pasivos_financieros` (`selCuenta`,
  `selCuentasFondos`) y `abm/agregar_saldos_clientes_administrativos` (`cuentaFondoDebe`,
  `cuentaFondoHaber`). Los tres formularios del change no lo usan.
- SP `PROC_GET_CUENTASF_USACAJTC`: lee los 8 campos de salida (único dependiente en
  `RDB$DEPENDENCIES`).

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**
- Browser `PROC_BUSCAR_CUENTAS_FONDOS_JK3` en los tres formularios (lo linkea
  `linkear_browser_formulario`).

## Context

Ver proposal.md (Why). Estado actual relevado en DESARROLLO (2026-10-21, con `query_database` de
`jk3-DESARROLLO`; `firebird-lectura` no autenticó):

- `PROC_BUSCAR_CUENTAS_FONDOS` hace un `FOR SELECT` sobre `CUENTAS_FONDOS` con filtros por empresa,
  imputable, transferible y tipo de cuenta, y por cada fila decide `INCLUIR` según la caja abierta del
  usuario (`MOVIMIENTOS_CAJAS`), la imputación debe/haber del tipo de comprobante
  (`CUENTAS_TIPOS_COMPROBANTES`) y los usuarios de la cuenta (`CUENTAS_FONDOS_USUARIOS`). Su único
  dependiente en la BD es `PROC_GET_CUENTASF_USACAJTC`.
- `CUENTAS_FONDOS.CODIGO` es `VARCHAR(15)`, `DESCRIPCION` es `VARCHAR(50)` y la base es `ISO8859_1`.
- En Plenitud el número bancario está escrito dentro de `DESCRIPCION` ("BANCO AV VILLAS 520035817").
- **Cómo se busca hoy la cuenta en los tres formularios**: siempre con el browser
  `PROC_BUSCAR_CUENTAS_FONDOS` (1111218), nunca con un webservice.
  - `movimientosfondos`/`movimientosfondosV2`: la columna "Cuenta" (`CAMPO` `CUENTA`,
    `SELECCIONARCUENTADEBE`/`SELECCIONARCUENTAHABER`, `COD_TIPO_CONTROL` 34, `EDITABLE` 1) tiene un
    `CLICKBUSCAR` que llama a `seleccionarCuentaDebe(fila)`/`seleccionarCuentaHaber(fila)` de
    `FORM_SCRIPTS`. Estas leen la fila con `FuncionesGrillas.fila(...)` (si ya tiene `COD_CUENTA`,
    llaman a `cargarCuenta` y salen), arman los parámetros (`FILTRO_USUARIO_CAJA`, `FILTRO_EMPRESA`,
    `FILTRO_TRANSFERIBLE`, `FILTRO_TIPO_COMPROBANTE`, `FILTRO_IMPUTABLE`, `EXIGE_CUENTA_CAJA`,
    `ES_CUENTA_DEBE`) y hacen `BrowsersJKMT.Iniciar('PROC_BUSCAR_CUENTAS_FONDOS', params, cb)`; el
    callback llama a `cargarCuenta(grilla, seleccionado.COD_CUENTA, fila)`.
  - `ModificarMovimientoFondo`: las columnas "Cuenta" de `GRILLACUENTASDEBITAR`/
    `GRILLACUENTASACREDITAR` son de solo lectura (tipo 1, `EDITABLE` 0). La búsqueda está en el control
    `CUENTA` (111122967, tipo 34), cuyo `CLICKBUSCAR` llama a `buscarCuenta()`, que abre el mismo
    browser y usa `dts.COD_CUENTA` y `dts.DESCRIPCION`.
- El browser 1111218 tiene `SSQL` `SELECT FIRST 100 * FROM PROC_BUSCAR_CUENTAS_FONDOS(@...) WHERE TRUE
  ORDER BY COD_CUENTA`, 10 parámetros de entrada y salidas activas `DESCRIPCION` ("Cuenta"),
  `TIPO_CUENTA` y `CODIGO` (esta última duplicada, modificada por el desarrollador 111746 el
  2026-10-07).
- Con `(0, 23, NULL, NULL, NULL, 1, NULL, NULL, NULL, 1)` el SP devuelve 859 cuentas, muy por encima
  del `FIRST 100` del browser.
- El webservice `PROC_BUSCAR_CUENTAS_FONDOS` (111741156) existe, pero no lo usan estos tres
  formularios.

## Goals / Non-Goals

**Goals:**
- Buscar la cuenta tipeando su código interno o parte de su descripción en el campo de la cuenta.
- Un solo lugar con la lógica de búsqueda de cuentas de fondos (el SP `_JK3`) y cero cambios visibles
  para los consumidores actuales de `PROC_BUSCAR_CUENTAS_FONDOS` y del browser 1111218.

**Non-Goals:**
- Código contable, `NRO_CUENTA` o columnas de otras tablas.
- Cambiar el browser 1111218, los browsers 1111217/100201036 o el buscador genérico.

## Decisions

1. **SP nuevo + envoltorio (definido con Andrés, confirmado por el desarrollador).**
   `PROC_BUSCAR_CUENTAS_FONDOS_JK3` (30 caracteres, dentro del límite de 31) copia literal el cuerpo
   actual y agrega el parámetro `CRITERIO_BUSQUEDA` con su filtro en el `WHERE` del `FOR SELECT`.
   `PROC_BUSCAR_CUENTAS_FONDOS` queda como `FOR SELECT ... FROM PROC_BUSCAR_CUENTAS_FONDOS_JK3(...,
   NULL) ... DO SUSPEND`.
   - Descartado: duplicar la lógica en dos SPs independientes (divergirían con el tiempo).
   - Descartado: agregar el parámetro al SP original (riesgo ALTO para todos sus consumidores).
   - Descartado: columna combinada `<código> - <descripción>` sin parámetro (elegida el 2026-10-21 y
     corregida por el desarrollador ese mismo día).
   - Nombres: se mantiene `PROC_BUSCAR_` y parámetros sin prefijo `P_` (`CRITERIO_BUSQUEDA`), por
     consistencia con el SP original y por decisión explícita. Es un SP de consulta, así que no lleva
     el contrato `RESULTADO`/`MENSAJE_ERROR`.
2. **Regla del criterio** (aceptada por el desarrollador):
   `(:CRITERIO IS NULL OR (:ES_NUMERICO = 1 AND TRIM(C.CODIGO) = :CRITERIO) OR C.DESCRIPCION
   CONTAINING :CRITERIO)`, con el criterio recortado (vacío = NULL) y `ES_NUMERICO` calculado una sola
   vez como `:CRITERIO SIMILAR TO '[0-9]+'`.
   - La "O" con la descripción para los numéricos hace falta porque en Plenitud el número bancario
     está en la descripción. Contra: tipear `5` trae además las cuentas con "5" en la descripción.
     Es aceptable, porque el usuario elige de la lista.
   - El código va con igualdad exacta (no "empieza con").
   - `CONTAINING` no distingue mayúsculas y funciona con `ISO8859_1`.
   - `CRITERIO_BUSQUEDA` es `VARCHAR(50)`, el largo de `DESCRIPCION`.
   - El filtro va en el `WHERE` del `FOR SELECT`, antes del bucle de `INCLUIR`: reduce las filas que
     pasan por las subconsultas por cuenta.
3. **Browser nuevo `PROC_BUSCAR_CUENTAS_FONDOS_JK3`** (nombre igual al SP, por convención), creado con
   `crear_browser`. `SSQL` igual al del 1111218 pero sobre el SP `_JK3`, con `@CRITERIO_BUSQUEDA` como
   undécimo argumento; 11 parámetros de entrada (`CRITERIO_BUSQUEDA` VarChar(50)); salidas "Código"
   (`CODIGO`), "Cuenta" (`DESCRIPCION`) y "Tipo Cuenta" (`TIPO_CUENTA`). Se linkea a los tres
   formularios con `linkear_browser_formulario`. Como el criterio filtra dentro del SP antes del
   `FIRST 100`, el límite deja de esconder cuentas cuando se tipea algo; dentro del browser sigue
   disponible el buscador genérico.
   - Descartado: agregar el parámetro al browser 1111218 (lo usan otros consumidores).
4. **Conexión en los formularios** (elegida por el desarrollador): el criterio es lo que el usuario
   tipeó en el campo de la cuenta antes de hacer clic en la lupa.
   - `movimientosfondos`/`movimientosfondosV2`: en `seleccionarCuentaDebe`/`seleccionarCuentaHaber`,
     `params.CRITERIO_BUSQUEDA` = texto de la celda "Cuenta" de la fila (`CUENTA` de
     `FuncionesGrillas.fila(...)`, o el input de la celda si la fila no lo tiene todavía; se define en
     la task 1.4), recortado.
   - `ModificarMovimientoFondo`: en `buscarCuenta()`, `params.CRITERIO_BUSQUEDA` = texto del control
     `CUENTA` (`$("#CUENTA").val()`), recortado.
   - En los dos casos se cambia el nombre del browser en `BrowsersJKMT.Iniciar` a
     `'PROC_BUSCAR_CUENTAS_FONDOS_JK3'`. Los demás parámetros y los callbacks no cambian (`COD_CUENTA` y
     `DESCRIPCION` siguen en el resultado). Campo vacío: el SP recibe NULL o '' y no filtra (igual que
     hoy).
   - Se edita el `.js` existente escribiendo el código completo y releyéndolo en frío.
5. **Scripts en `db-scripts/movimientosfondos/`** (decisión del desarrollador). El change toca tres
   formularios y `movimientosfondos` es el que comparten.

## Risks / Trade-offs

- [Modificar el cuerpo de un SP compartido (riesgo MEDIO)] → Línea base de conteos y `COD_CUENTA` antes
  de aplicar, comparación después; respaldo byte-exacto en `rollback/`; probar los consumidores de
  proposal.md (Impact).
- [`ALTER` de un SP usado por `PROC_GET_CUENTASF_USACAJTC`] → La firma no cambia, así que Firebird 3
  lo permite. Si da "object in use", aplicarlo sin sesiones abiertas.
- [Que la celda o el control no tengan el texto tipeado al hacer clic en la lupa] → Se verifica en la
  task 1.4 antes de crear el browser. Si no se puede leer, frenar y decidir con el desarrollador.
- [El texto de la celda puede ser la descripción de una cuenta ya elegida] → Si la fila ya tiene
  `COD_CUENTA`, las funciones llaman a `cargarCuenta` y salen antes de abrir el browser (comportamiento
  actual); en `ModificarMovimientoFondo` el control muestra la descripción elegida, que como criterio
  trae esa misma cuenta. Se acepta.
- [`FIRST 100` sin criterio] → Igual que hoy en el 1111218; con criterio, el filtro va antes del límite.
- [Checkout concurrente con `ap-movfondos-concepto-sin-default-y-fecha-carga` sobre
  `1002011621-FORM_SCRIPTS.js`] → Coordinar con su autor y partir de su última versión en la BD.
- [Salida `CODIGO` duplicada en el 1111218] → Fuera de alcance; avisar al desarrollador 111746.
- [Ruido de la regla "O" con criterios numéricos cortos] → Aceptado.
- [`CODIGO` con ceros a la izquierda o espacios] → Se compara `TRIM(CODIGO)` contra el criterio
  recortado. Un código guardado como `05` no coincide con `5`; se acepta.

## Migration Plan

1. Extraer el respaldo de `PROC_BUSCAR_CUENTAS_FONDOS` y registrar la línea base.
2. Aplicar `proc_buscar_cuentas_fondos_jk3.sql` y después `proc_buscar_cuentas_fondos_envoltorio.sql`,
   en ese orden, con la confirmación del programador (`jkmate-apply`).
3. Comparar contra la línea base. Si difiere, aplicar el rollback y dejar el `_JK3` sin uso.
4. Crear el browser, linkearlo y ajustar los tres `FORM_SCRIPTS`.

Rollback de formularios: volver `BrowsersJKMT.Iniciar` a `'PROC_BUSCAR_CUENTAS_FONDOS'` y quitar
`params.CRITERIO_BUSQUEDA`. El browser y el SP `_JK3` pueden quedar creados sin consumidores, o
eliminarse (el SP con el `DROP` del encabezado de su script, después del rollback del envoltorio).

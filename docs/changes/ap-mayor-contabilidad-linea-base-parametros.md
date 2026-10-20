# Línea base — parámetros que hoy viajan vacíos en `mayor_contabilidad` (100841194)

Tarea 1.4 del change `ap-mayor-contabilidad-sanitizar-parametros-vacios`.

Capturada por lectura del código SIN modificar de
`JK3-ADA/Forms/100841194-mayor_contabilidad/eventos/100841194-FORM_SCRIPTS.js`
(`llenarParametros()`, líneas 580-899), no por captura de tráfico: la instancia
`HONDURAS` no tiene config de Playwright (`playwright/local/` solo trae
`DESARROLLO.json`), así que no hay forma automatizada de abrir el formulario real
desde este entorno. Es la línea base contra la que se compara el grupo 4.

## Qué asignaciones pueden producir cadena vacía

Clasificación de las fuentes de valor de `llenarParametros()`:

| Fuente | ¿Puede dar `''`? | Efecto del saneo |
|---|---|---|
| Literal (`1`, `'reporteX'`, `"Detallado por código"`) | No | Ninguno |
| Ternario de checkbox/radio → `1`/`0` | No (da `0`) | **Ninguno** — `0` se preserva |
| `moment($("#x").val(), "DD/MM/YYYY").format("YYYY-MM-DD")` | No — con input vacío da `"Invalid date"` | Ninguno (sigue viajando `"Invalid date"`) |
| `$("#x").val()` directo | **Sí** | Clave omitida |
| `cargarDtsFiltros(grilla, ...)` | **Sí** (`undefined` si la grilla no tiene datos; `''` si el SP devuelve filtro vacío) | El caso `undefined` ya hoy no se serializa; el `''` pasa a omitirse |
| `dtsEmpresa.<campo>` | **Sí** (campo nulo/vacío en BD) | Clave omitida |
| Global del formulario (`_modulo`, `_cod_usuario`) | **Sí** | Clave omitida |

Nota sobre `validarFiltros()` (línea 424): la guarda
`if (!$("#FORM_ALIAS_HIDDEN").val() == "listado_balance_prueba_terceros")` compara un
booleano contra un string, así que **siempre es falsa** y el bloque que exige ejercicio y
empresa nunca corre. Por eso `COD_DATO_EJERCICIO` / `COD_EMPRESA` sí pueden llegar
vacíos en cualquier alias. Lo único que `validarFiltros()` exige de verdad es
`filtro_fecha_desde` / `filtro_fecha_hasta` no vacías, más las grillas de talonarios /
comprobantes / módulos cuando su checkbox está tildado. Es un defecto preexistente,
fuera del alcance de este change; se anota solo porque amplía qué claves pueden llegar
vacías.

## Por alias (`FORM_ALIAS_HIDDEN`), con los filtros opcionales en blanco

Columna "claves que hoy viajan como `''`" = las que el saneo va a omitir.

### `balance_comprobacion` → `PROC_BALANCE_COMPROBACION_JK3`
- Hoy `''`: `COD_DATO_EJERCICIO`, `COD_EMPRESA`, `FILTRO_CUENTA`.
- Se preservan en `0`: `SOLO_MOVIMIENTO`, `EXCLUIR_IMPORTE_CERO`, `OCULTAR_IMPORTES_CERO`, `INCLUIRAJUSTE`.

### `mayordetalleterceros` → `PROC_LIST_MAYOR_TERCEROS_JK3`
- Hoy `''`: `COD_EMPRESA`, `FILTRO_CUENTA`.
- Ya guardadas con `if` (no cambian): `FILTRO_TIPO_COMPROBANTE`, `FILTRO_MODULO`,
  `FILTRO_PROVEEDOR`, `FILTRO_CLIENTE`, `FILTRO_EMPLEADO`, `NRO_DOCUMENTO_IN`.
- Se preservan en `0`: `INCLUIR_SALDO_ANTERIOR`, `INCLUIR_CUENTAS_SIN_MOV`, `VER_CODIGO_JERARQUICO`.

### `mayormodulodetalle` → `PROC_MAYOR_MODULOS_DET_JK3`
- Hoy `''`: `COD_EMPRESA`.
- Ya guardadas: `FILTRO_AGRUPACION`, `FILTRO_TIPO_CUENTA`, `FILTRO_CUENTA`, `FILTRO_MODULOS`,
  `FILTRO_TIPOS_COMPROBANTES`, `COD_CLIENTE`, `COD_PROVEEDOR`, `NRO_DOCUMENTO`.
- Se preserva en `0`: `VER_SALDO_ANTERIOR`.

### `balance_suma_saldos` → `wsGetBalanceSumaSaldoJK3`
- Hoy `''`: `COD_DATO_EJERCICIO`, `COD_EMPRESA`, `FILTRO_CUENTA`,
  `PERIODO_DESDE`, `PERIODO_HASTA` (leen `txtFechaDesdePeriodo1` / `txtFechaHastaPeriodo`,
  que `validarFiltros()` no valida).
- Nunca `''`: `DESC_REPORTE` (concatena con `" "`, siempre queda al menos el espacio).
- Se preserva en `0`: `REDONDEADO`, `VER_CODIGO_JERARQUICO`.

### `estados_resultados` → `PROC_LIST_ESTADOS_RESULTADOS` / `PROC_GET_ESTADOS_RESUL_CC_X_NIV`
- Hoy `''`: **`NIVEL_JERARQUIA`**, **`PNIVEL`** (caso reportado), `COD_DATO_EJERCICIO`,
  y `FILTRO` si `PROC_ACT_ESTADO_RESUL_CC` devuelve filtro vacío.
- Ya guardadas: `FILTRO_CENTRO_COSTO`, `FILTRO_CAT_SUCURSAL`, `FILTRO_SUCURSAL`.
- Nunca `''`: `NUM_HOJA` (ternario con default `"1"`).
- Se preservan en `0`: `OCULTAR_SALDO_CERO`, `NO_CONSIDERAR_ASIENTO_CIERRE`,
  `VER_CODIGO_JERARQUICO`, `AGRUPAR_POR_TIPO_AGRUPACION`, `OCULTAR_IMPORTES_CERO`,
  `POR_CODIGO`, `MOSTRAR_COL`.

### `listado_centros_costos_asientos` → reporte `reporteListadoCC`
- Hoy `''`: `EJERCICIO` (`selEjercicio_JKSEARCH`), `COD_DATO_EJERCICIO`,
  `RAZON_SOCIAL` y `NOMBRE_FANTASIA` (de `dtsEmpresa`, si el campo está vacío en BD),
  `MODULO` (`_modulo`), `COD_USUARIO` (`_cod_usuario`).
- Se preservan en `0`: `POR_CUENTA`, `POR_ASIENTO`, `MOSTRAR_DETALLE`, `AGRUPAR_CUENTA`,
  `AGRUPAR_ASIENTO`, `ORDENAR_CODIGO`, `ORDENAR_JERARQUIA`.

### `control_contable_modulos` → `PROC_LIST_CONTROL_MOV_CONTABLE`
- Hoy `''`: `COD_EMPRESA`.
- Ya guardadas: `COD_PROVEEDOR`, `COD_CLIENTE`, `COD_EMPLEADO`, `CUIT_TERCERO`,
  `FILTRO_CUENTAS`, `FILTRO_TIPOS_COMPROBANTES`.

### `control_contable` → `PROC_LIST_CONTROL_ASI_CONTABLE`
- Hoy `''`: `COD_DATO_EJERCICIO`.
- Ya guardadas: `COD_PROVEEDOR`, `COD_CLIENTE`, `COD_EMPLEADO`, `CUIT_TERCERO`,
  `FILTRO_CUENTAS`, `FILTRO_TIPO_CUENTA`, `FILTRO_AGRUPACION`.

### `listado_balance_prueba_terceros` → `wsListBalancePruebaTerceroJK3`
- Hoy `''`: `COD_EMPRESA`, `FILTRO_CUENTA`.
- Se preservan en `0`: `VER_CODIGO_JERARQUICO`, `SIN_TERCERO`, `EXCLUIR_IMPORTE_CERO`,
  `OCULTAR_IMPORTES_CERO`, `POR_CODIGO`.

### `balance_prueba_tercero_contabilidad` → `LIST_BALANCE_PRUEBA_3RO_CONTAB`
- Hoy `''`: `COD_DATO_EJERCICIO`.
- Ya guardadas: `FILTRO_AGRUPACION`, `FILTRO_TIPO_CUENTA`, `FILTRO_CUENTA`,
  `COD_PROVEEDOR`, `COD_CLIENTE`, `COD_EMPLEADO`, `CUIT_TERCERO`.

### Alias por defecto (libro mayor, rama `else`) → `ListarReporteLibroMayor`
- Hoy `''`: `AFILTROCUENTA`, `ACODDATOEJERCICIO`, `ACODEMPRESA`,
  `EJERCICIO` (`selEjercicio_JKSEARCH`), y del encabezado `RAZON_SOCIAL`, `CUIT_EMP`,
  `NOMBRE_FANTASIA` cuando su checkbox está tildado pero el campo de `dtsEmpresa` viene vacío.
- Ya guardadas por `if`: `FECHA_IMPRESION`, `COD_USUARIO_ENTRADA`, y el par
  `VER_CODIGO_JERARQUICO`/`DESC_REPORTE` (solo si un radio está tildado — si ninguno lo
  está, esas claves no existen, ni antes ni después del change).
- Nunca `''`: `NUM_HOJA` (default `"1"`), `SALDOS_INCLUIDOS`, `MOSTRAR_OPCIONES`,
  `NOMBRE_REPORTE`.
- Se preserva en `0`: `POR_CODIGO`, `LISTARSALDOANTERIOR`.

## Claves de encabezado que `consultarDatos()` borra igual

`consultarDatos()` (≈930-938) hace `delete` incondicional de `DESC_REPORTE`,
`MOSTRAR_OPCIONES`, `POR_CODIGO`, `FECHA_IMPRESION`, `RAZON_SOCIAL`, `CUIT_EMP`,
`NOMBRE_FANTASIA`, `NUM_HOJA`, `COD_USUARIO_ENTRADA`. `delete` sobre una clave ya ausente
es un no-op, así que el saneo y esos `delete` son independientes: ninguno interfiere con el
otro ni lo duplica (tarea 1.3 verificada).

## Riesgo concentrado

Las claves que el saneo va a dejar de enviar y que **no** son el caso reportado son, casi
todas, las mismas dos familias en todos los aliases:

1. `COD_DATO_EJERCICIO` / `COD_EMPRESA` / `ACODEMPRESA` / `ACODDATOEJERCICIO` / `EJERCICIO`
   — solo llegan vacías si el usuario no eligió ejercicio o empresa, situación en la que el
   listado ya sale vacío o falla hoy.
2. `FILTRO_CUENTA` / `FILTRO_CUENTAS` / `AFILTROCUENTA` — el caso a mirar con más atención:
   si algún SP resuelve "sin filtro de cuenta" comparando contra `''` en vez de contra
   `NULL` / parámetro ausente, ahí cambia el conjunto de filas devuelto.

El grupo 4 de `tasks.md` es exactamente la verificación de esos dos puntos por alias.

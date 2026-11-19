# busqueda-cuenta-fondos Specification

## Purpose

Permite encontrar una cuenta de fondos tipeando su código interno o parte de su descripción (donde
suele figurar el número bancario) en el campo de la cuenta de los formularios de movimientos de
fondos.

## Requirements

### Requirement: Filtro por criterio de búsqueda en PROC_BUSCAR_CUENTAS_FONDOS_JK3
El SP `PROC_BUSCAR_CUENTAS_FONDOS_JK3` SHALL recibir los mismos parámetros que
`PROC_BUSCAR_CUENTAS_FONDOS` (`EXIGE_CUENTA_CAJA`, `FILTRO_EMPRESA`, `FILTRO_USUARIO1`,
`FILTRO_USUARIO2`, `FILTRO_USUARIO_CAJA`, `FILTRO_IMPUTABLE`, `FILTRO_TRANSFERIBLE`,
`FILTRO_TIPO_COMPROBANTE`, `FILTRO_TIPO_CUENTA`, `ES_CUENTA_DEBE`), más `CRITERIO_BUSQUEDA`, y SHALL
devolver los mismos campos de salida (`COD_EMPRESA`, `COD_CUENTA`, `CODIGO`, `DESCRIPCION`,
`TIPO_CUENTA`, `ES_FONDOS`, `IMPUTACION_DEBE`, `IMPUTACION_HABER`). Antes de evaluarlo, el criterio
SHALL recortarse de espacios; vacío equivale a NULL. Sobre las cuentas que ya pasan los filtros
actuales, SHALL aplicar:
- criterio NULL: ningún filtro adicional;
- criterio compuesto solo por dígitos: cuentas con `CUENTAS_FONDOS.CODIGO` igual al criterio (igualdad
  exacta, sin "empieza con") **o** con `CUENTAS_FONDOS.DESCRIPCION` que contenga el criterio;
- criterio con al menos un carácter no numérico: cuentas cuya `CUENTAS_FONDOS.DESCRIPCION` contenga el
  criterio, sin distinguir mayúsculas de minúsculas.

#### Scenario: Criterio vacío no filtra
- **WHEN** se ejecuta `PROC_BUSCAR_CUENTAS_FONDOS_JK3` con `FILTRO_EMPRESA = 23`, `FILTRO_IMPUTABLE = 1` y `CRITERIO_BUSQUEDA` NULL o `'  '`
- **THEN** devuelve exactamente las mismas filas que `PROC_BUSCAR_CUENTAS_FONDOS` con los mismos filtros

#### Scenario: Código interno exacto
- **WHEN** se ejecuta con `FILTRO_EMPRESA = 23` y `CRITERIO_BUSQUEDA = '176'`
- **THEN** el resultado incluye la cuenta `COD_CUENTA` 1073742133 (`CODIGO` 176, "BANCO FAMILIAR CTA 01371895-LUQUE")
- **AND** no incluye la cuenta `CODIGO` 17 ("CAJA CHICA SERVICIOS") ni otras con `CODIGO` distinto de 176, salvo que su `DESCRIPCION` contenga "176"

#### Scenario: Número bancario incluido en la descripción
- **WHEN** se ejecuta con `FILTRO_EMPRESA = 23` y `CRITERIO_BUSQUEDA = '01371895'`
- **THEN** el resultado incluye la cuenta `COD_CUENTA` 1073742133, cuyo `CODIGO` no coincide pero cuya `DESCRIPCION` contiene el criterio

#### Scenario: Texto sin distinguir mayúsculas
- **WHEN** se ejecuta con `FILTRO_EMPRESA = 23` y `CRITERIO_BUSQUEDA = 'itau'`
- **THEN** el resultado incluye la cuenta `COD_CUENTA` 1073741825 ("BANCO ITAU CTA CTE")
- **AND** todas las filas devueltas tienen una `DESCRIPCION` que contiene "ITAU" en cualquier combinación de mayúsculas

#### Scenario: El criterio no saltea los filtros actuales
- **WHEN** se ejecuta con un `CRITERIO_BUSQUEDA` que coincide con una cuenta excluida por `FILTRO_EMPRESA`, `FILTRO_TIPO_COMPROBANTE` (imputación debe/haber) o caja abierta del usuario
- **THEN** esa cuenta no aparece en el resultado

### Requirement: PROC_BUSCAR_CUENTAS_FONDOS conserva su comportamiento
`PROC_BUSCAR_CUENTAS_FONDOS` SHALL mantener su firma (parámetros, nombres, tipos y orden de los campos
de salida) y SHALL devolver las mismas filas que antes del cambio para cualquier combinación de
parámetros, llamando internamente a `PROC_BUSCAR_CUENTAS_FONDOS_JK3` con `CRITERIO_BUSQUEDA` NULL.

#### Scenario: Mismo resultado antes y después
- **WHEN** se ejecuta `SELECT COUNT(*) FROM PROC_BUSCAR_CUENTAS_FONDOS(0, 23, NULL, NULL, NULL, 1, NULL, NULL, NULL, 1)` (y las demás combinaciones relevadas en la línea base) antes y después de aplicar el cambio
- **THEN** la cantidad de filas y el conjunto de `COD_CUENTA` coinciden

#### Scenario: Consumidores existentes siguen funcionando
- **WHEN** se abren `abm/pagos_pasivos_financieros` (`selCuenta`, `selCuentasFondos`), `abm/agregar_saldos_clientes_administrativos` (`cuentaFondoDebe`, `cuentaFondoHaber`) y el browser `PROC_BUSCAR_CUENTAS_FONDOS` (1111218)
- **THEN** sus listas de cuentas de fondos se cargan igual que antes, sin errores

### Requirement: Búsqueda con lo tipeado en el campo de la cuenta
El browser `PROC_BUSCAR_CUENTAS_FONDOS_JK3` SHALL consultar `PROC_BUSCAR_CUENTAS_FONDOS_JK3` con los
mismos parámetros de entrada que el browser `PROC_BUSCAR_CUENTAS_FONDOS` (1111218) más
`CRITERIO_BUSQUEDA`, y SHALL mostrar las columnas "Código", "Cuenta" y "Tipo Cuenta".

En `abm/movimientosfondos` y `abm/movimientosfondosV2` (columna "Cuenta" de `GRILLA_CUENTAS_DEBITAR` y
`GRILLA_CUENTAS_ACREDITAR`) y en `abm/ModificarMovimientoFondo` (control `CUENTA`), al hacer clic en la
lupa el formulario SHALL abrir el browser `PROC_BUSCAR_CUENTAS_FONDOS_JK3` con `CRITERIO_BUSQUEDA` igual
al texto tipeado en ese campo y los demás parámetros con los valores que envía hoy (empresa, tipo de
comprobante, imputable, caja, `ES_CUENTA_DEBE` según la grilla o `DEBE_HABER`). Con el campo vacío, el
browser SHALL mostrar las mismas cuentas que hoy. Al elegir una cuenta, SHALL cargarla igual que hoy.

#### Scenario: Buscar por código en la grilla del haber
- **WHEN** en `abm/movimientosfondos`, con tipo de comprobante y talonario de la empresa 23, el usuario tipea `176` en la columna "Cuenta" de `GRILLA_CUENTAS_ACREDITAR` y hace clic en la lupa
- **THEN** el browser abre filtrado y ofrece la cuenta "BANCO FAMILIAR CTA 01371895-LUQUE" (código 176) si es imputable al haber para ese tipo de comprobante
- **AND** al elegirla se carga en la fila igual que hoy (`cargarCuenta`)

#### Scenario: Buscar por número bancario en la grilla del debe
- **WHEN** en `abm/movimientosfondosV2` el usuario tipea `01371895` en la columna "Cuenta" de `GRILLA_CUENTAS_DEBITAR` y hace clic en la lupa
- **THEN** el browser ofrece la cuenta 1073742133, si es imputable al debe

#### Scenario: Buscar por descripción en ModificarMovimientoFondo
- **WHEN** en `abm/ModificarMovimientoFondo` el usuario tipea `itau` en el control `CUENTA` y hace clic en la lupa
- **THEN** el browser ofrece solo cuentas permitidas cuya descripción contiene "ITAU"
- **AND** al elegirla se completan `COD_CUENTA_NUEVA` y `CUENTA` igual que hoy

#### Scenario: Campo vacío
- **WHEN** el usuario hace clic en la lupa sin tipear nada en el campo de la cuenta
- **THEN** el browser muestra las mismas cuentas que muestra hoy el browser 1111218 con los mismos parámetros

#### Scenario: Modal desde Pago a Proveedores
- **WHEN** desde `abm/pagoaproveedores` se abre el modal de Movimiento de Fondos y se tipea un código o una descripción en la columna "Cuenta" del crédito antes de la lupa
- **THEN** la búsqueda se comporta igual que en `abm/movimientosfondos`

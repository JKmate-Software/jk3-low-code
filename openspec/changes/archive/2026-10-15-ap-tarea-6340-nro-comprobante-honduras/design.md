# Design

## Context

Ver `proposal.md` (Why). Estado actual relevante de `JK3-ADA/Forms/1002011537-ordenescompra`:

- El control `NROTALONARIO` (INPUT COMPROBANTE, 10020858) tiene tres cajas:
  `NRO_COMPROBANTE_EMPRESA_NROTALONARIO` (letra/establecimiento, `maxlength=4`),
  `NRO_COMPROBANTE_PUNTO_NROTALONARIO` y `NRO_COMPROBANTE_VALOR_NROTALONARIO`.
  `$("#NROTALONARIO").getNroComprobante()` las une con guiones.
- FC/NC/ND de proveedor se graban por **dos caminos**:
  - `btnGrabar` → `BTNGRABAR_CLICK` → `grabarFacturaProveedor()` (`FORM_SCRIPTS.js`), que llama a
    `validarAntesDeGuardar()` y `existeFacturaCompras()` y graba con `setSemiProvUpdJK3`
    (`NRO_COMPROBANTE` ~L1926, `LETRA` ~L1934).
  - `btnCerrar` → `BTNCERRAR_CLICK`, que no graba el comprobante definitivo: solo deja el encabezado en
    `SEMI_COMPROBANTES_PROVEEDORES` (`PROC_INSERTAR_SEMI_CTE_PROV` / `PROC_SET_SEMI_PROV_UPD`); el
    comprobante en `COMPROBANTES_PROVEEDORES` lo graba `btnGrabar`. Repite la lógica: `validarAntesDeGuardar()`,
    `existeFacturaCompras()`, `insSemiComprteProv` (`NRO_COMPROBANTE` armado en L66/L116-118, `LETRA` en
    L194) y `setSemiComprteProveedores` (`NRO_COMPROBANTE` L245, `LETRA` L247, ambos desde
    `getNroComprobante()`).
- Validación del número: rama `FACTURACIONPROVEEDORES` de `validarAntesDeGuardar()` (~L1195) y
  `validarNroComprobante()` (~L3620, usada por `validarDatosCabecera()` y por `BTNVALIDARNUMERO_CLICK`).
  Ambas tienen ramas `PRJ_PARAGUAY` / `PRJ_SANTA_ROSA` / genérica; la de Santa Rosa guarda el número
  compacto en la variable global `PNRO_COMPROBANTESR`.
- `existeFacturaCompras()` (~L2728) usa `existefacturaProveedor` con el número.
- Motor (`api/site.js`): `$("#NROTALONARIO").NUMERO()` devuelve el punto de venta (bug), por eso no se
  usa.

## Goals / Non-Goals

**Goals:**
- Un único punto que arme y valide el número Honduras, usado por todos los caminos de validación,
  control de existencia y grabado.

**Non-Goals:**
- Reescribir la rama Santa Rosa o unificarla con la de Honduras.

## Decisions

### D1 — Funciones auxiliares en `FORM_SCRIPTS.js`

Se agregan dos funciones globales (camelCase, solo en `SCRIPT`):

- `esComprobanteProveedorHonduras()`: `true` si `existePrecompilador("PRJ_HONDURAS")` y `param_modalidad`
  es `FACTURACIONPROVEEDORES`, `NOTACREDITO` o `NOTADEBITO`.
- `armarNroComprobanteHonduras()`: lee las tres cajas con jQuery (`.val().trim()`), valida (vacías →
  "Ingrese valores en el nro de comprobante."; no dígitos, establecimiento/punto > 3, correlativo > 8 o
  correlativo cero → "Debe ingresar un numero de comprobante valido") mostrando el mensaje con `BSAlert`,
  y devuelve el número de 15 dígitos o `null`.

Cada punto que hoy usa `getNroComprobante()` o `PNRO_COMPROBANTESR` para FC/NC/ND agrega
`if (esComprobanteProveedorHonduras())` como primera rama, antes de Paraguay/Santa Rosa/genérica.

*Alternativa descartada:* copiar el bloque Santa Rosa en cada lugar (como está hoy) — son 6 puntos en
2 archivos, y la rama Santa Rosa ya muestra el costo: se parcheó `BTNCERRAR` L118 pero no L245.

### D2 — Recalcular en cada uso, sin variable global

Los consumidores llaman a `armarNroComprobanteHonduras()` en vez de leer una global seteada por la
validación (como `PNRO_COMPROBANTESR`). Así el valor grabado es siempre el de las cajas al momento de
grabar, y no depende de que la validación haya corrido antes en el mismo flujo. En los puntos de grabado
el valor ya fue validado por `validarAntesDeGuardar()`; si igual viniera `null`, se corta el grabado.

### D3 — `LETRA = '0'` fijo

Decisión del desarrollador (coherente con Delphi). Se setea en los tres lugares donde hoy se calcula
`LETRA` para FC/NC/ND (`grabarFacturaProveedor` L1934, `BTNCERRAR_CLICK` L194 y L247).

### D4 — Excepción deliberada a BD-01

`docs/convenciones/preferencias-formularios.md` (BD-01) pide que el armado de comprobantes viva en SPs.
Acá el armado queda en JS por decisión del desarrollador (no tocar BD) y porque el formulario ya resuelve
así la variante Santa Rosa; el SP de control (`PROC_CTRL_NRO_COMPPROV`) y el de formato
(`FORMATO_COMPROBANTE_HONDURAS`) siguen siendo la referencia. Queda registrado como excepción, no como
patrón a repetir.

### D5 — Modificar eventos existentes editando el `.js`

`FORM_SCRIPTS.js` y `BTNCERRAR_CLICK.js` ya existen: se editan con Edit sobre el archivo, escribiendo el
código completo y releyéndolo contra el original (regla de escritura sobre el VFS), sin append por shell.
Después, `compilar_y_previsualizar`.

### D6 — Autorrelleno con ceros al perder el foco

En `FORM_SCRIPTS.js` se registran manejadores `.blur()` sobre `NRO_COMPROBANTE_EMPRESA_NROTALONARIO`,
`NRO_COMPROBANTE_PUNTO_NROTALONARIO` (ambos a 3) y `NRO_COMPROBANTE_VALOR_NROTALONARIO` (a 8), a nivel
global, igual que el bloque `PRJ_PLENITUD` existente (~L122-140). La condición
`esComprobanteProveedorHonduras()` se evalúa **dentro** del manejador, porque `param_modalidad` se lee del
querystring después de que el bloque se registra.

- Solo se completa si el valor (trim) contiene únicamente dígitos y no supera el largo destino. Vacío o
  inválido (`P`, correlativo de 9 dígitos) se deja como está, para que la validación muestre su mensaje.
- `armarNroComprobanteHonduras()` sigue completando por su cuenta: el número grabado no depende de que el
  blur haya corrido (p. ej. si el valor se cargó por código).

## Risks / Trade-offs

- [El correlativo de una factura real tiene 9 dígitos significativos] → El formato Delphi solo guarda 8
  (la posición 7 es `'0'`); se rechaza con mensaje. Igual que Delphi y que el reporte.
- [`btnCerrar` y `btnGrabar` divergen en el futuro] → Ambos consumen las mismas funciones auxiliares.
- [Otros SPs que buscan por `NRO_COMPROBANTE` asumen guiones] → En Honduras ya conviven los dos formatos
  históricos (Delphi); no se introduce un formato nuevo.

## Migration Plan

Sin migración de datos. Deploy = compilar el formulario. Rollback = restaurar las versiones previas de
los dos eventos (el VFS versiona cada evento con `COD_MODIFICACION`).

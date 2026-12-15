# Design

## Context

Ver `proposal.md` (Why). Estado actual en DESARROLLO de `1002011707-ver_comprobantes_proveedores` (leído
desde la BD; el formulario no está montado en esta instancia):

- `comprobante_desde` (100203787) y `comprobante_hasta` (100203788) son INPUT COMPROBANTE
  (`COD_TIPO_CONTROL` 40) dentro de `CONTROL_FORM_100203770`. Cada uno genera tres cajas:
  `NRO_COMPROBANTE_EMPRESA_<id>`, `NRO_COMPROBANTE_PUNTO_<id>`, `NRO_COMPROBANTE_VALOR_<id>`.
- `FORM_SCRIPTS` las deshabilita al cargar; `CHECK_NUMERO_CHANGE` las habilita, o las deshabilita y
  limpia. Ningún evento del formulario las completa.
- `FILTRAR_CLICK` usa `$("#comprobante_desde").getNroComprobante()` (une con guiones) y lo pasa a
  `getComprobanteProveedorXFiltrado` → `PROC_GET_COMP_PROVEEDORES_FIL` (`NRO_COMPROBANTE_DESDE/HASTA CHAR(15)`,
  comparación de texto `>=`/`<=`).
- Datos reales en `COMPROBANTES_PROVEEDORES.NRO_COMPROBANTE`: `M-0010-00000276`, `O-0001-00005531` (1/4/8)
  y `001-002-0004578` (3/3/7, Paraguay/Ecuador).
- Motor (`api/site.js`): `LETRA()`/`PUNTO_VENTA()` usan 1/4 o 3/3 según `PRJ_PARAGUAY`/`PRJ_ECUADOR`;
  `NUMERO()` tiene bugs (el getter devuelve el punto; el setter pisa el largo de Paraguay con 9 y no
  contempla Ecuador). Ninguno se dispara solo al perder el foco.

## Goals / Non-Goals

**Goals:**
- Un único lugar (`FORM_SCRIPTS`) que define los largos por país y registra los manejadores de las seis
  cajas.

**Non-Goals:**
- Corregir `NUMERO()` del motor ni tocar `site.js`.
- Validar en `validarFiltros()` que el rango de número esté cargado (hoy no se valida; no se pidió).
- Honduras (ver proposal).

## Decisions

### D1 — Funciones auxiliares en `FORM_SCRIPTS.js`

Funciones camelCase declaradas en `SCRIPT` (convención `jk3-javascript-conventions`):

- `largosNroComprobante()`: devuelve `{ empresa, punto, valor }` = `{3, 3, 7}` si
  `existePrecompilador("PRJ_PARAGUAY") || existePrecompilador("PRJ_ECUADOR")`, si no `{1, 4, 8}`.
- `completarCajaNroComprobante(caja, largo, esLetra)`: lee `$(caja).val().trim()`; si es solo dígitos y
  `length <= largo`, escribe `padStart(largo, "0")`; si `esLetra` y el formato es genérico, escribe el
  valor en mayúscula. Vacío o inválido no se toca.

*Alternativa descartada:* usar `$("#comprobante_desde").LETRA(...)`/`PUNTO_VENTA(...)`/`NUMERO(...)` del
motor — `NUMERO()` deja el largo equivocado en Paraguay y no contempla Ecuador.

### D2 — Manejadores registrados a nivel global, precompilador evaluado adentro

Se registran `.on("focus")` y `.on("blur")` sobre las seis cajas, a nivel global en `FORM_SCRIPTS` (mismo
patrón que el bloque de `ordenescompra`, tarea #6340, D6). `largosNroComprobante()` se llama dentro del
manejador, no al registrar.

### D3 — Copia Desde → Hasta con "valor anterior"

En `focus` de cada caja de "Desde" se guarda su valor en `data("valorAnterior")`. En `blur`, después de
completarla, si la caja equivalente de "Hasta" está vacía o es igual a `valorAnterior`, se le escribe el
valor nuevo de "Desde". Así "Hasta" sigue a "Desde" mientras el usuario no lo edite, y nunca se pisa un
"Hasta" cargado a mano.

*Alternativas descartadas:* copiar solo si "Hasta" está vacío (al corregir "Desde" queda "Hasta"
desactualizado y el rango no encuentra nada); copiar siempre (pisa rangos reales).

### D4 — Editar el evento existente

`FORM_SCRIPTS.js` ya existe: se edita el `.js` escribiendo el código completo y releyéndolo en frío contra
el original (regla de escritura sobre el VFS, sin append por shell). Después, `compilar_y_previsualizar`.

## Risks / Trade-offs

- [El valor se carga por código, sin foco/blur] → Hoy nada lo hace; si se agrega, debe llamar a
  `completarCajaNroComprobante`.
- [Comprobantes con letra numérica en formato genérico (`0-0000-00000000`)] → La letra genérica tiene
  largo 1: un dígito no cambia.
- [Instalación con otro formato (Honduras, Santa Rosa)] → Usa el genérico, igual que el motor; fuera de
  alcance.

## Migration Plan

Sin migración de datos. Deploy = compilar el formulario. Rollback = restaurar la versión previa de
`FORM_SCRIPTS` (el VFS versiona cada evento con `COD_MODIFICACION`).

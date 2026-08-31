# Ticket 74219 — Ver Comprobantes Proveedores — Búsqueda directa por CUIT (empresa Plenitud)

## Contexto del pedido

> Incluir en el formulario Módulo Compras / Ver Comprobantes Proveedores la opción de consultar por
> identificación de manera externa, porque hoy día se debe consultar solo por una palabra, dar clic
> en la "lupa" y luego ir a digitar el NIT. La idea es que este campo quede por fuera.

Ticket JKmate asociado: **#74219**. Empresa: Plenitud.

> **Nota:** `detalle_ticket` e `historial_ticket` para el #74219 devolvieron todos los campos
> vacíos/`null` — el ticket no está (o no está todavía) cargado en JKmate con datos. Esta
> exploración se hizo directamente sobre la descripción libre del pedido, no sobre el contenido del
> ticket.

## Formulario afectado

`1002011707-ver_comprobantes_proveedores` (Módulo Compras).

## Diagnóstico: flujo actual

El filtro "Proveedor" del tab **Comprobante** funciona así:

```
[CHECK_PROVEEDOR] habilita:
      │
      ▼
┌───────────────────┐   click lupa    ┌─────────────────────────┐
│ PROVEEDOR (texto)  │ ───────────────▶│ Modal BrowserProveedores │
│  = razón social     │  PROVEEDOR_     │ SELECT FIRST 100 * FROM │
│  (COD_TIPO_         │  CLICKBUSCAR    │ PROC_GET_PROVEEDORES    │
│   CONTROL 34)       │                 │ WHERE RAZON_SOCIAL      │
└───────────────────┘                 │  CONTAINING @RAZON_SOCIAL│
       ▲                              └───────────┬─────────────┘
       │ callback llena RAZON_SOCIAL,               │ usuario elige fila
       │ y variable JS global COD_PROVEEDOR ◀────────┘
       ▼
Al filtrar: getComprobanteProveedorXFiltrado(..., COD_PROVEEDOR_ENTRA, ...)
            → PROC_GET_COMP_PROVEEDORES_FIL filtra por CP.COD_PROVEEDOR = :COD_PROVEEDOR_ENTRA
```

Puntos clave:

- El control `PROVEEDOR` (`COD_PROCESO_SISTEMA_CONTROL` 100203771, `COD_TIPO_CONTROL` 34) vive dentro
  del contenedor `CONTROL_FORM_100203770`, junto a los demás filtros del tab (Fecha, Número, Importe),
  cada uno con su propio checkbox habilitador: `CHECK_FECHA`, `CHECK_NUMERO`, `CHECK_IMPORTE`,
  `CHECK_PROVEEDOR`. `CHECK_PROVEEDOR_CHANGE` (`eventos/1002011707-100203783-CHECK_PROVEEDOR_CHANGE.js`)
  habilita/deshabilita `PROVEEDOR` y su botón de lupa.
- El evento `PROVEEDOR_CLICKBUSCAR` (`eventos/1002011707-100203771-PROVEEDOR_CLICKBUSCAR.js`) abre
  `BrowsersJKMT.Iniciar('BrowserProveedores', {RAZON_SOCIAL: ...}, callback)`. El callback llena el
  input con la razón social y guarda `COD_PROVEEDOR` en una variable JS global — es ese código el
  que efectivamente viaja al filtro final.
- `BrowserProveedores` (`COD_FORMULARIO_BROWSER` 100201055) **solo busca por razón social**
  (`SELECT FIRST 100 * FROM PROC_GET_PROVEEDORES P WHERE P.RAZON_SOCIAL CONTAINING @RAZON_SOCIAL`):
  no hay, hoy, ninguna forma de buscar por identificación, ni siquiera dentro del modal.
- `getComprobanteProveedorXFiltrado` → `PROC_GET_COMP_PROVEEDORES_FIL` filtra comprobantes por
  `COD_PROVEEDOR_ENTRA` (código interno), nunca por CUIT/NIT — ese procedure no se toca en la
  solución.
- **Dependencia faltante detectada** (no accionada): `BrowserProveedores` se usa en el evento pero
  no está declarado en `dependencias/dependencias.json` (`"browsers": []`).

## Campo de identificación

En la tabla `PROVEEDORES` no existe un campo literal `NIT` — el que cumple ese rol es `CUIT`
(`VARCHAR(30)`, heredado de la terminología del motor, sin constraint `UNIQUE` — a diferencia de
`RAZON_SOCIAL` y `CODIGO`, sí podría haber más de un proveedor con igual CUIT cargado).

## Objetos ya existentes que resuelven la búsqueda por CUIT

Se encontraron dos objetos de BD ya construidos para este propósito exacto, que evitan cualquier
DDL nuevo:

- **Procedure `PROC_GET_PROVEEDORES_X_CUIT(CUIT_ENTRA, SOLO_HABILITADOS)`** — devuelve
  `COD_PROVEEDOR, NOMBRE_COMERCIAL, CUIT, RAZON_SOCIAL`, filtrando `P.CUIT CONTAINING :CUIT_ENTRA`
  (y además `FECHA_INHABILITACION IS NULL` si `SOLO_HABILITADOS = 1`). Ya trae todo lo necesario
  para autocompletar el filtro existente.
  - (Descartado un procedure homónimo en singular, `PROC_GET_PROVEEDOR_X_CUIT`, que sí filtra por
    CUIT pero **no devuelve `COD_PROVEEDOR`** en su `RETURNS` — inútil tal cual sin un `ALTER
    PROCEDURE`.)
- **Browser `getProveedoresXCuit`** (`COD_FORMULARIO_BROWSER` 100201010) — ya expone ese mismo
  procedure como modal de búsqueda (`SELECT * FROM PROC_GET_PROVEEDORES_X_CUIT(@CUIT_ENTRA,
  @SOLO_HABILITADOS)`). Se puede reusar tal cual para el caso de múltiples matches.
- **No existe** todavía un webservice que exponga `PROC_GET_PROVEEDORES_X_CUIT` para invocación
  directa desde JS (`WebserviceJKMT.Ejecutar`, sin abrir modal) — hay que crearlo con
  `crear_webservice_desde_procedure`, sin necesidad de tocar el procedure.

## Diseño propuesto

Fila nueva en el tab "Comprobante", siguiendo el mismo patrón checkbox+campo que los demás filtros:

```
┌───────────────┐   ┌──────────────────────────┐
│ [ ] CHECK_CUIT │   │ CUIT (input search, lupa) │
└───────────────┘   └──────────────────────────┘
       │                        │
       │ excluyente con         │ click lupa → abre browser
       │ CHECK_PROVEEDOR        │ getProveedoresXCuit (ya existe)
       │ (tildar uno destilda   │ onblur/Enter → resuelve automático
       │  el otro)              │   sin abrir nada
       ▼                        ▼
                ambos alimentan COD_PROVEEDOR_ENTRA
                (el mismo filtro que ya existe, sin tocar el SP)
```

1. **Nuevo control `CUIT`**: mismo tipo que `PROVEEDOR` (`COD_TIPO_CONTROL` 34, con lupa), en una
   fila nueva del tab Comprobante.
2. **Nuevo checkbox `CHECK_CUIT`**: habilita/deshabilita el control `CUIT`, análogo a
   `CHECK_PROVEEDOR_CHANGE`. Es **excluyente** con `CHECK_PROVEEDOR` — tildar uno destilda y
   deshabilita el otro (ambos alimentan el mismo parámetro final, no tiene sentido tener los dos
   activos a la vez). Requiere ajustar también `CHECK_PROVEEDOR_CHANGE` para destildar `CHECK_CUIT`.
3. **Nuevo webservice** (`DATASET_PROCEDURE`, sin DDL): envuelve
   `PROC_GET_PROVEEDORES_X_CUIT(@CUIT_ENTRA, @SOLO_HABILITADOS)`. `SOLO_HABILITADOS` se asume `1`
   por defecto (a confirmar si corresponde lo contrario).
4. **Evento nuevo en `CUIT`** (blur o Enter): ejecuta el webservice anterior.
   - **1 resultado** → autocompleta `$("#PROVEEDOR").val(RAZON_SOCIAL)` y
     `COD_PROVEEDOR = resultado.COD_PROVEEDOR` — mismo efecto que hoy logra elegir en el modal.
   - **0 resultados** → `BSAlert` avisando que no se encontró proveedor con ese CUIT.
   - **>1 resultado** (CUIT no es `UNIQUE`) → abre `BrowsersJKMT.Iniciar('getProveedoresXCuit', {CUIT_ENTRA: ...,
     SOLO_HABILITADOS: ...}, callback)` ya prefiltrado, para que el usuario elija entre esos.
5. **Evento `CLICKBUSCAR` del control `CUIT`**: abre el mismo browser `getProveedoresXCuit` (permite
   buscar manualmente por CUIT parcial y elegir de una lista, igual que hoy hace `PROVEEDOR` con
   `BrowserProveedores`).
6. **Dependencias a linkear** (con confirmación explícita antes de linkear, según protocolo):
   webservice nuevo + browser `getProveedoresXCuit`. De paso, evaluar si declarar también
   `BrowserProveedores` (dependencia faltante detectada, preexistente al pedido).

**Nada de esto toca**: `PROC_GET_COMP_PROVEEDORES_FIL` (el filtro de comprobantes sigue recibiendo
`COD_PROVEEDOR_ENTRA` como siempre), `BrowserProveedores`, ni ningún DDL de tabla o procedure
existente.

## Próximos pasos

- Confirmar el valor por defecto de `SOLO_HABILITADOS` en el nuevo webservice.
- Crear change de OpenSpec con este diseño (proposal/specs/tasks) cuando se decida avanzar.
- Evaluar cargar una tarea de desarrollo (`crear-tarea-dev`) una vez definido el alcance.

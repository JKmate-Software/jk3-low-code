# Design

## Context

Ver proposal.md (Why). Estado actual relevado en DESARROLLO y en plenitud-prod (solo lectura):

- `PROC_DET_REM_CIRCUITOS_COMPRAS` (igual en DESARROLLO y en Plenitud) recorre, por cada tramo de
  `DET_CIRCUITOS_MODELOS` con `COD_PROCESO_HASTA = :COD_PROCESO_SISTEMA` donde el usuario tiene
  `ESTACIONES_PROCESO_EJECUTA`, los renglones de las OC de la sucursal que pasaron por el proceso desde del
  tramo. Filtra siempre `D.COD_USUARIO_AUTORIZO IS NOT NULL`.
- El JS de DESARROLLO es más nuevo que el de Plenitud (FORM_SCRIPTS mod 498 contra el de Plenitud), pero
  tiene el mismo defecto: `cargarDatosEnGrilla` (evento 1030, FORM_SCRIPTS) devuelve `"Error"` cuando el
  webservice no trae filas, y FORM_ONLOAD (1000) muestra "Ocurrió un error al intentar cargar las ordenes de
  compras." ante cualquier valor distinto de `""`.
- `PROC_SET_DET_REM_CIRC_COMPRAS` y `PROC_REMITIR_ORDENES_COMPRA` no leen `COD_USUARIO_AUTORIZO`: remitir una
  OC sin autorizar no requiere más cambios.
- Comparación de los SP del circuito de remisión (hash y fuente de `RDB$PROCEDURES`, 2026-12-02):

  | SP | DESARROLLO vs honduras / tepic-prod / plenitud-prod |
  |---|---|
  | `PROC_DET_REM_CIRCUITOS_COMPRAS` | Igual a honduras y tepic. Plenitud: filtro de `TIPOS_COMP_USUARIOS_ASIG` en el `ON` en vez del `WHERE` (INNER JOIN, mismo resultado) |
  | `PROC_GET_DET_CIRCUITOS_COMPRAS` | **Distinto**: los tres clientes (idénticos entre sí) devuelven `UNIDAD_STOCK`, `UNIDAD_COMPRA`, `CLAVE_UNIDAD_STOCK`, `CLAVE_UNIDAD_COMPRA` en vez de `UNIDAD` |
  | `PROC_REMITIR_ORDENES_COMPRA` | Solo una línea en blanco |
  | `PROC_SET_DET_REM_CIRC_COMPRAS`, `PROC_DEL_FILTRO_CBTE_CIRCUITO`, `TIPOS_COMP_USUARIOS_ASIG` | Iguales |

## Goals / Non-Goals

**Goals:** que la remisión liste las OC de circuitos sin paso de autorización previo, y que "no hay OC" no se
presente como error.

**Non-Goals:** tocar la configuración de circuitos/usuarios, revertir la autorización automática que soporte
configuró, cambiar el grabado de la OC, ni el comportamiento ante grilla vacía en `AUT_NOTA_PEDIDO` /
`AUT_ORDEN_COMPRA`.

## Decisions

### 1. Criterio: el proceso desde del tramo que llega a la remisión

Se exige la autorización si `PROCESOS.ES_PROCESO_AUTORIZACION = 1` para `COD_PROCESO_SISTEMA_DESDE` (el
`COD_PROCESO_DESDE` del tramo que llega a la remisión). El flag se calcula una vez por tramo, antes del FOR
interno, con un `SELECT ... INTO` sobre `PROCESOS` (`COALESCE(..., 0)`), y el filtro queda:

```sql
AND (:EXIGE_AUTORIZACION = 0 OR D.COD_USUARIO_AUTORIZO IS NOT NULL)
```

Nueva variable local `EXIGE_AUTORIZACION SMALLINT`. Firma, `RETURNS` y el resto del cuerpo, sin cambios.

Resultado sobre los modelos de Plenitud con tramo a la remisión:

| Modelos | Desde | ¿Autorización? | Efecto |
|---|---|---|---|
| 22, 23, 37, 38 | 31 Autorización de OC | Sí | Sin cambios |
| 24 | 64 Autorización OC Tecnología | Sí | Sin cambios |
| 27 | 30 Orden de compra | No | Lista OC sin autorizar (corrige el ticket) |
| 25 a 35 (salvo 27) | 29 Orden Compra Masiva | No | Lista OC sin autorizar (hoy sin OC históricas) |

**Alternativa descartada: "el modelo tiene algún proceso de autorización".** Mantendría la exigencia en los
modelos 25 a 35, donde la autorización es de la nota de pedido (35 → 37 → 29) y no de la OC. Si la OC masiva
no carga `COD_USUARIO_AUTORIZO`, esos circuitos tendrían el mismo bloqueo. El paso inmediato anterior es lo
que el circuito dice que tiene que pasar antes de remitir.

**Alternativa descartada: quitar el filtro de autorización.** Dejaría remitir OC pendientes de autorización en
los circuitos que sí la tienen (37 tiene 20 renglones sin autorizar pendientes en Plenitud).

### 2. Sin contrato RESULTADO/MENSAJE_ERROR ni WHEN

El SP es existente y conserva su contrato (`SEMI_ORDEN_COMPRA_FILTRO`). No se agrega `WHEN ... DO`
(convenciones Firebird). Se suma el encabezado de comentario (Nombre / Descripción / Última modificación).

### 3. JS: valor de retorno distinto para "sin datos"

En `cargarDatosEnGrilla` (FORM_SCRIPTS, 1030), el `else` de `resultados.length > 0` pasa a devolver
`"SIN_DATOS"` en lugar de `"Error"`. En FORM_ONLOAD (1000), rama del filtro de Tareas Pendientes, después de
llamar a `cargarDatosEnGrilla`:

- Si `param_modalidad == 'REM_ORDEN_COMPRA'` y `resultado == "SIN_DATOS"`: `BSAlert("No hay órdenes de
  compra pendientes de remitir para el perfil y filtro seleccionados.")` y se sigue como en el caso exitoso
  (`resultado = ""`, luego `borrarFiltrosTablaTempFiltro()`), con un comentario que diga que sin datos es un
  caso válido.
- Cualquier otro valor distinto de `""` sigue en el `else` actual: `AUT_NOTA_PEDIDO` / `AUT_ORDEN_COMPRA`
  conservan el mensaje de siempre.

Antes de cambiar el retorno, revisar en FORM_SCRIPTS y en los eventos de control del formulario que ninguna
otra llamada compare contra `"Error"`. Si alguna lo hace, se ajusta para que trate `"SIN_DATOS"` igual.

**Alternativa descartada: resolver todo en FORM_ONLOAD sin tocar `cargarDatosEnGrilla`.** `"Error"` hoy solo
significa "sin filas" (los errores del webservice ya se muestran en su callback), pero el nombre engaña. Un
valor explícito deja claro el caso.

No se borra código: lo reemplazado se comenta con fecha, según la convención JS del IDE.

### 4. Alinear `PROC_GET_DET_CIRCUITOS_COMPRAS` con los clientes

Se trae a DESARROLLO la versión de honduras/tepic-prod/plenitud-prod tal cual (cuerpo sin comentarios
agregados, para que el fuente coincida): la salida `UNIDAD VARCHAR(30)` se reemplaza por `UNIDAD_STOCK`,
`UNIDAD_COMPRA`, `CLAVE_UNIDAD_STOCK` y `CLAVE_UNIDAD_COMPRA` (`VARCHAR(20)`), con `LEFT JOIN` a `UNIDADES` por
`COD_UNIDAD_STOCK` y `COD_UNIDAD_COMPRA` (la clave cae a la descripción si no tiene `CLAVE_UNIDAD`). Las
grillas `ORDENES_COMPRAS` de 1002011559, 1002011641 y 1002011643 ya tienen esas columnas; el único consumidor
es `getDetCircuitosComprasFormAutNotComp` y ninguna grilla lee `UNIDAD` de él. La trazabilidad va en el
encabezado del script, fuera del cuerpo.

**Alternativa descartada: conservar también `UNIDAD`.** Sería compatible con un consumidor que no existe, y
dejaría DESARROLLO distinto de los clientes, que es lo que se busca evitar.

## Risks / Trade-offs

- [Riesgo] Un cliente con un circuito Orden de compra → Remisión que contaba con el filtro para no remitir OC
  sin autorizar empieza a verlas. → Ese circuito no tiene paso de autorización: el circuito modelado manda.
  Queda en el mensaje de cierre del ticket y en el comentario de la tarea.
- [Riesgo] El formulario de Plenitud tiene una versión de JS más vieja que DESARROLLO. → El cambio de JS se
  hace en DESARROLLO; el pase a Plenitud se coordina con su versión (fuera de este change). El cambio de SP
  corrige solo el bug del ticket, sin depender del JS.
- [Trade-off] `ES_PROCESO_AUTORIZACION` es configuración por base: si en un cliente está mal cargado, el
  filtro sigue a la configuración.

## Migration Plan

1. Rollback: `extract_ddl` de los dos SP actuales a `db-scripts/autorizacion_nota_pedido/rollback/`.
2. Aplicar `db-scripts/autorizacion_nota_pedido/pendientes/proc-det-rem-circuitos-compras.sql` y
   `proc-get-det-circuitos-compras.sql` en DESARROLLO (un solo ok del programador para el grupo, vía
   `jkmate-apply`).
3. Volver atrás: ejecutar los scripts de rollback (el webservice no se toca; `PROC_GET_DET_CIRCUITOS_COMPRAS`
   vuelve a devolver `UNIDAD`).

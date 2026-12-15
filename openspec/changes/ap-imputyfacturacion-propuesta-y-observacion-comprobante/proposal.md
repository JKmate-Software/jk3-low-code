## Why

En el formulario `1111111704-imputyfacturacion` (proceso `abm/imputyfacturacion`), el comprobante
que se genera al imputar y facturar queda con dos datos perdidos: `COMPROBANTES.COD_PROPUESTA`
siempre en NULL, y `COMPROBANTES.OBSERVACIONES` vacío de forma intermitente aunque el operador haya
cargado el texto. Son dos defectos independientes, ambos con la cadena de base de datos ya completa
y funcionando: lo que falla es el JS del formulario en un caso, y la derivación del dato en el otro.

## What Changes

- **`COMPROBANTES.OBSERVACIONES` deja de perderse.** Hoy la llamada a
  `PROC_UPD_OBSERVACIONES_COMPROB` (`FORM_SCRIPTS.js:2838`) se dispara con el 5º parámetro
  `asincrono` en `true` y es la única llamada asíncrona de todo el tramo post-facturación. El flujo
  sigue de largo hasta `location.reload(true)` (`:2940`), y si el operador acepta el alert de éxito
  antes de que vuelva la respuesta, el navegador cancela el request. La grabación pasa a completarse
  antes del reload, y un error de grabado pasa a ser visible para el operador en vez de perderse.
- **`COMPROBANTES.COD_PROPUESTA` deja de quedar en NULL.** `PROC_PROCESAR_PAGOS_YF` deriva la
  propuesta de las cuotas efectivamente imputadas (`SEMI_PAGOS_MOSTRADOR`, `SELECCION = 1`) en vez de
  depender del parámetro `@COD_PROPUESTA` que el formulario nunca completa. Si las cuotas
  seleccionadas pertenecen a una única propuesta, esa se graba; si pertenecen a más de una, se graba
  NULL.
- **`MOVIMIENTOS_FONDOS.COD_PROPUESTA` del movimiento de la corrida también queda con esa propuesta.**
  Es el mismo dato derivado y la misma regla del NULL, pero aplicada con independencia de que la
  corrida emita factura: el movimiento de fondo existe siempre, incluso en una imputación pura o en
  una corrida que solo genera NC/ND. Por eso la derivación se resuelve **antes** de la rama de
  facturación, y no dentro de ella. La columna ya existe y se llenaba por otros caminos — el
  formulario web es el que la dejó de completar.
- La firma de `PROC_PROCESAR_PAGOS_YF` **no cambia**: conserva sus 24 parámetros de entrada,
  incluido `@COD_PROPUESTA`, y sus mismos campos de salida. No es un cambio breaking para ningún
  consumidor.
- No se modifica ningún control del formulario: **no hay cambio visual** ni estructural.

### Fuera de alcance

- La guarda de `FORM_SCRIPTS.js:2832` exige la variable local `COD_TALONARIO_FC`, mientras el cuerpo
  dos líneas más abajo acepta también `ds[0].COD_TALONARIO_FACTURACION`. Al imputar contra cuotas ya
  facturadas no se emite factura nueva, `COD_TALONARIO_FC` queda `undefined` y no se entra al `if`.
  Es un defecto latente real, pero hoy coincide con lo que la capability vigente
  `imputyfacturacion/observacion-comprobante-factura` ya declara ("solo cuando el proceso
  efectivamente emite una factura"), así que **no se corrige acá**. Si el negocio quiere que la
  observación también alcance a una factura preexistente, es un cambio de requerimiento aparte y
  hay que definir antes si pisa o concatena el texto existente.
- No se tocan `PROC_UPD_OBSERVACIONES_COMPROB` ni `PROC_CREAR_FACT_DE_TALON_TRANS`: ambos ya hacen
  lo correcto.
- No se toca el formulario que graba el movimiento de fondo (el que el JS abre con
  `movFondo.FUNCION_DESPUES_GUARDAR = 'continuarMovimientoFondoGuardado'`). Ese formulario graba el
  movimiento **antes** de que exista la corrida, así que la propuesta se le agrega después, desde
  `PROC_PROCESAR_PAGOS_YF`, y no cambiando cómo se crea el movimiento.
- Una corrida cancelada con saldo a favor llega sin `COD_MOVIMIENTO_FONDO` y por eso no actualiza
  ningún movimiento: queda en NULL como hoy. Cubrir ese caso implicaría decidir si el movimiento del
  saldo a favor (`COD_MOVIMIENTO_FONDO_SALDO`) representa la corrida, y es una definición aparte.
- No se toca el flujo de mensajes de cliente ni de propuesta (`PROC_AGREGAR_MENSAJE_JK3_FUT`).
- No se mezcla con el change en curso `ap-imputyfacturacion-tipo-comp-cobro-relacionado`, que toca
  `XPROC_GET_TC_TAL` en otro flujo del mismo formulario.

## Capabilities

### New Capabilities

- `imputyfacturacion/propuesta-comprobante-generado`: resolución de la propuesta que se graba en
  `COMPROBANTES.COD_PROPUESTA` del comprobante emitido y en `MOVIMIENTOS_FONDOS.COD_PROPUESTA` del
  movimiento de fondo de la corrida, a partir de las cuotas efectivamente imputadas, con la regla de
  una única propuesta distinta para grabarla y NULL cuando hay más de una. La asociación al
  movimiento de fondo vale aunque la corrida no emita factura.

### Modified Capabilities

- `imputyfacturacion/observacion-comprobante-factura`: el requirement "Persistencia de la
  observación en el comprobante generado" cambia su comportamiento observable. Hoy sus escenarios
  solo exigen que se invoque el webservice de actualización; pasan a exigir que la grabación se
  complete antes de que el formulario recargue o muestre el alert de éxito, y que un error de
  grabado sea efectivamente visible para el operador. Los otros dos requirements de la capability
  (carga de la observación desde el modal reutilizado, limpieza del texto retenido) no cambian.

## Impact

**Código / formulario afectado**

- `JK3-ADA/Forms/1111111704-imputyfacturacion/eventos/1111111704-FORM_SCRIPTS.js` — función
  `continuarMovimientoFondoGuardado()`, bloque de las líneas 2832-2847 (invocación de
  `PROC_UPD_OBSERVACIONES_COMPROB`). Es un evento **ya existente**, así que se edita el `.js`
  directamente en `eventos/`, sin `crear_evento_*`.
- Ningún otro formulario se ve alcanzado.

**Tools MCP para el cambio estructural**

- Ninguna. No se crean, modifican, mueven ni eliminan controles ni columnas de grilla, así que no
  intervienen `crear_control` / `modificar_control` / `mover_control` / `eliminar_control` ni las
  tools de columnas. Igual aplica el protocolo obligatorio: tras la tanda de cambios, llamar
  `compilar_y_previsualizar` y esperar `exitoso: true` antes de verificar con una lectura fresca.
- `form.json` y `form.html` siguen siendo de solo lectura.

**Cambios de BD**

- `PROC_PROCESAR_PAGOS_YF`: se modifica su lógica interna (`CREATE OR ALTER`), sin cambiar la firma.
  Es DDL sobre un objeto que ya existe, es decir DDL destructivo: exige respaldo previo del estado
  actual en `db-scripts/imputyfacturacion/rollback/` antes de tocar nada, y el script va a
  `db-scripts/imputyfacturacion/pendientes/`, sin ejecutarse contra la base sin confirmación
  explícita del desarrollador.
- Son **dos scripts secuenciales** sobre el mismo procedure, no uno: el primero introduce la
  derivación dentro de la rama de facturación y resuelve `COMPROBANTES.COD_PROPUESTA`; el segundo
  sube esa derivación por encima de la rama y agrega el `UPDATE` del movimiento de fondo. Cada uno
  con su propio respaldo en `rollback/`, porque el segundo se aplica sobre el estado que dejó el
  primero, no sobre el original.
- Sin cambios de esquema: `COMPROBANTES.COD_PROPUESTA`, `COMPROBANTES.OBSERVACIONES`,
  `SEMI_PAGOS_MOSTRADOR.COD_PROPUESTA` y `MOVIMIENTOS_FONDOS.COD_PROPUESTA` ya existen. No se crean
  ni alteran tablas, columnas, índices, vistas ni triggers.
- Tabla leída de forma nueva por el procedure en el tramo de facturación: `SEMI_PAGOS_MOSTRADOR`
  (columnas `COD_PROPUESTA`, `SELECCION`, `COD_TRANSACCION`). Ya la recorre en su loop `PASO=2`, así
  que no es un acceso nuevo al modelo de datos.
- Tabla **escrita** de forma nueva por el procedure: `MOVIMIENTOS_FONDOS`, un `UPDATE` de la sola
  columna `COD_PROPUESTA` por clave primaria (`COD_MOVIMIENTO_FONDO`). El procedure ya leía esa
  tabla para resolver `COD_TAL_IMPUTACION`, pero no la escribía.

**Consumidores del objeto modificado (impacto medido)**

| Consumidor | Vía | Riesgo |
|---|---|---|
| `abm/imputyfacturacion` (este formulario) | webservice `setProcesarPagosYF` | MEDIO |

- `JKMT_DONDE_SE_USA('PROC_PROCESAR_PAGOS_YF', NULL, NULL, NULL)` devuelve únicamente ese consumidor.
- `RDB$DEPENDENCIES` no reporta ningún otro procedure, trigger ni vista que invoque
  `PROC_PROCESAR_PAGOS_YF`.
- El riesgo es MEDIO por la tabla de clasificación (cambia solo lógica interna, misma firma de
  parámetros y campos de resultado). No hay riesgo ALTO en este change.
- Dato de contexto para dimensionar la regla del NULL: de 21 corridas históricas con cuotas
  seleccionadas en `SEMI_PAGOS_MOSTRADOR`, ninguna mezcla propuestas distintas. El caso de
  múltiples propuestas es un salvavidas, no el caso común.

**Dependencias nuevas a declarar en `dependencias.json`**

- Ninguna. El change no incorpora ningún webservice, browser ni reporte que el formulario no use ya.

**Trazabilidad**

- Sin ticket de soporte JKmate asociado: el problema se reportó directamente, sin reclamo cargado.
- Hay una tarea de desarrollo cargada en JKmate para APELAEZ (Desarrollo, prioridad 1, 4 hs) con
  este mismo análisis. Su `COD_ASIGNACION_JK3` todavía no aparece en el listado de tareas del
  desarrollador, así que no hay número que linkear acá.

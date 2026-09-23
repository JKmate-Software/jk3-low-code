## Context

Ver `proposal.md` — Why. Lo que importa acá para elegir el enfoque:

- La cadena de persistencia en base de datos ya está completa en los dos defectos.
  `PROC_PROCESAR_PAGOS_YF` recibe `@COD_PROPUESTA` y se lo pasa a
  `PROC_CREAR_FACT_DE_TALON_TRANS`, que hace el `INSERT INTO COMPROBANTES (… COD_PROPUESTA …)`.
  `PROC_UPD_OBSERVACIONES_COMPROB` hace el `UPDATE COMPROBANTES SET OBSERVACIONES` por
  `COD_TALONARIO` + `NRO_COMPROBANTE` y devuelve `RESULTADO` / `MENSAJE_ERROR`. Ninguno de los dos
  necesita cambios.
- El tramo post-facturación de `continuarMovimientoFondoGuardado()` es sincrónico de punta a punta
  salvo una sola llamada. `PROC_UPD_DTS_CLIENTE_COMPRO` se invoca de forma bloqueante y su resultado
  se evalúa en línea; `PROC_UPD_OBSERVACIONES_COMPROB` es la excepción, con callbacks y el 5º
  parámetro `asincrono` en `true`. Ese tramo termina en `location.reload(true)`, disparado desde el
  callback del `BSAlert` de éxito.
- La grilla de cuotas del formulario no expone `COD_PROPUESTA` en ninguna columna, así que el JS no
  tiene de dónde leer la propuesta de las cuotas seleccionadas sin agregar una consulta nueva.
  `SEMI_PAGOS_MOSTRADOR`, en cambio, ya tiene `COD_PROPUESTA` en cada fila y ya la recorre el propio
  `PROC_PROCESAR_PAGOS_YF` en su loop `PASO=2`.
- `MOVIMIENTOS_FONDOS.COD_PROPUESTA` ya existe y **no es un campo muerto**: se llenaba por otros
  caminos. Para el mismo cliente `1061588`, el movimiento `894739` (2026-08-19) tiene la propuesta
  `1133686`, mientras que el `909331` de la corrida `57` quedó en NULL. Lo que dejó de completarlo es
  este flujo del formulario web, no un cambio de modelo.
- El movimiento de fondo lo graba **otro formulario**, el que el JS abre pasándole
  `movFondo.FUNCION_DESPUES_GUARDAR = 'continuarMovimientoFondoGuardado'`. Cuando ese formulario
  guarda, la corrida todavía no existe: lo único disponible ahí sería la propuesta del buscador.
  `PROC_PROCESAR_PAGOS_YF` recibe después ese movimiento en `:COD_MOVIMIENTO_FONDO` y ya lo lee
  (líneas 188-211 del cuerpo original, para resolver `COD_TAL_IMPUTACION`), pero no lo escribe.
- Restricción del repo: modificar `PROC_PROCESAR_PAGOS_YF` es DDL sobre un objeto existente. No se
  ejecuta contra la base sin confirmación explícita del desarrollador, y exige respaldo previo del
  estado actual.

## Goals / Non-Goals

**Goals:**

- Que el resultado del guardado de la observación no dependa del tiempo de reacción del operador.
- Que `COMPROBANTES.COD_PROPUESTA` y `MOVIMIENTOS_FONDOS.COD_PROPUESTA` tengan una única fuente de
  verdad, la misma para los dos, y que esa fuente sea el dato real de las cuotas imputadas.
- Mantener el cambio contenido: sin tocar la firma de ningún objeto, sin agregar dependencias
  nuevas al formulario, sin cambio visual.

**Non-Goals:**

- No se rediseña el tramo post-facturación de `continuarMovimientoFondoGuardado()`. Se corrige la
  única llamada que rompe su invariante de secuencialidad, no se reordena el resto.
- No se unifica el estilo de invocación de webservices del formulario. Conviven llamadas
  bloqueantes y con callbacks en otros tramos, y normalizarlas excede este change.
- No se agrega un aviso al operador cuando la corrida mezcla propuestas. La regla de negocio es
  grabar NULL en silencio; advertirlo sería comportamiento nuevo, no una corrección.

## Decisions

### 1. La observación se graba de forma bloqueante, en la misma llamada

**Decisión:** pasar el 5º parámetro `asincrono` de `WebserviceJKMT.Ejecutar` a `false` en la
invocación de `PROC_UPD_OBSERVACIONES_COMPROB`, conservando los callbacks de éxito y de error tal
como están (el de error ya hace `BSAlert(dsObs[0].MENSAJE_ERROR)`).

*Por qué.* Es el cambio mínimo que restablece el invariante que el resto del tramo ya cumple: cada
paso posterior a la facturación termina antes de que arranque el siguiente, y el `reload` es el
último. Además hace que el `BSAlert` del callback de error llegue a dibujarse, que es la mitad del
defecto reportado ("falla en silencio").

*Alternativa considerada — migrar la llamada a `CallWebService`.* Es lo que usa el resto del tramo y
a primera vista sería lo más consistente. Se descarta: `convenciones-jkmate:jk3-javascript-conventions`
marca explícitamente que `CallWebService` "no está confirmado si es azúcar sintáctico oficial o un
wrapper propio de ese formulario — verificar con el equipo antes de recomendarlo como forma
estándar", mientras que `WebserviceJKMT.Ejecutar(nombre, params, ok, error, asincrono)` sí es la
forma estándar confirmada. No conviene propagar una API dudosa para corregir un bug.

*Alternativa considerada — conservar la llamada asíncrona y mover `ContinuarConReport()` y el
`BSAlert` final dentro del callback de éxito.* Funciona y no bloquea la UI, pero obliga a duplicar
el tramo de cierre en dos ramas (con observación y sin observación) o a reestructurar el final de la
función, que es justamente lo que este change declara como no-goal. Queda como opción válida si en
la implementación aparece una razón concreta para no bloquear.

### 2. La propuesta se resuelve en el procedure, no en el JS

**Decisión:** `PROC_PROCESAR_PAGOS_YF` deriva la propuesta de `SEMI_PAGOS_MOSTRADOR` (filas con
`SELECCION = 1` de la `COD_TRANSACCION` de la corrida) antes de invocar
`PROC_CREAR_FACT_DE_TALON_TRANS`.

*Por qué.* Es donde está el dato. La regla de negocio ("la propuesta de la cuota") solo puede
evaluarse sobre las cuotas efectivamente seleccionadas, y esa información vive en la tabla de
staging que el procedure ya recorre. Resolverlo en el JS exigiría agregarle al formulario una
consulta nueva solo para recuperar un dato que el procedure tiene a mano, y dejaría dos lugares que
deben mantenerse de acuerdo sobre qué cuenta como "cuota imputada".

*Alternativa considerada — completar `dts.COD_PROPUESTA` en el JS desde la global `codPropuesta`.*
Es el fix de una línea y sería lo más directo, pero graba la propuesta del **buscador**, no la de las
cuotas. Si el operador busca por una propuesta y después imputa cuotas de otra propuesta del mismo
cliente, el comprobante queda con un dato incorrecto. Además solo funciona cuando la búsqueda pasó
por el browser de propuesta. Se descarta por ser la fuente equivocada, no por ser difícil.

*Alternativa considerada — exponer `COD_PROPUESTA` como columna de la grilla de cuotas y calcular el
distinct en el JS.* Implica cambio estructural en el formulario (columna nueva) para un dato que el
operador no necesita ver, y deja la regla de negocio del lado del cliente.

### 3. El procedure siempre deriva, e ignora el parámetro de entrada

**Decisión:** la derivación no queda condicionada a que `@COD_PROPUESTA` llegue NULL. El parámetro
se conserva en la firma por compatibilidad, pero deja de decidir el valor grabado.

*Por qué.* Dejar viva la rama del parámetro significa que `COMPROBANTES.COD_PROPUESTA` tendría dos
fuentes de verdad según lo que el llamador haya mandado, y que un llamador futuro podría volver a
grabar una propuesta que no corresponde a las cuotas sin que nadie lo note. Hoy además esa rama
está muerta en la práctica: el único consumidor nunca completa el parámetro.

*Alternativa considerada — derivar solo cuando el parámetro llega NULL.* Es más conservador y no
cambia el comportamiento para un llamador que sí mande el valor. Se descarta porque el único
consumidor existente es este formulario, que nunca lo manda: la rama del parámetro no protege a
nadie real y sí reintroduce la ambigüedad.

### 4. El movimiento de fondo se actualiza desde el procedure, después de creado

**Decisión:** `PROC_PROCESAR_PAGOS_YF` hace un `UPDATE MOVIMIENTOS_FONDOS SET COD_PROPUESTA` por
`COD_MOVIMIENTO_FONDO` con el mismo valor derivado, y la derivación **sube por encima** de la rama
`IF (:FACTURAR = 1)`: pasa a resolverse junto al bloque `-- Guardo el movimiento de fondos al inicio`,
que ya corre antes de la generación de NC/ND y de la factura.

*Por qué.* El movimiento de fondo existe en toda corrida, también en las que no emiten factura. Si la
derivación quedara dentro de la rama de facturación, una imputación pura dejaría el movimiento en
NULL sin razón de negocio. Subirla no cambia nada para el comprobante —en ese punto
`:COD_PROPUESTA_CUOTAS` ya está resuelto y el valor que llega a `PROC_CREAR_FACT_DE_TALON_TRANS` es el
mismo—, y deja una sola derivación alimentando los dos destinos, que es justamente lo que pide el goal
de la única fuente de verdad.

*Por qué desde el procedure y no desde quien crea el movimiento.* El formulario del movimiento de
fondo graba antes de que la corrida exista; ahí lo único disponible sería la propuesta del buscador,
la misma fuente equivocada que la Decisión 2 ya descartó. El procedure, en cambio, ya tiene el
movimiento a mano y ya lo lee.

*Alcance deliberado — solo `:COD_MOVIMIENTO_FONDO`.* Una corrida cancelada con saldo a favor llega
sin ese parámetro y el procedure cae en `:COD_MOVIMIENTO_FONDO_SALDO` para resolver
`COD_TAL_IMPUTACION`. Se evaluó actualizar `COALESCE(:COD_MOVIMIENTO_FONDO, :COD_MOVIMIENTO_FONDO_SALDO)`
y se descartó: el movimiento del saldo a favor no es el movimiento de esta corrida, y asumir que lo
representa sería una definición de negocio que nadie pidió. En ese caso no se actualiza nada y el
campo queda en NULL, igual que hoy.

### 5. Alcance del respaldo previo

**Decisión:** antes de tocar `PROC_PROCESAR_PAGOS_YF` se extrae su definición actual byte-exacta a
`db-scripts/imputyfacturacion/rollback/`, y el script del cambio va a
`db-scripts/imputyfacturacion/pendientes/`. Esto vale **una vez por script**, no una vez por change:
como son dos `CREATE OR ALTER` secuenciales sobre el mismo procedure, cada uno necesita su propio
respaldo, porque el segundo se aplica sobre el estado que dejó el primero.

*Por qué.* Es un `CREATE OR ALTER` sobre un procedure de 36.803 caracteres que concentra todo el
proceso de imputación y facturación. Es DDL destructivo por definición: si el `ALTER` sale mal, la
única forma barata de volver es tener la versión anterior tal cual estaba. Extraerla después de
haber ejecutado el cambio ya no sirve.

*Ojo con el encoding.* El cuerpo trae 3 caracteres acentuados, y dos de ellos están en literales que
se comparan contra datos (`WHERE TIPO_SALIDA_CARGO='Imputación'`). Los archivos se guardan en
latin-1; reguardarlos como UTF-8 rompe esas comparaciones. La verificación de que el respaldo quedó
bien es contar los caracteres del cuerpo contra `RDB$PROCEDURE_SOURCE`.

## Risks / Trade-offs

- **La llamada bloqueante congela la UI mientras dura el `UPDATE`.** → El procedure hace un único
  `UPDATE` por clave primaria (`COD_TALONARIO` + `NRO_COMPROBANTE`), sin joins ni recorridos; el
  costo es despreciable frente al `setProcesarPagosYF` bloqueante que el mismo tramo ya ejecuta unos
  pasos antes. Si en la implementación se midiera una demora perceptible, la alternativa de mover el
  cierre al callback de éxito (Decisión 1) queda disponible sin rehacer el análisis.
- **La regla del NULL puede sorprender a un operador que imputa cuotas de varias propuestas.** →
  El comprobante y el movimiento de fondo quedan sin propuesta y no hay aviso. Es la regla pedida
  explícitamente, y el dato histórico la respalda: de 21 corridas con cuotas seleccionadas, ninguna
  mezcla propuestas. Si apareciera el caso con frecuencia, agregar una advertencia es un change
  posterior, no un ajuste silencioso de este.
- **El `UPDATE` pisa la propuesta que el movimiento de fondo pudiera traer de antes.** → En este
  flujo llega siempre en NULL, porque el formulario que lo graba no la completa. Pero si otro camino
  llegara a crear el movimiento ya con propuesta, este `UPDATE` la reemplaza por la derivada de las
  cuotas. Es consistente con el goal de una única fuente de verdad —la propuesta de las cuotas gana
  siempre—, pero conviene tenerlo presente si en el futuro alguien completa ese campo antes.
- **Se modifica el procedure central del proceso de imputación y facturación.** → El impacto medido
  lo acota: `JKMT_DONDE_SE_USA` y `RDB$DEPENDENCIES` coinciden en que el único consumidor es el
  webservice `setProcesarPagosYF` de este mismo formulario, y la firma no cambia (riesgo MEDIO, sin
  consumidores de riesgo ALTO). Sumado al respaldo previo en `rollback/`, la ventana de daño queda
  contenida a este formulario y es reversible.
- **El defecto latente de la guarda de `:2832` sigue vivo.** → Queda documentado en
  `proposal.md` — Fuera de alcance, con la condición que habría que definir antes de corregirlo
  (si la observación pisa o concatena el texto de una factura preexistente). No se corrige de paso
  para no cambiar en silencio un requerimiento que la capability vigente declara de otra manera.

## Migration Plan

1. Extraer el estado actual de `PROC_PROCESAR_PAGOS_YF` a `db-scripts/imputyfacturacion/rollback/`
   **antes de cualquier otra cosa**.
2. Escribir el primer script (propuesta en el comprobante) en
   `db-scripts/imputyfacturacion/pendientes/` y mostrarlo al desarrollador. No ejecutarlo sin su
   confirmación explícita.
3. Aplicado el script y confirmado por el desarrollador, moverlo a
   `db-scripts/imputyfacturacion/aplicados/` con prefijo `AAAAMMDD-`, y ponerle al respaldo el mismo
   prefijo y nombre base, dejándolo en `rollback/`.
4. Editar el JS del evento existente en `eventos/` y correr `compilar_y_previsualizar`, esperando
   `exitoso: true` antes de verificar con una lectura fresca.
5. Repetir 1-3 para el segundo script (propuesta en el movimiento de fondo), extrayendo el respaldo
   del estado que dejó el primero, no del original.

**Rollback:** ejecutar el script de `rollback/` que corresponda para restaurar la definición previa
del procedure, y revertir la edición del `.js` por control de versiones. Los cambios de BD y el de JS
son independientes: si solo falla uno, se revierte solo ese. Los dos scripts de BD, en cambio, están
encadenados: volver al estado original exige el respaldo del primero, no el del segundo.

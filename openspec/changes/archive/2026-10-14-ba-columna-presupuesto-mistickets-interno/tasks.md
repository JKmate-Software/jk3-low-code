## 1. Backend: TIENE_PRESUPUESTO_RECHAZADO en PROC_GET_TICKETS_ADMIN_PORTAL

- [x] 1.1 Confirmar contra el modelo de datos real (`query_database`/`extract_ddl` sobre
      `RECLAMOS_COMPROBANTES`, o revisar si existe otra columna de estado) qué valor/condición de
      `RECLAMOS_COMPROBANTES.APROBADO` identifica un presupuesto "rechazado/cancelado" (se asume
      `APROBADO = 0`, pero debe confirmarse antes de escribir el script) y verificar manualmente
      cruzando con al menos un ticket real que tenga un presupuesto en ese estado.
      **Confirmado**: `extract_ddl` sobre `PROC_RECH_PRES_TICKET_PORTAL` (el procedure que rechaza un
      presupuesto desde el portal) hace `UPDATE RECLAMOS_COMPROBANTES SET APROBADO = 0 ...` -- mismo
      patrón `NULL`=pendiente/`1`=aprobado ya usado en `PROC_GET_TICKETS_ADMIN_PORTAL`, sin
      ambigüedad (no hay CHECK constraint, pero el código fuente de la única vía de rechazo es
      explícito). No se pudo cruzar con un ticket real en `DESARROLLO`: `RECLAMOS_COMPROBANTES` solo
      tiene 4 filas, las 4 con `APROBADO IS NULL` (sin ningún rechazado/aprobado todavía en esta
      instancia) -- se usó como evidencia el código fuente del procedure en vez de datos de muestra.
- [x] 1.2 Escribir el script de alteración del procedure en
      `db-scripts/misTicketsInterno/pendientes/agregar-tiene-presupuesto-rechazado.sql`
      (`ALTER PROCEDURE PROC_GET_TICKETS_ADMIN_PORTAL`, agregando `TIENE_PRESUPUESTO_RECHAZADO
      SMALLINT` con el mismo patrón `EXISTS` que `TIENE_PRESUPUESTO_PENDIENTE`/
      `TIENE_PRESUPUESTO_APROBADO`, usando el valor confirmado en 1.1) y verificar que el script
      preserva todos los parámetros y columnas de salida ya existentes del procedure.
- [x] 1.3 Pedir confirmación explícita al desarrollador para ejecutar el script (o que lo ejecute
      él) contra la base de `DESARROLLO`; una vez aplicado, mover el archivo a
      `db-scripts/misTicketsInterno/aplicados/<AAAAMMDD>-agregar-tiene-presupuesto-rechazado.sql`
      y verificar con `query_database` que `PROC_GET_TICKETS_ADMIN_PORTAL` devuelve
      `TIENE_PRESUPUESTO_RECHAZADO` en un ticket con un presupuesto rechazado real.
      **Aplicado**: el desarrollador confirmó haberlo ejecutado manualmente contra `DESARROLLO`.
      `extract_ddl` confirma que `PROC_GET_TICKETS_ADMIN_PORTAL` ya expone `TIENE_PRESUPUESTO_RECHAZADO`
      idéntico al script, y una llamada de prueba devuelve el flag en 0/1 según corresponda. Movido a
      `db-scripts/misTicketsInterno/aplicados/20261014-agregar-tiene-presupuesto-rechazado.sql`. No
      hay todavía un ticket real con presupuesto rechazado en `DESARROLLO` para verificar el caso `=1`
      end-to-end (ver nota de 1.1).

## 2. Grilla: columna PRESUPUESTO y reordenamiento

- [x] 2.1 Usar la tool MCP `agregar_columna_grilla` sobre `CONTROL_GRID_17042216` para crear la
      columna `PRESUPUESTO` (campo `PRESUPUESTO`, construido en JS -- ver sección 3), ubicada
      entre `ULTIMA AGENDA` (`CONTROL_GRID_17042216_12`) y `ACTUALIZADO`
      (`CONTROL_GRID_17042216_6`), y verificar que la tool devuelve éxito con el nuevo ID de
      columna.
      **Hecho**: `agregar_columna_grilla` devolvió `ordenColumna 13` → `CONTROL_GRID_17042216_13`.
      `modificar_columna_grilla` la configuró con `CAMPO`/`TITULO` = `PRESUPUESTO`.
- [x] 2.2 Usar la tool MCP `mover_columna_grilla` para que el orden final de columnas termine en
      `... , ULTIMA AGENDA, PRESUPUESTO, ACTUALIZADO`, y verificar el orden resultante con
      `compilar_y_previsualizar` + lectura fresca de `form.json` (buscar puntualmente
      `CONTROL_GRID_17042216` en vez de listar el árbol completo).
      **Nota de implementación**: este formulario no tiene una tool `mover_columna_grilla` -- el
      reordenamiento de columnas de grilla se hace vía `modificar_columna_grilla` seteando la
      propiedad `POSICION` (ver `skills/add_column.md`), que es el mecanismo real documentado para
      este formulario. Se fijó `PRESUPUESTO` en `POSICION 10` y se corrieron `ACTUALIZADO` (11),
      `FECHA_ULTIMA_ACTUALIZACION` oculta (12), `FECHA_CREACION` oculta (13) y `ACCIONES` (14) un
      lugar para abrir hueco. Verificado con `compilar_y_previsualizar` (`exitoso: true`) +
      `obtener_estado_formulario` (el `form.json` local en disco no reflejaba el cambio recién
      compilado -- VFS sin refrescar -- así que se usó la tool en vez de la lectura de archivo).

## 3. JS: contenido de la columna PRESUPUESTO (armarFilasGrilla)

- [x] 3.1 En `eventos/170421179-FORM_SCRIPTS.js`, agregar un helper (ej.
      `armarHtmlPresupuesto(el, modoReducido)`) que, a partir de
      `TIENE_PRESUPUESTO_PENDIENTE`/`TIENE_PRESUPUESTO_APROBADO`/`TIENE_PRESUPUESTO_RECHAZADO` de
      la fila cruda, devuelva el HTML de hasta 3 dots (modo reducido: amarillo=pendiente,
      verde=aprobado, rojo=rechazado, cada uno con tooltip Bootstrap indicando el estado) o el
      texto apilado equivalente ("Pendiente"/"Aprobado"/"Rechazado", modo normal), omitiendo el
      dot/línea de cualquier estado cuyo flag sea falso -- reusar `escaparAtributoHtml` ya
      definido en el archivo para los tooltips.
- [x] 3.2 Setear `el.PRESUPUESTO = armarHtmlPresupuesto(el, modoReducido)` dentro de
      `armarFilasGrilla` (mismo lugar donde se arma `el.AGENDA`) y verificar manualmente, en la
      instancia local, que un ticket con los 3 estados presentes muestra los 3 dots en modo
      reducido y las 3 líneas en modo normal, y que un ticket sin ningún presupuesto muestra la
      celda vacía.
      **Verificado manualmente por el desarrollador** (nota: el criterio final para "sin ningún
      presupuesto" cambió durante la implementación de "celda vacía" a "SIN ASIGNAR"/"-", a pedido
      explícito del desarrollador -- ver spec.md actualizado y nota en 6.1).

## 4. JS: prioridad de colores en el pintado de fila

- [x] 4.1 En `eventos/170421179-17042216-GRID_MISTICKETS_ONPINTARCELDA.js`, reemplazar el único
      `if (item.TIENE_PRESUPUESTO_PENDIENTE === 1)` por una cascada `if/else if` que resuelva un
      único color según la prioridad: pendiente (crema `#fffdf0`) > aprobado+rechazado combinados
      (naranja) > solo aprobado (verde) > solo rechazado (rojo) > ninguno (sin pintado),
      manteniendo una sola llamada a `FuncionesGrillas.pintarFila('GRID_MISTICKETS', <color>,
      fila)` dentro del `setTimeout(..., 0)` existente, y terminar el evento con `return valor;`
      (ya presente, no quitar).
- [x] 4.2 Verificar manualmente en la instancia local, con tickets reales o de prueba que cubran
      cada combinación (solo pendiente, pendiente + otro, solo aprobado, solo rechazado,
      aprobado + rechazado sin pendiente, y ninguno), que el color de fila resultante coincide con
      la prioridad definida en `misTicketsInterno/fila-presupuesto-pendiente` (spec).
      **Verificado manualmente por el desarrollador.**

## 5. Compilación y verificación final

- [x] 5.1 Ejecutar `compilar_y_previsualizar` tras todos los cambios de estructura (sección 2) y
      confirmar `exitoso: true`.
      **Hecho**: `compilar_y_previsualizar(170421179)` → `exitoso: true`.
- [x] 5.2 Releer `form.json`/`form.html` en frío (buscar puntualmente `CONTROL_GRID_17042216` y
      sus columnas, no listar el árbol completo) y confirmar que `ACTUALIZADO` sigue siendo
      `CONTROL_GRID_17042216_6` y que el orden de columnas coincide con el definido en 2.2.
      **Hecho**: el `form.json` montado localmente no reflejó el cambio recién compilado (VFS sin
      refrescar), así que se usó `obtener_estado_formulario` como lectura fresca de respaldo (caso
      previsto por el protocolo). Confirmado: `ACTUALIZADO` sigue siendo `CONTROL_GRID_17042216_6`
      (ahora `POSICION 11`), y el orden de `POSICION` en `CONTROL_GRID_17042216` termina en
      `... ULTIMA AGENDA (9), PRESUPUESTO (10), ACTUALIZADO (11), FECHA_ULTIMA_ACTUALIZACION oculta
      (12), FECHA_CREACION oculta (13), ACCIONES (14)`.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Actualizar `playwright/specs/mistickets-interno.spec.js` (crearlo si no existe) agregando
      casos para: la columna `PRESUPUESTO` muestra solo los estados presentes de un ticket en
      vista normal y en vista reducida (dots vs. texto apilado), y el orden final de columnas
      (`... ULTIMA AGENDA, PRESUPUESTO, ACTUALIZADO`).
      **Hecho**: ya existía `playwright/specs/misTicketsInterno.spec.js` (camelCase, no
      `mistickets-interno.spec.js` -- se usó el archivo real del formulario en vez de crear un
      duplicado con otro nombre). Se agregaron los tests de orden de columnas y de contenido de la
      celda `PRESUPUESTO` en ambas vistas (incluye el caso sin ningún presupuesto: "SIN ASIGNAR"/"-"
      , ver nota del usuario más abajo). Se corrigió además un test preexistente ("un ticket con
      agenda...") que quedó en colisión de locator porque ahora 2 columnas (AGENDA y PRESUPUESTO)
      pueden mostrar "SIN ASIGNAR" en la misma fila.
- [x] 6.2 Agregar casos para la prioridad de pintado de fila (pendiente > aprobado+rechazado
      combinados > solo aprobado > solo rechazado > ninguno), verificando el color de fondo de la
      fila para cada combinación con datos de prueba controlados.
      **Hecho**: 4 tests nuevos (el 5to caso, solo pendiente, ya estaba cubierto por un test
      preexistente del change anterior). Corrida completa de `misTicketsInterno.spec.js` contra
      DESARROLLO (confirmado por el desarrollador antes de correrla): los 8 tests nuevos/corregidos
      de esta sección y de 6.1 pasan. 4 tests preexistentes y no relacionados a este change fallaron
      por timeouts/flakiness del entorno (filtro por unión de badges, color de badge ESTADO, overlay
      de scroll, switch Todos/Ninguno) -- no tocan PRESUPUESTO ni los archivos de este change.

## 7. Verificación manual

- [x] 7.1 Pedir confirmación del desarrollador (con captura de pantalla) de que, contra datos
      reales de `DESARROLLO`, el color naranja de la fila para la combinación
      aprobado+rechazado (sin pendiente) se ve como lo esperado -- es el único caso de color nuevo
      sin precedente visual en el formulario.
      **Confirmado por el desarrollador.**

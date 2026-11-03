## Context

Motivación en `proposal.md`. Estado actual relevante de `abm/actualizardatos` (1000110197):

```
FORM_ONLOAD → InicioFormulario()
   ├─ !PRJ_PROMED: oculta Provincia/Localidad y el DIV de Cancelar → CargarDatos()
   └─  PRJ_PROMED: configuracionPantallaPromed() → oculta todo CONTROL_FORM_10001708 → CargarDatos()

CargarDatos()     getDatosClienteXDoc → data[0] (ya trae NOMBRE_SOLO, NOMBRE_SOLO_DOS,
                  APELLIDO_SOLO, APELLIDO_MATERNO_SOLO) → hoy solo usa data[0].NOMBRE en #NOMBRE_

btnguardar → BTNGUARDAR_CLICK
   ├─ si !PRJ_TRELEW: validar()   (NOMBRE === "" sobre el nombre completo)
   └─ obtenervalores() → actClienteTelmed (16 parámetros, ya con ACTUALIZA_NOMBRES)
                         NOMBRE_SOLO = #NOMBRE_ (completo), APELLIDO_SOLO no se manda
```

Restricciones:
- **PROMED depende de `#NOMBRE_`**: oculta el panel, pero `CargarDatos()` llena `#NOMBRE_` y
  `obtenervalores()` lo manda. En el formulario no hay otro input de nombre.
- `CargarDatos()`, `validar()` y `obtenervalores()` son compartidos por las dos ramas. `botonGuardarClick`
  de `FORM_SCRIPTS` no está enganchado a `btnguardar`, pero también llama a `obtenervalores()`.
- `PROC_ACT_CLIENTE_TELEMED` con `ACTUALIZA_NOMBRES = 1` graba `NULLIF(TRIM(x), '')` en las dos
  partes opcionales; `NOMBRE_SOLO` y `APELLIDO_SOLO` los graba tal cual llegan.
- Los botones Guardar y Cancelar están en DIVs hijos de `CONTROL_FORM_10001708` con `ORDEN` 9 y 80. Hoy
  los controles de datos usan `ORDEN` 1 a 7.
- La convención JS pide omitir los nulos (`undefined`), no mandar `null`.

## Goals / Non-Goals

**Goals:**
- Que la rama no-PROMED edite y grabe las cuatro partes, y que guardar sin tocar el nombre lo deje
  igual.
- Cero diferencia observable en la rama PROMED.

**Non-Goals:**
- Corregir la rama PROMED, que tiene el mismo bug, o datos históricos.
- Reescribir `validar()`/`obtenervalores()` (variables implícitas, `alert`) más allá de lo necesario.

## Decisions

### D1. Controles nuevos; `NOMBRE_` se conserva y se oculta por JS
Reutilizar `NOMBRE_` como `NOMBRE_SOLO`, como en `registrocliente`, rompería PROMED: mandaría
`NOMBRE_SOLO = undefined`, o sea `NULL`. Se crean cuatro INPUT TEXT (`COD_TIPO_CONTROL` 1) dentro de
`CONTROL_FORM_10001708` y, en la rama no-PROMED de `InicioFormulario()`, se oculta el contenedor de
`NOMBRE_` con `$("#NOMBRE_").closest(".form-group").hide()`. La propiedad `VISIBLE` no está
implementada en la plataforma. En PROMED el panel entero ya queda oculto, así que los controles nuevos
no se ven sin tocar nada.

### D2. Todo el JS nuevo detrás de `!existePrecompilador("PRJ_PROMED")`
En `CargarDatos()`, `validar()` y `obtenervalores()`, lo nuevo va en un bloque condicionado y la rama
PROMED conserva su código actual. Alternativa descartada: arreglar `obtenervalores()` para las dos ramas
(pedido explícito del desarrollador: solo no-PROMED).

### D3. Enviar las cuatro partes con `ACTUALIZA_NOMBRES = 1`
Como los cuatro campos son editables, la bandera es necesaria para que vaciar el segundo nombre o el
apellido materno se grabe. Las opcionales vacías se mandan como `undefined` (convención: nulos
omitidos) y llegan `NULL`. Sin la bandera no se podrían vaciar.

### D4. `validarNombre()` separada y llamada también con `PRJ_TRELEW`
Se agrega a `FORM_SCRIPTS` `function validarNombre()`, que valida `NOMBRE_SOLO` y `APELLIDO_SOLO` con
`.trim()` y devuelve `true`/`false`. La llama `validar()` en la rama no-PROMED, en lugar del chequeo
actual `NOMBRE === ""`, que se deja comentado para esa rama y se conserva para PROMED. En
`BTNGUARDAR_CLICK`, con `PRJ_TRELEW` (que hoy saltea `validar()`) y sin `PRJ_PROMED`, se llama solo a
`validarNombre()`. Así Trelew valida el nombre sin activar las demás validaciones que hoy evita.

### D5. Filtro de teclado: copia de `configurarCampoNombre`
Se copia la función de `eventos/1000010177-FORM_SCRIPTS.js` (`registrocliente`). Filtra con
`keydown` + `input` por `event.key`, pasa a mayúsculas y cubre el pegado. No hay librería compartida
entre formularios. Se aplica a los cuatro selectores desde `InicioFormulario()` en la rama no-PROMED.
No se crean eventos `KEYDOWN` por control: serían cuatro casi iguales y no hay tool para borrarlos.

### D6. Layout por `ORDEN` + `RESPONSIVE` con `modificar_control`
Se reordenan los hermanos con `modificar_control` + `ORDEN`, no con `mover_control` (ver
`skills/move_control.md`). Orden final dentro de `CONTROL_FORM_10001708`:

| ORDEN | Control | RESPONSIVE |
|---|---|---|
| 1 | `NOMBRE_` (oculto por JS) | `col-md-8` (sin cambio) |
| 2 | `NOMBRE_SOLO` | `col-md-6` |
| 3 | `NOMBRE_SOLO_DOS` | `col-md-6` |
| 4 | `APELLIDO_SOLO` | `col-md-6` |
| 5 | `APELLIDO_MATERNO_SOLO` | `col-md-6` |
| 6 | `NRO_DOCUMENTO_` | `col-md-6` (sin cambio) |
| 7 | `FECHA_NACIMIENTO_` | `col-md-4` → `col-md-6` |
| 8 | `DIRECCION_` | `col-md-12` → `col-md-6` |
| 9 | `TELEFONO_` | `col-md-6` (sin cambio) |
| 10 | `EMAIL_` | `col-md-6` (sin cambio) |
| 11 | `EMAILREPITE_` | `col-md-6` (sin cambio) |
| 12 | `CONTROL_FORM_1117410906` (Guardar) | sin cambio (hoy 9) |
| 80 | `CONTROL_FORM_1117410907` (Cancelar) | sin cambio |

El DIV de Guardar pasa de 9 a 12 para no quedar entre los campos. En PROMED el panel está oculto, así
que el reordenamiento no le afecta.

### D7. Títulos y ayuda
Los títulos van sin dos puntos (`Primer Nombre`, `Segundo Nombre`, `Apellido Paterno`,
`Apellido Materno`), como el resto del panel (`Nombre`, `Mail`). `REQUERIDO` 1 en `NOMBRE_SOLO` y
`APELLIDO_SOLO`. El largo lo da `LONGITUD` (60/60/40/35).

## Risks / Trade-offs

- [Casi 60 mil clientes quedan con *Apellido Paterno* vacío o el nombre completo en *Primer Nombre*] →
  efecto aceptado. Para guardar cualquier dato tienen que separarlo. Ojo: si el usuario solo completa el
  apellido sin editar el primer nombre, queda `NOMBRE_SOLO = 'JUAN CARLOS PEREZ GOMEZ'` y `NOMBRE`
  repite el apellido (mismo caso aceptado en `registrocliente`).
- [Una dirección larga se corta visualmente en `col-md-6`] → aceptado por el desarrollador al elegir el
  layout. El valor no cambia porque es STATIC.
- [`validar()` sigue usando variables implícitas y validando controles que no existen en esta rama
  (`ALTURA`, `PESO`, `COD_OBRA_SOCIAL`)] → no se toca. Solo cambia el chequeo de nombre.
- [`PESO`, `ALTURA` y `COD_DOMICILIO` quedan `NULL` al guardar] → previo y fuera de alcance. Se anota
  aparte.

## Migration Plan

Solo formulario: estructura (controles y orden), compilación, eventos y compilación. Sin BD ni
webservice. Rollback: se ocultan o eliminan los cuatro controles nuevos (`eliminar_control`), se
restauran `ORDEN`/`RESPONSIVE` originales (`FECHA_NACIMIENTO_` 2/`col-md-4`, `DIRECCION_`
3/`col-md-12`, `NRO_DOCUMENTO_` 4, `TELEFONO_` 5, `EMAIL_` 6, `EMAILREPITE_` 7 y Guardar 9) y se descomentan los bloques
originales de `FORM_SCRIPTS.js` y `BTNGUARDAR_CLICK.js`.

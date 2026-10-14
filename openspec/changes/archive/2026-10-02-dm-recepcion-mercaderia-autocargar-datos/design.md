## Context

Así es hoy la cadena de apertura (ver proposal.md, Why):

```
FORM_ONLOAD
 └─ CargarPerfilxUsuario()                       FORM_SCRIPTS.js
     ├─ perfil.selectItem(sesión)                 (si hay perfil en sesión)
     └─ getTipoComprXPerfilEmpresa   SÍNCRONO
          └─ 1 fila → tipo_comp.selectItem(...)
                         └─▶ TIPO_COMP_ONSELECTITEM
                               └─ getTalonarioXTipoCbte   ASÍNCRONO
                                    └─ 1 fila → talonario.selectItem(...)   ◀ fin de la cadena
```

`TIPO_COMP_ONSELECTITEM` corre tanto en la autoselección de la apertura como cuando el operador
elige un tipo de comprobante a mano. `talonario` no tiene evento `onSelectItem`. El último eslabón
es asíncrono, así que no alcanza con llamar a `CargarDatosGenerales()` al final de `FORM_ONLOAD`.

## Goals / Non-Goals

**Goals:**
- Disparar `CargarDatosGenerales()` exactamente en el punto donde la cadena automática termina.
- Distinguir la autoselección de la apertura de la que provoca un cambio manual, sin agregar
  eventos nuevos.

**Non-Goals:**
- Corregir `PERFIL_ONSELECTITEM`, que usa `sesion_CodPerfilFacSeleccionado` en vez del perfil
  elegido.
- Cambiar el comportamiento de `BTN_CARGAR_DATOS` o de `CargarDatosGenerales()`.
- Agregar un evento `onSelectItem` al `talonario` (opción descartada en explore).

## Decisions

### D1. Disparar desde el callback de `getTalonarioXTipoCbte` (opción A)

Después de `JKSelectInstances["talonario"].selectItem(...)`, en la rama `resul.length == 1`, se
llama a una función de `FORM_SCRIPTS` (p.ej. `intentarAutoCargaInicial()`). Esa función verifica
que `#perfil`, `#tipo_comp` y `#talonario` tengan valor y llama a `CargarDatosGenerales()`.

*Alternativas descartadas*: un evento `onSelectItem` nuevo en `talonario`, porque también
recargaría ante cambios manuales y eso contradice el alcance; y un chequeo genérico desde varios
puntos, porque es más superficie de la necesaria.

### D2. Flag de carga inicial declarado en `FORM_SCRIPTS`, consumido una sola vez

- En `FORM_SCRIPTS` se declara `var autoCargaInicialPendiente = true;` con `var`, según la
  convención JK3 de no usar variables implícitas y declarar en `SCRIPT`.
- **Primera línea de `TIPO_COMP_ONSELECTITEM`**: se captura el flag en una variable local
  (`var esCargaInicial = autoCargaInicialPendiente;`) y se lo apaga
  (`autoCargaInicialPendiente = false;`). El callback asíncrono usa esa variable local. Así, la
  primera ejecución del evento consume el flag tenga éxito, error o devuelva varias filas, y
  cualquier ejecución posterior (manual) ve `false`.
- En `CargarPerfilxUsuario()`, si `getTipoComprXPerfilEmpresa` devuelve un número de filas distinto
  de 1, o falla, se apaga el flag. En ese caso no hubo autoselección de `tipo_comp`, así que la
  primera ejecución del evento será manual y no debe autocargar. Como esa llamada es síncrona, el
  flag queda resuelto antes de que el operador pueda interactuar.
- La lógica va en una función de `FORM_SCRIPTS`. El evento solo la invoca, según la convención de
  que los eventos llaman funciones sin lógica extensa en línea.

*Alternativa descartada*: apagar el flag dentro del callback asíncrono, porque si el webservice
falla el flag quedaría en `true` y un cambio manual posterior autocargaría.

### D3. Corrección `#tipoCbte` → `#tipo_comp`

Se hace un reemplazo directo en los filtros del `talonario` en `FORM_ONLOAD` y en la asignación de
filtros previa al webservice en `TIPO_COMP_ONSELECTITEM`. No cambia la firma de ningún webservice.

## Risks / Trade-offs

- [El diseño supone que `selectItem()` dispara `onSelectItem`. El código actual depende de eso,
  pero `api-selectores.md` no lo documenta.] → Verificarlo primero en la vista previa. Si no lo
  dispara, el talonario hoy tampoco se autocompleta al abrir: hay que frenar y revisar el diseño con
  el desarrollador antes de seguir.
- [`CargarDatosGenerales()` corre con `sesion_*` (filtro de circuito, código de proceso) que pueden
  generar o borrar el filtro temporal de órdenes de compra.] → Es el mismo efecto que hoy tiene el
  clic del botón en la apertura; solo se adelanta el momento. Se valida con la verificación manual.
- [Doble carga si el operador presiona el botón justo mientras corre la autocarga.] → Es aceptable:
  es el mismo resultado que dos clics seguidos hoy.

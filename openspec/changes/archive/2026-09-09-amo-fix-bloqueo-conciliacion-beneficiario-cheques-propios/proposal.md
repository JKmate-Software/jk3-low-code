**Tarea JKmate:** #5953 -- Habilitar edición de Beneficiario en Modificar Fecha de Cobro de Cheques Propios (follow-up del mismo día sobre el change ya archivado)

## Why

El change `2026-09-09-amo-habilitar-edicion-beneficiario-cheques-propios` (misma tarea JKmate #5953)
habilitó la edición de `BENEFICIARIO` en "Modificar Fecha de Cobro de Cheques Propios" y, de paso,
corrigió un bug preexistente que impedía que el bloqueo de guardado por conciliación bancaria se
disparara para cualquier campo. Quedó verificado manualmente por el desarrollador y con Playwright
en verde el mismo día. Poco después, el usuario reportó (texto original): "Te falto hacer esto: Si
el cheque ya está en conciliación bancaria, el guardado se bloquea completo (comportamiento actual,
sin cambios), incluyendo el campo Beneficiario. Actualmente cuando edito cualquier beneficiario y
actualizo me quiere guardar los cambios sin tener en cuenta si esta en conciliación bancaria o no."

Una relectura en frío del código fuente actual en este checkout (`FORM_ONLOAD`, tipo de control de
`BENEFICIARIO`, y el evento de click de Guardar con la key `COD_CHEQUE_ENTRA` ya corregida hacia
`consultaConciliacion`) muestra que el bloqueo está implementado tal como lo pide el usuario y tal
como quedó documentado en `specs/modificar_fecha_cobro_cheques/edicion-beneficiario/spec.md`. Esto es
sorprendente frente al reporte: hay una fuente de verdad (código en este checkout) que dice "ya está
bien" y un reporte de usuario que dice "sigue fallando". Ya existe precedente documentado (ver
`openspec/changes/archive/2026-09-09-amo-habilitar-edicion-beneficiario-cheques-propios/tasks.md`,
tarea 4.3) de que el `form.html`/`form.json` montado en un checkout puede quedar con caché
desactualizada para un control puntual pese a recompilar, y hay evidencia propia de que el runtime
real de JK3 sirve el JS de un evento ya empaquetado desde la última compilación, no el `.js` fuente
crudo -- una edición sin recompilar (o una compilación que no llegó a invalidar el bundle que ve el
usuario) puede dejar el comportamiento viejo corriendo pese a que el código fuente ya esté corregido.

Esta propuesta no asume cuál de las hipótesis es la causa real. Su primer objetivo es reproducir y
confirmar la causa raíz contra evidencia real (no contra lectura de archivo fuente solamente) antes
de tocar ningún código; recién con esa confirmación se ejecuta el fix o el paso de
despliegue/recompilación que corresponda.

## What Changes

- Reproducir el escenario reportado (editar `BENEFICIARIO` de un cheque presentado en conciliación
  bancaria y confirmar guardado) contra la instancia real, releyendo en frío el comportamiento
  servido (no solo el archivo fuente montado), para confirmar si el bloqueo efectivamente no se
  dispara hoy.
- Según lo que confirme la reproducción, una de estas dos ramas (mutuamente excluyentes, se define
  al aplicar el change, no antes):
  - Si la causa es una compilación/caché no propagada: volver a compilar y verificar (sin cambios de
    código adicionales), dejando evidencia de la re-verificación.
  - Si la causa es un defecto de código real no cubierto por la implementación anterior (por ejemplo,
    un camino distinto que también dispara `UPDATE_FECHA_CHEQUES_PROPIOS` sin pasar por el chequeo de
    `consultaConciliacion`, o un problema de datos/parámetro): corregirlo puntualmente en el mismo
    evento ya existente, sin reintroducir nada de lo ya resuelto en el change anterior.
- No se toca el contrato del webservice/procedure `UPDATE_FECHA_CHEQUES_PROPIOS` ni el tipo de
  control de `BENEFICIARIO` salvo que la investigación demuestre que es necesario -- ambos ya están
  correctos según la lectura actual del código.
- Ampliar el test Playwright existente (`playwright/specs/modificar_fecha_cobro_cheques.spec.js`) si
  la investigación revela un escenario no cubierto por el caso ya creado en el change anterior.

Fuera de alcance: cualquier cambio de UI/UX no relacionado con este bloqueo, y cualquier otro
consumidor del procedure ya relevado y descartado en el change anterior (no se vuelve a investigar
`abm/chequesPropiosImpresion`/`abm/movimientosfondos`/`movimientosfondosV2` salvo que la
reproducción indique lo contrario).

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
(ninguna -- `skip_specs: true` en `.openspec.yaml`. El comportamiento esperado ya está descripto sin
ambigüedad en `openspec/specs/modificar_fecha_cobro_cheques/edicion-beneficiario/spec.md`, requirement
"Bloqueo de guardado por conciliación bancaria también aplica a Beneficiario" -- este change no
cambia esa especificación, investiga y corrige por qué la implementación actual podría no cumplirla
todavía en el entorno donde el usuario probó.)

## Impact

- **Formulario**: `JK3-ADA/Forms/111161040-modificar_fecha_cobro_cheques/` (montado en esta instancia
  de desarrollo).
  - Evento de click del botón Guardar (`111161040-11116952-CONTROL_FORM_11116952_CLICK.js`): posible
    edición puntual, solo si la investigación confirma un defecto real distinto al ya corregido.
  - Ningún otro evento de este formulario está contemplado a priori.
- **Tools MCP**: `compilar_y_previsualizar` (re-verificación obligatoria después de cualquier edición
  de este evento, y también como paso de diagnóstico en sí mismo, dado el precedente de caché
  desactualizada documentado en el change anterior); posiblemente `query_database` de solo lectura
  sobre `PROC_GET_DET_CONC_BAN_X_COD`/`DET_CONCILIACIONES_BANCARIAS` para descartar causas de datos.
- **Cambios de BD**: ninguno previsto -- el procedure `UPDATE_FECHA_CHEQUES_PROPIOS` y
  `PROC_GET_DET_CONC_BAN_X_COD` ya tienen la firma correcta según el change anterior. Si la
  investigación revela lo contrario, se documentará como script nuevo en
  `db-scripts/modificar_fecha_cobro_cheques/pendientes/` siguiendo el mismo protocolo (sin ejecución
  directa, con confirmación explícita del desarrollador).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna prevista.
- **Otros consumidores de `UPDATE_FECHA_CHEQUES_PROPIOS`**: ya relevados y descartados en el change
  anterior (`abm/chequesPropiosImpresion`, `abm/movimientosfondos`, `abm/movimientosfondosV2`); no se
  vuelve a correr `JKMT_DONDE_SE_USA` salvo que la investigación de este change modifique la firma del
  procedure (lo cual no está previsto).

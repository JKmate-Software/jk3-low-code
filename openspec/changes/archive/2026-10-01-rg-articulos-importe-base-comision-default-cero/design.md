## Context

Ver proposal.md - Why. Estado actual relevante del ABM Artículos (`1111111731-articulos`):

- `FORM_ONLOADRECORD` (rama `row == null`) setea `$("#IMPORTE_BASE_COMISION").val(0)` junto con otros
  defaults, pero el campo llega vacío al guardar un alta.
- `FORM_ONAFTERNEWRECORD` solo contiene `$("#DIAS_HABILITADOS").val('LMIJVSD')`; ese default sí se respeta.
- `FORM_SCRIPTS` (`verificarCampos()`) valida `IMPORTE_BASE_COMISION` vacío solo en las ramas `Bienes de cambio`
  y `Servicios` (esta última excluye `PRJ_AMSA` y `PRJ_PARAGUAY`). En `Bienes de uso` está comentada y en el
  resto de agrupaciones (p. ej. `PARCELAS`) no existe: un campo vacío llega como `NULL` a
  `SIS_ACTJK3_REGISTRO` y falla con `validation error for column "ARTICULOS"."IMPORTE_BASE_COMISION"`
  (reproducido por el desarrollador en la prueba manual del 2026-10-01).

## Goals / Non-Goals

**Goals:**
- Que el alta muestre y guarde `IMPORTE_BASE_COMISION = 0` por defecto.
- Que un `IMPORTE_BASE_COMISION` vacío nunca llegue como `NULL` a la base, en ninguna agrupación.

**Non-Goals:**
- Corregir el resto de defaults de `FORM_ONLOADRECORD` (`monto_fijo_comision`, `porcentaje_comision`, etc.),
  que no fueron reportados.
- Cambios de esquema o datos en `ARTICULOS`.

## Decisions

- **Setear el default en `FORM_ONAFTERNEWRECORD`**, con el mismo patrón que `DIAS_HABILITADOS`
  (`$("#IMPORTE_BASE_COMISION").val(0);`, jQuery según jk3-javascript-conventions). Es el evento propio del
  alta y corre después de que la plataforma prepara el registro nuevo.
  - Descartado: depender solo de `FORM_ONLOADRECORD`, que es lo que hoy falla.
- **Completar `0` al guardar si el campo está vacío** con una función `completarImporteBaseComision()` en
  `FORM_SCRIPTS`, invocada desde `verificarCampos()` antes de las ramas por agrupación, de modo que cubra alta y
  modificación en todas las agrupaciones y precompiladores. Las dos validaciones "Debe ingresar un importe base
  comisión." se comentan (no se borran), con fecha y número de tarea. Decidido con el desarrollador tras el
  error de la prueba manual.
  - Descartado: extender el `BSAlert` a todas las agrupaciones; obliga a reescribir el 0 y contradice el
    objetivo de la tarea.
- Se deja intacta la línea existente de `FORM_ONLOADRECORD` (no se borra código; es inocua).
- Aplica a todas las instalaciones, sin `existePrecompilador`: el 0 coincide con el `DEFAULT 0` del dominio en
  BD.

## Risks / Trade-offs

- [El duplicado de artículo (`FORM_ONBEFORDUPLICATE`) podría pasar por `FORM_ONAFTERNEWRECORD` y pisar el
  importe copiado con 0] → verificarlo en testing; si ocurre, setear `0` solo cuando el campo esté vacío
  (`if (!$("#IMPORTE_BASE_COMISION").val())`).
- [Un usuario que borra el importe por error guarda 0 sin aviso] → aceptado: es el mismo valor por defecto de
  la columna.
- [La causa exacta por la que el default de `FORM_ONLOADRECORD` se pierde no está confirmada] → la prueba
  manual de tasks.md valida el comportamiento observable, que es lo que exige la spec.

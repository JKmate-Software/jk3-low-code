## Context

Ver `proposal.md` (Why). Estado actual relevante en `JK3-ADA/Forms/100841368-ingreso_contratos/`:

- `BTN_ASIGNAR` tiene la clase `deshab`: `FORM_ONLOAD` deshabilita todo `.deshab` y
  `BTN_NUEVO_CONTRATO_CLICK` / `BTN_BUSCAR_CONTRATO_CLICK` / `BTN_BUSCAR_PROPUESTA_CLICK` lo habilitan
  cuando ya hay un pre-contrato. `ARTICULOS_ADICIONALES` arranca deshabilitado en `FORM_ONLOAD` y se
  habilita en el callback de `BTN_ASIGNAR_CLICK`.
- `FORMA_DE_PAGO_ONSELECTITEM` pone `CANTIDAD_CONTRATOS = 1`; el campo solo queda vacío si el usuario
  lo borra o aún no eligió forma de pago.
- Ambos eventos pasan `true` (asíncrono) a `WebserviceJKMT.Ejecutar` y encadenan tres llamadas por
  callbacks anidados. `ARTICULOS_ADICIONALES_CLICK` abre primero el browser `PROC_GET_DET_LISTA_PRECIO`
  vía `BrowsersJKMT.Iniciar`.

## Goals / Non-Goals

**Goals:**
- Una sola inserción por click y un solo punto de validación de cantidad reutilizable.

**Non-Goals:**
- Detectar productos repetidos a nivel de negocio (mismo producto/plan/sepultura) — requeriría
  validación en `PROC_INS_CONTRATOS_ARTICULOS_IV`, fuera de alcance por ahora.
- La cuestión de "dos botones" — pendiente de confirmación (ver proposal).
- Validar medio de cobro en `PROC_GUARDAR_CONTRATO_IV` o en `BTN_GUARDAR_CONTRATO_PRE`.
- Validar campos internos del frame de medios de cobro (lo hace `FRAME_MODCOBRO_guardarMedioCobro`).
- Normalizar `CANTIDAD_CONTRATOS` en los demás eventos que lo envían crudo (`ENGANCHE_PESOS_BLUR`,
  `NRO_DE_PAGOS_BLUR`, `FORMA_DE_PAGO_ONSELECTITEM`); no forman parte del reclamo.

## Decisions

1. **Helpers en `FORM_SCRIPTS`, eventos solo llaman funciones** (convención JK3: funciones camelCase
   declaradas en `SCRIPT`). Se agregan:
   - `obtenerCantidadContratos()`: devuelve el entero si `CANTIDAD_CONTRATOS` matchea `^\d+$` y es
     > 0; si no, muestra `BSAlert("Debe ingresar una cantidad numérica entera mayor a 0")` y devuelve
     `null`. Alternativa descartada: `parseInt` a secas (acepta `"1.5"`/`"3abc"` en silencio).
   - `bloquearBoton(id)` / `liberarBoton(id)`: `$("#" + id).prop("disabled", true/false)`.
2. **Bloqueo explícito del botón vs. flag global en memoria.** Se deshabilita el botón (feedback
   visual y cubre el caso real de click repetido). Se descarta un flag `enCurso` solo en JS porque no
   da feedback al usuario.
3. **Punto de liberación**: al final de la cadena — en el callback de éxito de `PROC_GET_TOTALES_IV`,
   en la rama `MENSAJE_ERROR` del insert y en cada callback de error. En `ARTICULOS_ADICIONALES` el
   bloqueo se aplica recién cuando el usuario selecciona un artículo en el browser (dentro del
   callback de selección), para no quedar bloqueado si cierra el browser sin elegir.
4. **Interacción con `deshab`**: la liberación pone `disabled=false` sin chequear estado previo; es
   seguro porque el botón solo es clickeable si ya estaba habilitado, y ningún otro evento lo
   deshabilita durante la cadena.
5. **Medio de cobro obligatorio solo en `BTN_GUARDAR_CONTRATO_VAL_CLICK`**, como guarda al inicio
   del evento (antes de la rama `FRAME_MODCOBRO_MODALIDAD`): si `COD_MEDIO_COBRO` y
   `FRAME_MODCOBRO_MODALIDAD` están vacíos → `BSAlert(...)` y `return`. Se descarta ponerla dentro de
   `guardarContrato()` porque esa función la comparten ambos guardados (`numero` 0/1) y también la
   invoca el callback del frame (`FRAME_MODCOBRO_continuarGuardarMedioCobro`). Al no llegar a
   `guardarContrato()`, no hay `location.reload` y los datos del ABM quedan intactos.
6. **`alert()` en callbacks de error existentes** se reemplaza por `BSAlert()` en las líneas que se
   tocan (convención JK3), sin reescribir el resto del evento.

## Risks / Trade-offs

- [Modalidad elegida pero con campos del frame incompletos] → la validación depende de
  `FRAME_MODCOBRO_guardarMedioCobro` (código del frame, no montado en este repo); no se modifica en
  este change.
- [Un callback de la cadena no se ejecuta (excepción JS en medio)] → el botón queda deshabilitado
  hasta recargar; mitigación: liberar también en los callbacks de error de cada llamada y mantener
  el código de los callbacks sin cambios de lógica.
- [El usuario espera poder agregar el mismo producto dos veces a propósito] → sigue siendo posible
  con clicks separados, que es el comportamiento actual deseado (multi-producto).

## Open Questions

- ¿Se confirma que los "dos botones con el mismo nombre" son los dos síntomas de `BTN_ASIGNAR`?
  (no cambia este diseño; si hubiera otro botón, se suma en un update del change).

## Context

Ver `proposal.md` - Why. El formulario `111161040-modificar_fecha_cobro_cheques` no está
montado/checkeado en esta instancia de desarrollo a la fecha de esta propuesta: la implementación
deberá verificar primero su `AGENTS.md`, el estado real del evento `FORM_ONLOAD`, del evento de
click del botón Guardar, y la firma actual del webservice `UPDATE_FECHA_CHEQUES_PROPIOS` antes de
tocar nada (el detalle de líneas de código citado en la tarea de origen es la mejor información
disponible al momento de planificar, no una lectura fresca confirmada).

## Goals / Non-Goals

**Goals:**
- Cambio mínimo y acotado a los tres puntos ya identificados: control de UI, evento de guardado,
  contrato del webservice/procedure.

**Non-Goals:**
- No se introduce un patrón de "campo espejo" (como el que ya existe para `NRO_CHEQUE`/
  `NUEVO_NRO_CHEQUE`) para `BENEFICIARIO` — el cliente confirmó que la edición directa sin ese
  patrón es aceptable.
- No se agrega ninguna validación de formato ni bloqueo por campo individual — el único gate de
  guardado sigue siendo el de conciliación bancaria, a nivel de todo el submit.

## Decisions

- **Habilitar `BENEFICIARIO` sin condición de carga**: se quita el `disabled` en `FORM_ONLOAD` sin
  agregar una condición adicional (por ejemplo, no deshabilitarlo si el cheque ya está en
  conciliación). Alternativa descartada: deshabilitar el campo en pantalla cuando el cheque está en
  conciliación, igual que el resto de los campos — se descarta porque el resto de los campos
  tampoco se deshabilita a nivel UI por ese motivo hoy (el bloqueo ocurre recién al guardar, vía la
  respuesta de `PROC_GET_DET_CONC_BAN_X_COD`); mantener esa misma asimetría evita introducir un
  comportamiento de UI nuevo no pedido.
- **`BENEFICIARIO_ENTRA` se agrega al final de la lista de parámetros** del webservice y del
  procedure `UPDATE_FECHA_CHEQUES_PROPIOS`, en vez de intercalarlo con los `*_ENTRA` existentes:
  evita romper cualquier invocación posicional ya existente del procedure.
- **`BENEFICIARIO_ENTRA VARCHAR(150) DEFAULT NULL`, con `COALESCE` en el `UPDATE`**: `JKMT_DONDE_SE_USA`
  confirmó cinco llamadas existentes (webservice `actualizarCheque`, usado por
  `abm/chequesPropiosImpresion` y `abm/movimientosfondos`/`movimientosfondosV2`) que invocan el
  procedure con solo los 5 parámetros actuales. Para no romperlas, `BENEFICIARIO_ENTRA` se declara
  con `DEFAULT NULL` y el `UPDATE` sobre `CHEQUES` usa
  `BENEFICIARIO = COALESCE(:BENEFICIARIO_ENTRA, BENEFICIARIO)` en ambas ramas -- si no se envía el
  parámetro (NULL), el valor actual de `BENEFICIARIO` se conserva sin cambios; si se envía, incluso
  como cadena vacía, se persiste tal cual (una edición intencional para vaciar el campo no debe
  confundirse con "no enviado"). Alternativa descartada: exigir el parámetro sin default y
  actualizar los cinco llamadores para que lo envíen siempre -- se descarta porque excede el
  alcance de esta tarea (esos formularios no piden editar Beneficiario) y multiplica el impacto sin
  necesidad.
- **Sin cambio en el contrato de retorno del procedure**: `UPDATE_FECHA_CHEQUES_PROPIOS` sigue
  devolviendo lo mismo que hoy; agregar un parámetro de entrada opcional no cambia su firma de
  salida.
- **Cambio de tipo de control de `BENEFICIARIO` (descubierto al aplicar, no contemplado en la
  propuesta original)**: el control `BENEFICIARIO` (`COD_PROCESO_SISTEMA_CONTROL 11116951`) no es un
  `INPUT TEXT` deshabilitado por JS -- es un control `COD_TIPO_CONTROL 6` (`STATIC`, etiqueta de
  solo lectura por diseño; renderiza `readonly` + clase `form-control-static` sin importar el
  `.prop('disabled', ...)`). Quitar la línea de `FORM_ONLOAD` no alcanza para hacerlo editable.
  Se cambió su `COD_TIPO_CONTROL` a `1` (`INPUT TEXT`) con `modificar_control`, conservando el resto
  de sus propiedades (`TITULO`, `LONGITUD 150`, `RESPONSIVE col-md-4`). Esto también explica por qué
  `NRO_CHEQUE` (mismo `COD_TIPO_CONTROL 6`) necesitó el patrón de "campo espejo" con
  `NUEVO_NRO_CHEQUE` (`COD_TIPO_CONTROL 1`) que este change decidió no replicar (ver Non-Goals) --
  cambiar el tipo del control logra el mismo resultado sin el campo espejo.

- **Fix del bug de `consultaConciliacion` (`COD_CHEQUERA_ENTRA` -> `COD_CHEQUE_ENTRA`)**: descubierto
  al escribir el test Playwright del caso "cheque en conciliación bancaria" -- ese caso nunca se
  bloqueaba porque el parámetro real (`COD_CHEQUE_ENTRA`) nunca llegaba a
  `PROC_GET_DET_CONC_BAN_X_COD`. Encaja en el mismo archivo `.js` que ya se estaba editando para
  Beneficiario; el desarrollador autorizó incluirlo en este change en vez de abrir una tarea aparte,
  ya que sin el fix el requirement "Bloqueo de guardado por conciliación bancaria también aplica a
  Beneficiario" (ver `specs/`) no se puede cumplir de verdad. No requiere cambios de BD ni de
  webservice -- la variable `chequera` ya tenía el valor correcto, solo estaba mal la key del
  objeto JS.

## Risks / Trade-offs

- [El formulario no está montado en esta instancia y no se pudo confirmar contra el código real la
  línea exacta de `FORM_ONLOAD`/`CONTROL_FORM_11116952_CLICK` ni la firma vigente del procedure] →
  Mitigación: al aplicar el change, releer `AGENTS.md` y los archivos reales en `eventos/` antes de
  editar, y correr `JKMT_DONDE_SE_USA` sobre `UPDATE_FECHA_CHEQUES_PROPIOS` para confirmar
  consumidores antes de tocar su firma (ver Impact en `proposal.md`).
- [Los tres consumidores marcados por `JKMT_DONDE_SE_USA` (`abm/chequesPropiosImpresion`,
  `abm/movimientosfondos`, `abm/movimientosfondosV2`) llaman al procedure sin `BENEFICIARIO_ENTRA`
  vía webservice `actualizarCheque` y podrían verse afectados] → Investigado a fondo (ver tasks.md
  7.1): **los tres resultaron falsos positivos**, ninguno invoca hoy ese webservice. `DEFAULT NULL`
  + `COALESCE` (ver Decisions) queda igual como protección de diseño ante cualquier consumidor real
  que aparezca más adelante.
- [Un consumidor nuevo, no relevado por `JKMT_DONDE_SE_USA` (búsqueda de texto, no dependencia
  estructural garantizada), invoca el procedure de forma distinta] → Mitigación: si aparece uno más
  adelante, la misma protección `DEFAULT NULL` + `COALESCE` lo cubre sin cambios adicionales.

## Migration Plan

- El cambio de procedure se entrega como script SQL en
  `db-scripts/modificar_fecha_cobro_cheques/pendientes/`, sin ejecutarse automáticamente (ver
  Impact en `proposal.md`). No hay rollback de datos necesario: el parámetro nuevo es opcional en
  términos de comportamiento (un valor no editado simplemente persiste el mismo `BENEFICIARIO` que
  ya tenía el cheque).

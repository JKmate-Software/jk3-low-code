## Why

Hoy, renovar manualmente un contrato desde `abm/generacion_servicios_sociales` (`btnRenovacion` →
`PROC_RENOVAR_CONFIG_USU`) solo actualiza las fechas de renovación y dispara los mensajes/registro de
auditoría — pero no vuelve a guardar/regenerar la solicitud (cuotas periódicas, precios, primer pago,
estado de baja) como sí hace el botón "Generar Certificado" (`GenerarCertificado()`). El usuario
necesita hacer ambas cosas hoy con dos clicks separados; se pide que un solo click en "Generar
Certificado con Renovación" dispare las dos acciones, en orden.

## What Changes

- `BTNRENOVACION_CLICK.js`: en el callback de éxito de `PROC_RENOVAR_CONFIG_USU`, en vez de mostrar
  `BSAlert("Contrato renovado")`, invocar `GenerarCertificado(true)` — la misma función que ya usa el
  botón "Generar Certificado" (`CONTROL_FORM_111121519`) y `BTNAPLICARCAMBIOS_CLICK.js`, reusada tal
  cual, sin duplicar su lógica.
- `GenerarCertificado()` (`FORM_SCRIPTS.js`): agregar un parámetro opcional `esRenovacion = false`.
  Cuando es `true` y el flujo llega a la rama de éxito (`todosBaja[0].RESULTADO == '0'`), el mensaje
  que se muestra cambia a `` `Solicitud ${codConfiguacion} renovada, los datos se grabaron con éxito` ``
  en vez del mensaje genérico actual (`"Los datos se grabaron con éxito. Nro. de Afiliación:
  ${codConfiguacion}"`). El resto de la función (validaciones previas, la rama de baja vía
  `iniciarBaja()`, `limpiarFormulario()`) no cambia — mismo comportamiento para todos los llamadores.
- Los otros dos llamadores existentes de `GenerarCertificado()` (el propio botón
  `CONTROL_FORM_111121519_CLICK.js` y `BTNAPLICARCAMBIOS_CLICK.js`) no pasan el nuevo parámetro, así
  que su comportamiento queda idéntico al actual (default `false`).

**Fuera de alcance (no-goals):**
- No se toca `PROC_RENOVAR_CONFIG_USU` ni ningún objeto de base de datos — este change es enteramente
  de JS de eventos ya existentes.
- No se modifica la lógica interna de `GenerarCertificado()` más allá del mensaje condicional descrito
  arriba (no se toca `ActualizarRegistroSolicitud()`, el guardado de cuotas periódicas, el chequeo de
  baja, ni `limpiarFormulario()`/`iniciarBaja()`).
- No se agrega ningún control ni evento nuevo — ambos archivos (`BTNRENOVACION_CLICK.js`,
  `FORM_SCRIPTS.js`) ya existen y se editan directamente (regla del repo para eventos ya existentes).

## Capabilities

### Modified Capabilities
- `generacion_servicios_sociales/renovacion-cuotas-periodicas-usuario`: la renovación manual desde
  `abm/generacion_servicios_sociales` ahora también ejecuta el flujo de "Generar Certificado"
  (`GenerarCertificado()`) inmediatamente después de que `PROC_RENOVAR_CONFIG_USU` responde con éxito,
  mostrando un mensaje de éxito distinto al de la generación de certificado manual.

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/111161007-generacion_servicios_sociales/eventos/111161007-100841065-BTNRENOVACION_CLICK.js`
    (evento ya existente, se edita directo).
  - `JK3-ADA/Forms/111161007-generacion_servicios_sociales/eventos/111161007-FORM_SCRIPTS.js`
    (función `GenerarCertificado`, ya existente, se edita directo).
- **Tools MCP**: ninguna — no hay cambio estructural (controles/columnas) ni eventos nuevos, solo
  edición de código de eventos ya existentes. No aplica el protocolo de `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema.
- **Dependencias**: ninguna nueva — `GenerarCertificado()` ya usa los mismos webservices que usaba
  antes (`PROC_SET_US_LOG_CONFCUOPER_TEMP`, `PROC_SET_MEDIO_COBRO_CUOPERTMP`,
  `PROC_GUARDAR_CUOPER_DE_TEMPO`, `PROC_CREAR_PRIMER_CUOTA`, `PROC_GEN_CUOTAS_CFG_POSTCAMB`,
  `ACTUALIZAR_PRECIOS_SERV_SOC`, `PROC_GET_TODOS_BAJA_CONFIG`, más `JKMT_EVAL_CONFIG` vía
  `ActualizarRegistroSolicitud()`), ya declarados en `dependencias/dependencias.json` de este
  formulario — este change no agrega ninguno nuevo, solo cambia cuándo se invoca esa misma cadena.
- **Impacto en otros llamadores de `GenerarCertificado()`**: `CONTROL_FORM_111121519_CLICK.js` (el
  botón "Generar Certificado" en sí) y `BTNAPLICARCAMBIOS_CLICK.js` siguen llamando a la función sin
  el nuevo parámetro — comportamiento sin cambios para ambos (riesgo BAJO: se agrega un parámetro
  opcional con default que preserva el comportamiento previo).

## Why

En `abm/generacion_servicios_sociales`, al presionar el botón "Actualizar" los montos que se
muestran en "Descuentos aplicados" y "Total con descuentos" salen con decimales/centavos exactos.
Para clientes bajo `PRJ_PLENITUD`, esos montos deben mostrarse redondeados a centenas.

## What Changes

- En `ActualizarRegistroSolicitud()` (`eventos/111161007-FORM_SCRIPTS.js`), cuando esté activo el
  precompilador `PRJ_PLENITUD`, los valores que se muestran en `txtDescuentosAplicados` y
  `txtTotalConDescuentos` se redondean con la fórmula `ROUND(:IMPORTE / 100) * 100` (equivalente
  JS: `Math.round(importe / 100) * 100`).
- El redondeo es encadenado: primero se redondea el descuento aplicado, y el total con descuentos
  se calcula redondeando `(nuevoImporte - descuentoYaRedondeado)` — no se redondea el total de forma
  independiente a partir del descuento sin redondear.
- Para cualquier otro proyecto (precompilador `PRJ_PLENITUD` inactivo) el comportamiento no cambia:
  se siguen mostrando los montos sin redondear, igual que hoy.

## Capabilities

### New Capabilities
- `generacion_servicios_sociales/redondeo-descuentos-plenitud`: redondeo a centenas de los montos
  de descuento visualizados en el botón "Actualizar", exclusivo de `PRJ_PLENITUD`.

### Modified Capabilities
(ninguna — no hay cambios de comportamiento en capabilities existentes)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/111161007-generacion_servicios_sociales/eventos/111161007-FORM_SCRIPTS.js`,
  función `ActualizarRegistroSolicitud()` (líneas ~2118-2119). Edición directa del `.js` de un
  evento ya existente (formulario `abm/generacion_servicios_sociales`, evento de formulario), no
  requiere tools MCP de estructura.
- **Tools MCP para el cambio estructural**: ninguna — no se crean/modifican/mueven controles ni
  columnas de grilla, ni se crea un evento nuevo.
- **Cambios de BD**: sin cambios de esquema. No hay DDL ni INSERT involucrados.
- **Dependencias nuevas**: ninguna — no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`; el cambio usa exclusivamente lógica de cliente (`existePrecompilador`,
  `Math.round`) ya disponible en el formulario.
- **Campos afectados**: `txtDescuentosAplicados` y `txtTotalConDescuentos` son controles
  puramente visuales (solo se setean o limpian vía `.val(...)`, nunca se leen para enviar a un
  webservice ni para otro cálculo) — el cambio no tiene efecto downstream ni en la persistencia.

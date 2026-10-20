## Why

En el ABM de Telecobranzas, el campo "Teléfono 3" (control `TelefonoLaboralClienteGestionado`) solo
muestra `CLIENTES.TELEFONO_LABORAL`. El gestor de cobranzas necesita ver también a nombre de quién
está ese teléfono (`CLIENTES.NOMBRE_REFERENCIA_TEL`) para saber a quién preguntar al llamar, sin
tener que abrir otra pantalla.

## What Changes

- El armado del valor de "Teléfono 3" en el formulario Telecobranzas concatena, además del
  característica+número actual, el valor de `NOMBRE_REFERENCIA_TEL` cuando este no es nulo/vacío,
  separado por `" - "` (ej. `"011-4444-1234 - Juan Pérez"`). Si `NOMBRE_REFERENCIA_TEL` no tiene
  valor, el campo se muestra igual que hoy (sin el separador colgando).
- Fuera de alcance explícito: la rama `if (existePrecompilador("PRJ_ECUADOR"))` que pisa el mismo
  campo con el webservice `Get_TelefonosStr_Cliente` no se toca.

## Capabilities

### New Capabilities
- `telecobranzas/telefono-laboral-con-nombre-referencia`: cómo se arma el valor mostrado en el
  campo "Teléfono 3" del ABM de Telecobranzas (característica + número + nombre de referencia).

### Modified Capabilities
(ninguna — no existe capability previa documentada para este formulario)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1002011527-telecobranzas/eventos/1002011527-FORM_SCRIPTS.js`,
  bloque `if (resultados[0].TELEFONO_LABORAL) { ... }` (líneas ~1103-1114 al momento de este
  proposal) dentro del callback del webservice `getClientesXCodigo`. Es edición de un evento de
  formulario ya existente — no requiere `crear_evento_*`, se edita el `.js` directo.
- **Tools MCP para el cambio estructural**: ninguna — no se crean/modifican controles, columnas ni
  eventos nuevos, solo se edita código JS de un evento existente.
- **Cambios de BD**: sin cambios de esquema. `NOMBRE_REFERENCIA_TEL` ya es una columna existente de
  `CLIENTES` y ya viene incluida en el SELECT de `PROC_GET_CLIENTES_X_CODIGO` (webservice
  `getClientesXCodigo`, ya linkeado al formulario) — no hace falta modificar el SP ni el
  webservice.
- **Dependencias nuevas**: ninguna — `getClientesXCodigo` ya está declarado en
  `dependencias/dependencias.json` del formulario.

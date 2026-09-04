## Why

En `abm/ConsultaMostradorServiciosSociales`, la grilla `GRDDOCUMENTOS` (solapa "Documentos") muestra
todas las filas con valor `undefined` en todas las columnas cuando el precompilador `PRJ_ODONTOS` no
está activo en la instancia. El evento `GRDDOCUMENTOS_ONPINTARCELDA` no cubre ese caso con ningún
`return`, dejando la grilla inutilizable para ver los documentos escaneados del cliente.

## What Changes

- Corregir `GRDDOCUMENTOS_ONPINTARCELDA` (`eventos/1000010134-10079317-GRDDOCUMENTOS_ONPINTARCELDA.js`)
  para que siempre devuelva un valor de celda: agregar el `return valor;` incondicional que falta
  como fallback cuando `existePrecompilador('PRJ_ODONTOS')` es `false`, sin alterar el comportamiento
  ya existente de la columna `ACCION` cuando el precompilador sí está activo.

## Capabilities

### New Capabilities

- `consulta_mostrador_servicios_sociales/visualizacion-documentos-cliente`: no existe spec previo
  para este formulario. Se documenta por primera vez el comportamiento esperado de la grilla de
  documentos: debe renderizar el valor real de cada celda (Ruta, Descripción, Acción) en todas las
  filas, independientemente de si el precompilador `PRJ_ODONTOS` está activo o no.

### Modified Capabilities

Ninguna.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/eventos/1000010134-10079317-GRDDOCUMENTOS_ONPINTARCELDA.js`
  (evento de columna de grilla del control `grddocumentos`, `COD_PROCESO_SISTEMA_CONTROL 10079317`).
- **Tools MCP para el cambio estructural**: ninguna tool de estructura (`crear_control`/
  `modificar_control`/etc.) ni `crear_evento_columna_grilla` — es un evento de columna de grilla ya
  existente, se edita el `.js` directamente. Sí requiere `compilar_y_previsualizar` (`formId
  1000010134`) para que el servidor tome el código actualizado del evento: la propia tool aclara que
  aplica también a cambios de eventos, no solo a los estructurales que regeneran `form.json`/
  `form.html`.
- **Cambios de BD**: sin cambios de esquema. No se toca ningún procedure, tabla, vista ni trigger.
- **Dependencias nuevas**: ninguna. El webservice `escaneosClientes` que alimenta la grilla ya está
  declarado en `dependencias/dependencias.json` y no cambia su contrato (parámetros ni columnas de
  salida).

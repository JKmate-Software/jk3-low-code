## Why

En el formulario `abm/verCertificadosAutogestion`, el certificado de cada contrato se visualiza
hoy embebido en un modal (iframe + spinner), lo que limita la interacción del usuario con el
archivo (zoom, impresión, descarga vía el propio visor del navegador). Además, la grilla de
contratos muestra una columna de selección de fila que no cumple ninguna función: ningún evento
del formulario lee la fila seleccionada.

## What Changes

- El botón "Imprimir" de la grilla `GRID_CONTRATOS` deja de abrir el certificado en el modal
  `MODAL_CERTIFICADO` y en su lugar lo abre en una pestaña nueva del navegador
  (`window.open(url, "_blank")`), con el mismo comportamiento en todos los dispositivos (se evaluó
  y se descartó un comportamiento diferenciado por mobile/desktop).
- La grilla `GRID_CONTRATOS` deja de mostrar su columna de selección de fila.

Los controles `MODAL_CERTIFICADO` y `CONTROL_FORM_11235321` ("Visor Certificado") quedan sin uso
tras este cambio; por decisión explícita se dejan en el formulario sin eliminar (no forman parte
del alcance de este change).

## Capabilities

### New Capabilities
- `ver_certificados_autogestion/visualizar-certificado-pestana-nueva`: al hacer click en el botón
  "Imprimir" de un contrato, el certificado se abre en una pestaña nueva del navegador en vez de
  en una modal embebida.
- `ver_certificados_autogestion/grilla-contratos-sin-columna-seleccion`: la grilla de contratos no
  muestra columna de selección de fila.

### Modified Capabilities
_(ninguna — no existe spec previo para este formulario en `openspec/specs/`)_

## Impact

- **Código/formulario afectado**: `abm/verCertificadosAutogestion` (COD_PROCESO_SISTEMA
  `1123530007`), evento `FORM_SCRIPTS` (función `abrirCertificadoContrato`) y evento `FORM_ONLOAD`
  (llamado a `FuncionesGrillas.ocultarSeleccion` antes de pedir los datos de la grilla). El
  formulario no está checkeado en esta instancia de desarrollo — hoy solo está tomado en modo
  inspección (solo lectura); hay que tomarlo para desarrollo antes de implementar.
- **Tools MCP para el cambio estructural**: ninguna — ambos cambios son edición de JS de eventos
  ya existentes (`FORM_SCRIPTS`, `FORM_ONLOAD`), no requieren `crear_control`/`modificar_control`
  ni tocar columnas de grilla.
- **Cambios de BD**: sin cambios de esquema. No se modifica el webservice/SP
  `PROC_GET_CONFI_CUOTA_PER_X_CLIE` que llena la grilla (también usado por
  `abm/cambio_medio_cobro`, sobre una grilla distinta, no afectada por este change).
- **Dependencias nuevas**: ninguna a declarar en `dependencias/dependencias.json` — no se agrega
  ningún webservice/browser/reporte nuevo.

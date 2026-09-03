## Why

En el ABM de Órdenes de Compra (formulario JK3 `1002011537-ordenescompra`), los literales "Nota de crédito" y "Nota de débito" están mal codificados (mojibake: `é` guardado como `Ã©`) en 10 lugares de su código fuente. El texto correcto ya existe y se usa consistentemente en otras partes del mismo formulario (`BTNCERRAR_CLICK.js`) y en la librería compartida `api/apiJKMT.js`, lo que confirma que el valor previsto siempre fue el texto bien acentuado — esto es un defecto de codificación puntual, no una decisión de negocio a revisar.

## What Changes

- Corregir los 7 literales mal codificados en `eventos/1002011537-10020850-PERFIL_ONSELECTITEM.js` (líneas 272, 547, 557, 566, 581, 595, 603): `TIPO_COMPROBANTE` / `TIPO_COMPROBANTE_ENTRA` deben quedar como `'Nota de crédito'` / `'Nota de débito'`.
- Corregir los 3 literales mal codificados en `eventos/1002011537-FORM_SCRIPTS.js` (líneas 201, 202, 329): la asignación de `tipoComprobante` y el título del formulario (`#form-title`) deben quedar como `'Nota de crédito'` / `'Nota de débito'` / `"Formulario Nota de Crédito"`.
- No se toca ninguna lógica ni condición (`param_modalidad`, `NOTACREDITO`/`NOTADEBITO` como identificadores de código quedan intactos) — es una corrección de texto literal, carácter por carácter.

## Capabilities

Sin capabilities nuevas ni modificadas: no cambia ningún requisito de comportamiento (el texto correcto ya era el esperado), solo se corrige un defecto de codificación en literales existentes. `skip_specs: true` en `.openspec.yaml`.

## Impact

- **Código/formulario afectado**: `DESARROLLO/Forms/1002011537-ordenescompra/eventos/1002011537-10020850-PERFIL_ONSELECTITEM.js` (7 literales) y `DESARROLLO/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_SCRIPTS.js` (3 literales).
- **Tools MCP**: edición directa de los archivos de evento del formulario `1002011537` en el IDE JK3 (no requiere crear/eliminar controles, eventos ni webservices — solo reemplazo de texto dentro de eventos existentes).
- **BD**: sin cambios de esquema.
- **Dependencias**: ninguna nueva; no requiere tocar `dependencias/dependencias.json`.

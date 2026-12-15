## Why

En el ABM de tipos de comprobantes (`tipos_de_comprobantes`), los combos "Cuenta debe" y "Cuenta haber" de "Datos básicos" muestran solo la `DESCRIPCION` de la cuenta de fondos y buscan sobre ese texto: no se puede elegir una cuenta por su código. Los buscadores de cuenta de "Datos Adicionales" ya muestran "código, descripción", así que hoy el mismo formulario presenta las cuentas de dos formas distintas. Todas las selecciones de cuenta deben mostrar código y descripción.

## What Changes

- `CONTROL_FORM_10084107` (`COD_CUENTA`, "Cuenta debe") y `CONTROL_FORM_10084109` (`COD_CUENTA_HABER`, "Cuenta haber") pasan a `CAMPO_DESC_DATASET = CODIGO_DESCRIPCION`: muestran "código, descripción" y permiten buscar por código o por nombre.
- El texto es el campo calculado `CUENTAS_FONDOS.CODIGO_DESCRIPCION` (`CODIGO || ', ' || DESCRIPCION`), el mismo que ya usan los buscadores. El separador es la coma, no el guion: decisión de APELAEZ (2026-11-17), para no tener dos formatos en el formulario ni tocar la BD.
- El `DATASET` (`SELECT * FROM PROC_GET_CUENTAS_FONDOS`) no cambia: el SP ya devuelve `CODIGO_DESCRIPCION` y ordena por `DESCRIPCION`.
- El valor grabado no cambia: sigue siendo `COD_CUENTA`.
- Los buscadores `CONTROL_FORM_10084139` ("Cuenta debe") y `CONTROL_FORM_10084140` ("Cuenta haber") de "Datos Adicionales" ya cumplen el pedido (`BrowserCuentasFondos` y `FORM_ONLOADRECORD` cargan `CODIGO_DESCRIPCION`): no se tocan, y la spec fija ese comportamiento.

## Capabilities

### New Capabilities
- `tipos_de_comprobantes/seleccion-cuentas-fondos`: cómo se muestran y buscan las cuentas de fondos en las selecciones de cuenta del ABM de tipos de comprobantes.

### Modified Capabilities
<!-- Ninguna: la única spec existente del formulario es iva-no-computable. -->

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/100841006-tipos_de_comprobantes/` (montado en esta instancia).
- **Tools MCP**: `modificar_control` sobre `CONTROL_FORM_10084107` y `CONTROL_FORM_10084109`; `compilar_y_previsualizar`. Eventos: sin cambios (`FORM_SCRIPTS` solo hace `.val("")` sobre estos dos combos).
- **Cambios de BD**: sin cambios de esquema ni de SP (`PROC_GET_CUENTAS_FONDOS` se usa tal como está).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna (los combos leen el SP por `DATASET`). Aparte, sin relación con este change: `getCuentasFondoXCod` (`FORM_ONLOADRECORD`) y `BrowserCuentasFondos` (eventos `CLICKBUSCAR`) se usan pero no están declarados; no se linkean acá.

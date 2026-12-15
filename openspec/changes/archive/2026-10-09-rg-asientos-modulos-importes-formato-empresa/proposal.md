## Why

En `abm/asientos_modulos` el importe que se tipea en DEBE/HABER de la grilla de detalle viaja al
backend tal cual se escribió, sin interpretarlo según el formato numérico de la empresa. En Tepic
(punto decimal, coma de miles) `18,20` falla con `conversion error from string "18,20"` en
`SIS_INSORUPDJK3_REGISTRO`; en DESARROLLO (coma decimal) el guardado informa "Registro modificado
correctamente" pero la fila se pierde. Además, la grilla y los totales de Tepic muestran los importes
con coma decimal (formateador legacy `formatearNumeroinicio`), contrario a su configuración, y eso
induce al usuario a tipear el formato incorrecto. Sin ticket: reportado directamente desde Tepic con el
log del error (asiento 415877).

## What Changes

- Interpretar DEBE/HABER de la grilla `CONTROL_FORM_5541` (`DET_ASIENTOS_MODULOS`) según el formato de
  la empresa (`D_SEPARADOR_DECIMAL` / `D_SEPARADOR_MILES`, cargados por `PROC_GET_FORMATO__MONEDA`) y
  enviarlos al backend en formato numérico de máquina al guardar (alta y modificación).
- Rechazar el guardado, con un mensaje que indica el ítem, la columna y el formato esperado, cuando un
  importe no es interpretable según ese formato (parseo estricto: en Tepic `18,20` se rechaza).
- Mostrar DEBE/HABER de la grilla con el formato de la empresa.
- Totales (Total Debe / Total Haber / Diferencia) calculados con el mismo criterio, sin `NaN` y sin
  sumar filas eliminadas en la grilla.
- Desplegar la versión resultante del formulario en Tepic (hoy desincronizado: su `FORM_SCRIPTS` es
  anterior a mayo de 2026).

## Capabilities

### New Capabilities
- `asientos_modulos/importes-formato-empresa`: interpretación, validación y visualización de los
  importes DEBE/HABER del detalle del asiento según el formato numérico configurado para la empresa.

### Modified Capabilities

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1111111530-asientos_modulos/` (`abm/asientos_modulos`).
  Eventos existentes a editar (archivos `.js` en `eventos/`): `FORM_SCRIPTS`,
  `FORM_ONBEFOREUPDATERECORD`, `FORM_ONBEFOREINSERTRECORD`, `CONTROL_FORM_5541_ONPINTARCELDA`
  (grilla 5540).
- **Tools MCP**: ninguna estructural (no se crean ni modifican controles, columnas ni eventos nuevos);
  solo `compilar_y_previsualizar` tras editar los eventos.
- **Base de datos**: sin cambios de esquema ni de SPs.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json` (se usan globals de plataforma
  `D_SEPARADOR_DECIMAL`, `D_SEPARADOR_MILES`, `D_CANT_DECIMALES`, `formatearNumeroVisualSinMoneda`).
- **Despliegue**: Tepic recibe también los cambios ya aplicados en DESARROLLO desde mayo de 2026,
  incluido el change archivado `2026-10-09-rg-asientos-modulos-mostrar-tercero`.
- **Fuera de alcance (a reportar a plataforma)**: el editor inline de columnas `jk_Numero` no normaliza
  lo tipeado; `abm/guardar` informa éxito aunque falle el insert del detalle (la fila se pierde).

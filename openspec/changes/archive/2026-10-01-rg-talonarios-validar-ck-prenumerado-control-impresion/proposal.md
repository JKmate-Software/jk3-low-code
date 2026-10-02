**Tarea JKmate:** #6211 -- Talonarios: capturar error CK al guardar prenumerado + editar número sin control post impresión

## Why

En el ABM Talonarios (`abm/talonarios`, cliente OASIS NORTE SA), al guardar un talonario con "Prenumerado" tildado y
"Exigir el control post impresión" sin tildar, la base rechaza el registro por el check constraint `CK_TALONARIOS` y el
usuario ve el error crudo de Firebird, sin saber qué corregir. Hay que validar la misma regla en el formulario antes
de guardar y mostrar un mensaje claro.

La regla real, verificada en la base DESARROLLO, es:

```sql
CK_TALONARIOS: CHECK ((CONTROL_IMPRESION = PRENUMERADO) OR (PRENUMERADO = 0))
```

Es decir: **si `PRENUMERADO = 1`, entonces `CONTROL_IMPRESION` debe ser 1**. `EDITAR_NUMERO` no participa del CK (la
tarea lo menciona porque fue la combinación en la que se detectó el error, pero el error se da con o sin "Editar
número"). La combinación `PRENUMERADO = 0` + `CONTROL_IMPRESION = 1` es válida y está muy usada (210 talonarios en
DESARROLLO), por lo que la validación **no** debe exigir que ambos tildes vayan juntos en las dos direcciones (el
mensaje de ejemplo de la tarea, "no se puede tildar uno y el otro no", contradice el CK y se descarta, tal como la
propia tarea pide: "la regla del mensaje debe coincidir con lo que exige el CK").

## What Changes

- Nueva validación en el guardado del ABM Talonarios, tanto en alta (`FORM_ONBEFOREINSERTRECORD`) como en
  modificación (`FORM_ONBEFOREUPDATERECORD`): si `PRENUMERADO` (`CONTROL_FORM_10037`) está tildado y
  `CONTROL_IMPRESION` (`CONTROL_FORM_10039`, "Exigir el control post impresión") no lo está, se cancela el guardado y
  se muestra un `BSAlert` con un mensaje claro; no se llega a enviar el registro a la base.
- La función de validación se declara una sola vez en `FORM_SCRIPTS` y ambos eventos `onBefore*` la invocan.
- Sin cambios de comportamiento para el resto de combinaciones permitidas por el CK.

## Capabilities

### New Capabilities
- `talonarios/validacion-prenumerado-control-impresion`: validación en el formulario, previa al guardado, de la regla
  de `CK_TALONARIOS` (prenumerado exige control post impresión), con mensaje claro al usuario.

### Modified Capabilities
<!-- Ninguna: no existe spec previa de talonarios en openspec/specs/. -->

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1111111672-talonarios/` (`abm/talonarios`, `COD_PROCESO_SISTEMA`
  1111111672):
  - `eventos/1111111672-FORM_SCRIPTS.js` (existente, se edita el `.js`): nueva función de validación.
  - Evento de formulario `onBeforeInsertRecord` (1006) y `onBeforeUpdateRecord` (1008): hoy **no existen** en el
    formulario → se crean.
  - Controles involucrados (solo lectura de su valor, sin cambio estructural): `CONTROL_FORM_10037` (`PRENUMERADO`),
    `CONTROL_FORM_10039` (`CONTROL_IMPRESION`), `CONTROL_FORM_10041` (`EDITAR_NUMERO`, no participa de la regla).
  - `FORM_ONAFTERINSERTRECORD` (existente, llama a `PROC_INSERTAR_NRO_A_EMITIR`) no se toca; al cancelarse el insert
    en el `onBefore`, no se ejecuta.
- **Tools MCP**: `crear_evento_formulario` (×2, para `onBeforeInsertRecord` y `onBeforeUpdateRecord`), luego
  `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. `CK_TALONARIOS` se mantiene tal cual (sigue siendo la defensa final en base).
- **Dependencias**: ninguna nueva; no se agregan webservices/browsers/reportes a `dependencias/dependencias.json`.

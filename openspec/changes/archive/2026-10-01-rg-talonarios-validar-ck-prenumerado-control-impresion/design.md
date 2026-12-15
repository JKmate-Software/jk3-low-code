## Context

- `CK_TALONARIOS`: `CHECK ((CONTROL_IMPRESION = PRENUMERADO) OR (PRENUMERADO = 0))`. Las tres columnas
  (`PRENUMERADO`, `CONTROL_IMPRESION`, `EDITAR_NUMERO`) son `T_BOOLEAN NOT NULL DEFAULT 0`, así que no hay caso `NULL`
  que contemplar.
- Distribución actual en DESARROLLO (`PRENUMERADO`/`CONTROL_IMPRESION`): 0/0 = 68, 0/1 = 210, 1/1 = 509, 1/0 = 0
  (imposible por el CK). Confirma que 0/1 es legítimo y no debe bloquearse.
- El formulario `1111111672-talonarios` hoy no tiene `onBeforeInsertRecord` ni `onBeforeUpdateRecord`. Tiene
  `FORM_SCRIPTS` (funciones/handlers globales) y `FORM_ONAFTERINSERTRECORD` (llama a `PROC_INSERTAR_NRO_A_EMITIR`).
- Los tres checkboxes están en el mismo contenedor (`100203065`): `CONTROL_FORM_10037` (Prenumerado),
  `CONTROL_FORM_10039` (Exigir el control post impresión), `CONTROL_FORM_10041` (Editar Número).

## Goals / Non-Goals

**Goals:**
- Replicar exactamente la regla del CK en el cliente y cortar el guardado con un mensaje entendible.

**Non-Goals:**
- No se modifica el CK ni ningún objeto de BD.
- No se agrega lógica reactiva (auto-tildar/deshabilitar `CONTROL_FORM_10039` al tildar Prenumerado): la tarea pide
  validar al guardar; un comportamiento reactivo cambiaría la UX y queda fuera de alcance.
- No se intercepta genéricamente el mensaje de error del CK que devuelve el servidor (ver Decisiones).

## Decisions

1. **Validar en `onBefore*` en vez de capturar el error del CK.** La tarea admite ambas opciones. Validar antes evita
   el round-trip y no depende del texto del error de Firebird (que el ABM genérico muestra por su cuenta y no está
   expuesto a un evento del formulario de forma confiable). El CK queda como defensa final.
2. **Una función en `FORM_SCRIPTS`, invocada desde ambos eventos.** Siguiendo `jk3-javascript-conventions`
   (funciones declaradas solo en `SCRIPT`, eventos solo llaman funciones; variables con `let`; DOM con jQuery;
   `BSAlert` en vez de `alert`). Esbozo:
   ```js
   function validarPrenumeradoControlImpresion() {
       let prenumerado = $("#CONTROL_FORM_10037").is(":checked");
       let controlImpresion = $("#CONTROL_FORM_10039").is(":checked");
       if (prenumerado && !controlImpresion) {
           BSAlert("Si el talonario es prenumerado, debe tildar también 'Exigir el control post impresión'.");
           return false;
       }
       return true;
   }
   ```
   Y en `FORM_ONBEFOREINSERTRECORD` / `FORM_ONBEFOREUPDATERECORD`:
   `return validarPrenumeradoControlImpresion();`
3. **Lectura del checkbox con `.is(":checked")`.** Durante apply se confirma en `form.html` que el `ID` renderiza
   como `<input type="checkbox">`; si el control usa otro wrapper (p. ej. un switch con valor en `val()`), se adapta
   la lectura sin cambiar la regla.
4. **Mensaje** alineado al CK (unidireccional), con el título real del control ("Exigir el control post
   impresión"). Se descarta el texto bidireccional sugerido en la tarea porque bloquearía la combinación 0/1 válida.

## Risks / Trade-offs

- [El ID del control cambia en el futuro] → La regla queda atada a `CONTROL_FORM_10037`/`10039`; el CK en base
  sigue protegiendo los datos.
- [Otro cliente usa un CK distinto en `TALONARIOS`] → La regla se verificó en DESARROLLO; antes de liberar para
  OASIS NORTE SA, confirmar que el CK de su base es el mismo (la tarea pide verificarlo en la base del cliente).

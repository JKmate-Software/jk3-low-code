# Tasks

## 1. Diagnóstico (sin cambios)

- [ ] 1.1 En DESARROLLO, con Claude in Chrome, abrir el asiento 1332101, eliminar el ítem 311 y guardar, capturando
  el request del guardado (`read_network_requests`): anotar cómo viaja la fila eliminada (`_ESTADO_`, `_claves`,
  `_valores`, `COD_CUENTA`) y la respuesta del servidor
- [ ] 1.2 Repetir el borrado en otra grilla con tabla asociada de otro formulario y verificar con `SELECT` si borra;
  si borra, comparar su payload y la configuración de sus columnas clave con `CONTROL_FORM_5541`
- [ ] 1.3 Revisar los eventos del formulario que corren al guardar (`onBeforeUpdateRecord`, `antesEditarFilaForm`,
  `FORM_SCRIPTS`) por algo que toque filas eliminadas o `#GRID_DATA_5540`
- [ ] 1.4 Dejar la causa, con la evidencia, en `docs/explorations/73822-borrado-renglones-asientos-modulos.md` y
  presentarla al desarrollador: si es del formulario se sigue con el grupo 2; si es de la plataforma, se actualiza el
  change con `jkmate-update` (diagnóstico + issue para plataforma) antes de seguir

## 2. Corrección en el formulario (solo si la causa es del formulario)

- [ ] 2.1 Aplicar la corrección que defina 1.4 con las tools de estructura (`modificar_columna_grilla` con `POSICION`
  explícita) o editando el `.js` del evento existente, comentando el código anterior con fecha; releer en frío
- [ ] 2.2 `compilar_y_previsualizar` (formId 1111111530), esperar `exitoso: true` y releer `form.json`/`form.html`
  buscando los IDs tocados

## 3. Testing con Claude in Chrome (DESARROLLO)

- [ ] 3.1 Eliminar un renglón sin distribución y guardar: no está en `DET_ASIENTOS_MODULOS` y al reabrir no aparece
- [ ] 3.2 Eliminar dos renglones que se compensan (31 y 311 del asiento 1332101) y guardar: desaparecen y la diferencia
  del asiento sigue en 0
- [ ] 3.3 Con tres renglones distribuidos, eliminar uno y guardar: `IMPUTACIONES_DET_MOD` no tiene filas de ese
  renglón y los otros conservan centros, montos y porcentajes
- [ ] 3.4 Eliminar un renglón y cancelar sin guardar: el renglón sigue igual en la base
- [ ] 3.5 Agregar un renglón, cambiar la cuenta de otro y guardar: el alta y la edición siguen funcionando

## 4. Testing automatizado (Playwright)

- [ ] 4.1 Correr `npm test -- playwright/specs/_smoke.spec.js -g "1111111530-asientos_modulos" --project=DESARROLLO`
  desde la carpeta real del repo y verificar que pasa (solo `_smoke.spec.js`: `crm_paso3.spec.js` y
  `modificarcontratos.spec.js` rompen la carga de la suite completa con `loadConfig`)

## 5. Verificación manual

- [ ] 5.1 El desarrollador confirma en el sistema Delphi que eliminar un renglón de un asiento de módulo sigue
  funcionando igual (comparación de comportamiento, sin cambios del lado Delphi)

## 1. Preparación

- [ ] 1.1 Buscar `1002011628` (`ingreso_asientos`) en la central y tomarlo con `jkmate-form-checkout`. Verificación: existe `JK3-ADA/Forms/1002011628-ingreso_asientos/` y se leyó su `AGENTS.md`.
- [ ] 1.2 Elegir en DESARROLLO un asiento real con varias filas (`SELECT FIRST 5 COD_ASIENTO, CODIGO, COD_DATO_EJERCICIO, COD_EMPRESA FROM ASIENTOS ORDER BY COD_ASIENTO DESC` por `firebird-desarrollo`) y anotar su `COD_ASIENTO` y `CODIGO`. Verificación: datos anotados en esta task.
- [ ] 1.3 Reproducir el bug en la vista previa: abrir ese asiento y constatar que "Código" muestra un valor distinto del `CODIGO` guardado y que "Nro registro" queda vacío. Registrar `ABMForm.estado`, el contenido de `row` en `FORM_ONLOADRECORD` (`console.log` temporal) y el orden en que corren `FORM_ONLOADRECORD`, `ejercicio_ONSELECTITEM` y `empresa_ONSELECTITEM`. Verificación: hallazgos anotados en design.md (decisiones "Restaurar el código guardado" y "Nro registro").

## 2. Código del asiento en edición

- [ ] 2.1 En `eventos/1002011628-FORM_SCRIPTS.js`, `generarProxCodigo()` retorna sin llamar a `getProximoCodigoAsiento` ni tocar `codigo_asiento` cuando `ABMForm.estado != "2"`, con un comentario que explique por qué (los `onSelectItem` también corren al cargar un registro). Escribir el evento completo y releerlo en frío contra el original. Verificación: el diff muestra solo la guarda y su comentario.
- [ ] 2.2 Solo si 1.3 mostró que el valor ya se pisa antes de la guarda: en `eventos/1002011628-FORM_ONLOADRECORD.js`, conservar el `CODIGO` del registro y reponerlo en `codigo_asiento` después de cargar los combos. Si no hace falta, marcar la task como no aplicable, con el motivo. Verificación: escenario "La carga del registro dispara los eventos de los combos" en la vista previa.

## 3. "Nro registro" en edición

- [ ] 3.1 Corregir la causa encontrada en 1.3 para que "Nro registro" (`asiento`) muestre el `COD_ASIENTO` al abrir un asiento (requisito vigente de `ingreso_asientos/nro-registro-alta`). Si en DESARROLLO no se reproduce, anotarlo y dejar la verificación para Producción (task 5.2). Quitar los `console.log` temporales de 1.3. Verificación: al abrir el asiento de 1.2, "Nro registro" muestra su `COD_ASIENTO`.

## 4. Compilación y pruebas en DESARROLLO

- [ ] 4.1 `compilar_y_previsualizar` (`exitoso: true`) y releer en frío `form.html` buscando `generarProxCodigo` y `FORM_ONLOADRECORD`. Verificación: la guarda de 2.1 (y lo de 2.2/3.1, si aplica) está en el HTML compilado.
- [ ] 4.2 Escenarios "Apertura de un asiento existente" y "La carga del registro dispara los eventos de los combos": abrir el asiento de 1.2; "Código" muestra su `CODIGO` y en la red no aparece `getProximoCodigoAsiento`. Verificación: captura más la lista de requests.
- [ ] 4.3 Escenario "El usuario cambia el ejercicio o la empresa de un asiento existente": en el mismo asiento, cambiar la empresa y volver a la original sin grabar; el código no cambia y no se llama al webservice. Verificación: captura.
- [ ] 4.4 Escenario "Grabar una modificación no renumera el asiento": cambiar la leyenda de una fila del asiento de 1.2, grabar y consultar `SELECT CODIGO FROM ASIENTOS WHERE COD_ASIENTO = <1.2>`. Verificación: `CODIGO` igual al anotado en 1.2. Después, restaurar la leyenda original y grabar de nuevo.
- [ ] 4.5 Regresión del alta ("El código sugerido corresponde al ejercicio y la empresa elegidos" y "El código se recalcula al cambiar el ejercicio o la empresa"): Nuevo, elegir ejercicio y empresa (aparece `MAX+1`), cambiar de empresa (recalcula) y cancelar sin grabar. Verificación: captura de los dos valores y `ABMForm.estado == "2"`.

## 5. Envío y Producción de Flores

- [ ] 5.1 Enviar `1002011628` con `jkmate-form-checkout` (libera) y coordinar la sincronización a Producción de Flores. Verificación: el formulario figura liberado en la central.
- [ ] 5.2 Con el desarrollador conectado a Producción de Flores, abrir el asiento 18102836 sin grabar: "Código" muestra 18102836 y "Nro registro" muestra 1813705. Verificación: captura del desarrollador.

## Testing automatizado (Playwright)

- `ingreso_asientos` (1002011628) ya está en `playwright/formularios.json`: el smoke genérico confirma que el formulario abre y sus controles responden, sin spec propio. Se corre con `npm test -- -g "ingreso_asientos"` (toolchain aparte, ver `playwright/README.md`). No cubre la edición de un registro existente.

## Testing con Claude in Chrome

- Opcional: se pueden ejercitar las tasks 4.2 a 4.5 desde la vista previa de DESARROLLO, revisando la consola y los requests de red, para no depender solo de capturas manuales.

## Verificación manual

- 5.2 depende del acceso del desarrollador a Producción de Flores: requiere su captura.

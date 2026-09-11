## 1. Cambio de base de datos

- [x] 1.1 Escribir el script `CREATE OR ALTER PROCEDURE PROC_GET_VALORES_VARIABLE` en
      `db-scripts/formulario_servicio_sepelios/pendientes/20260909-filtrar-items-sin-variable.sql`,
      agregando `AND IT.COD_VARIABLE IS NOT NULL` al `WHERE` existente (`WHERE FTIC.MACRO =
      :MACRO_ENTRA`). Mismos parámetros de entrada y mismas columnas de `RETURNS` que hoy — no
      cambia la firma. Mantiene el naming/prefijo `PROC_GET_` ya usado (procedure de consulta
      simple, sin contrato `RESULTADO`/`MENSAJE_ERROR`, consistente con los demás `PROC_GET_*` de
      dataset del mismo módulo).
- [x] 1.2 Pedir confirmación explícita del desarrollador antes de ejecutar el script contra la
      instancia (regla de seguridad de datos del repo — ningún DDL se corre sin esa confirmación).
- [x] 1.3 Tras la confirmación, ejecutar el script (vía `query_database` si el agente puede, o
      pedirle al desarrollador que lo corra manualmente) y mover el archivo a
      `db-scripts/formulario_servicio_sepelios/aplicados/` con el mismo prefijo de fecha.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Crear/actualizar `playwright/specs/formulario_servicio_sepelios.spec.js` (crear el
      archivo si no existe todavía para este formulario) con un caso que abra el checklist para un
      servicio de sepelio nuevo (sin respuestas guardadas) y verifique que un item `Caracter` con
      `VALOR_DEFECTO_CHAR` configurado y sin variable asociada mantiene ese valor por defecto en el
      input después de que termine de cargar el formulario (esperar a que se resuelvan las
      llamadas de `GetItemsFormulario` y `PROC_GET_VALORES_VARIABLE`, no solo el primer render).
      Hecho contra datos reales de PLENITEST (COD_ITEM_TEMA=165 "TESTXDEFECTO") — test pasando.
- [x] 2.2 Agregar un caso equivalente para un item `TIPO='Lógico'` sin variable asociada
      (verificar que el checkbox no se fuerza a un estado por este camino) y, si existe algún item
      `TIPO='Fecha'`/`'Numérico'`/`'Entero'` sin variable configurado en la instancia de test,
      cubrirlo también. Hecho con COD_ITEM_TEMA=137 "Control Limpieza Sala" — test pasando. No hay
      item `Fecha`/`Numérico`/`Entero` sin variable en la instancia de PLENITEST para cubrir además.
- [ ] 2.3 Agregar un caso que confirme que un item CON variable asociada y CON valor ya guardado
      (`VARIABLES_FORMATOS`) sigue mostrando ese valor guardado sin cambios — regresión que este
      change no debe introducir. **Bloqueada, no completada**: escrito como `test.fixme()` con el
      motivo documentado inline en el spec — un bug real y separado (falta un `else` en
      `cargarDataAnt()` rama "crear", `100385004-FORM_SCRIPTS.js` ~L383-407) hace que
      `cargarVariables()` a veces nunca se invoque, y reabrir un `COD_FORM_HIST_SERV_SEP` existente
      para evitar esa rama dejó la carga colgada (ver 3.1/3.2). Investigar esos bugs por separado
      antes de retomar esta task.
- [ ] 2.4 Agregar un caso que confirme que una respuesta ya guardada del checklist (vía
      `Get_Resp_Form_Ser_Sep`/`HIST_FORM_TEMAS_ITEMS_TEMAS`, para un item CON o SIN variable
      asociada) se sigue cargando sin cambios — este camino no se toca y no debe regresionar.
      **Bloqueada, no completada**: mismo `test.fixme()` documentado que 2.3 — `FRAMEFORMGEN_
      guardarResultados` tira `TypeError: moment(...).val is not a function` en el primer item
      `Fecha`, cortando el guardado antes de llegar a crear un fixture nuevo de respuesta guardada;
      y reabrir el único registro real preexistente con respuesta guardada
      (`COD_FORM_HIST_SERV_SEP=99`) dejó la pestaña sin responder. Bugs reales, separados de este
      change, reportados aparte — no se tocan acá.

## 3. Testing con Claude in Chrome

- [ ] 3.1 Contra la instancia real (jk3-PLENITEST), abrir un checklist de Funeraria con al menos
      un item `Caracter` sin variable y con default configurado, y reproducir el flujo reportado
      originalmente (ver el default un instante y que se pise) para confirmar el estado ANTES de
      aplicar el script de BD. **No se pudo hacer en este orden**: el desarrollador confirmó y se
      aplicó el script (tarea 1.3) antes de que se pudiera abrir el navegador para capturar el
      estado "antes" — el bug ya no es reproducible contra esta instancia. Ya estaba confirmado en
      el diagnóstico previo a proponer el change (ver comentarios de la tarea 5884).
- [x] 3.2 Después de aplicar el script (tarea 1.3), repetir el mismo flujo y confirmar que el
      default ya no se pisa, leyendo la consola del navegador para verificar que
      `PROC_GET_VALORES_VARIABLE` ya no incluye esos items en su respuesta. Confirmado: TESTXDEFECTO
      (COD_ITEM_TEMA=165) quedó con "VALOR POR DEFECTO"; la consola solo logueó "Dibujando control
      #ITEM_TEMA-165" (creación) y no "llenado valor de control" para ese item — no volvió a
      aparecer en la respuesta de `PROC_GET_VALORES_VARIABLE`. También se confirmó, en la misma
      sesión, que items CON variable asociada (`Direccion Titular`, `Causa de defuncion`) sí se
      siguen resolviendo (sin y con valor guardado respectivamente) — sin regresión.

## 4. Verificación manual

- [ ] 4.1 Pedirle al desarrollador que confirme (idealmente con captura de pantalla) que, en un
      servicio de sepelio real con respuestas ya guardadas para algunos items, el checklist sigue
      mostrando esas respuestas correctamente después de aplicado el fix — cierre final del caso
      "item sin variable con valor ya guardado" discutido durante el diseño de este change.
      **Pendiente del desarrollador** — no se pudo armar un fixture limpio para verificarlo en esta
      sesión (ver 2.4); pedirle que lo confirme contra un caso real existente, o después de que se
      arregle el bug de `FRAMEFORMGEN_guardarResultados` que impide guardar hoy.

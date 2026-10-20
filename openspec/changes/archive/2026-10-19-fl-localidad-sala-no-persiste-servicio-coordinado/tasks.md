## 1. Confirmar la causa raíz antes de tocar código

- [x] 1.1 Con el navegador (consola abierta) y un servicio coordinado existente que tenga
      `COD_LOCALIDAD_SALA_SEP` guardado, reabrirlo y verificar si el evento
      `DDLSAL_ONSELECTITEM.js` (control `ddlSal`) se dispara como efecto del repintado que hace
      `cargarGrid()` en `JKSelectInstances["ddlSal"].selectItem(...)` (`FORM_SCRIPTS.js` línea 177) —
      agregar un `console.log` temporal al inicio de `DDLSAL_ONSELECTITEM.js` si hace falta para
      confirmarlo.
- [x] 1.2 Si se confirma la hipótesis de `design.md` (el `ONSELECTITEM` encadenado pisa
      `localidadsala` con `COD_LOCALIDAD_SALA`/`LOCALIDAD` de `Get_Datos_Sala`), continuar con la
      Sección 2. Si NO se confirma, documentar en este change qué se observó realmente (nuevo
      `design.md`/comentario) antes de seguir — no aplicar el fix de la Sección 2 a ciegas.

      **Confirmado** (2026-10-15, instancia PLENITEST, servicios 60620 y 60623): el console.log
      temporal en `DDLSAL_ONSELECTITEM.js` se dispara automáticamente al reabrir el servicio
      (`[TEMP DEBUG] DDLSAL_ONSELECTITEM disparado, value= 122`), como efecto del
      `JKSelectInstances["ddlSal"].selectItem(...)` de `cargarGrid()` — sin interacción manual del
      usuario. El bloque `if(COD_LOCALIDAD_SALA && LOCALIDAD)` se ejecuta y deja `localidadsala`
      deshabilitado (`disabled: true`) en ambos casos probados. En estos dos fixtures el valor final
      coincidió por casualidad con `COD_LOCALIDAD_SALA_SEP` ya guardado (la localidad del domicilio
      de esas salas coincide con la del servicio), por lo que el síntoma visible en estos casos
      puntuales fue solo el `disabled`, no un valor incorrecto — pero el mecanismo de sobrescritura
      que describe `design.md` queda confirmado.
- [x] 1.3 Quitar cualquier `console.log` temporal agregado en 1.1 antes de continuar.

## 2. Aplicar el fix (edición directa de eventos ya existentes)

- [x] 2.1 En `eventos/100385005-FORM_SCRIPTS.js`, dentro de `cargarGrid()`, inmediatamente antes de
      `JKSelectInstances["ddlSal"].selectItem(resultados[0].COD_SALA, resultados1[0].NOMBRE)`
      (línea ~177), agregar `window.SER_SALA_OMITIR_AUTOCOMPLETAR_LOCALIDAD = true;`.
- [x] 2.2 En `eventos/100385005-100381311-DDLSAL_ONSELECTITEM.js`, en el bloque
      `if(resultados[0].COD_LOCALIDAD_SALA && resultados[0].LOCALIDAD){ ... }` (líneas 19-24),
      envolver el `JKSelectInstances["localidadsala"].selectItem(...)` + `.disabled()` con el chequeo
      del flag: si `window.SER_SALA_OMITIR_AUTOCOMPLETAR_LOCALIDAD` es `true`, omitir ese
      autocompletado y apagar el flag (`= false`); si es `false`/`undefined`, mantener el
      comportamiento actual sin cambios.

      **Corrección (2026-10-19):** esta parte del fix no era suficiente — quedó confirmado que
      `JKSelectInstances["localidadsala"].enabled()` en la línea 3 del mismo archivo (fuera del
      bloque anterior, se ejecuta siempre que `value !== ""`) también limpia el valor del control
      como efecto secundario de su propia implementación (`cJKSelect.enabled()`,
      `api/jkselect.js:282-291`, hace `.val("")` incondicional). Esa línea corre *antes* de llegar al
      chequeo del flag, así que borraba el valor recién pintado por `cargarGrid()` sin importar el
      fix de 2.2. Se agregó la misma condición también ahí: `enabled()` solo se ejecuta si
      `!window.SER_SALA_OMITIR_AUTOCOMPLETAR_LOCALIDAD`. Recompilado (`compilar_y_previsualizar`,
      `exitoso: true`).
- [x] 2.3 Revisar que ningún otro control/evento del formulario dependa de que
      `DDLSAL_ONSELECTITEM.js` siempre pinte `localidadsala` al reabrir (por ejemplo, algo que lea
      `localidadsala` antes de que `cargarGrid()` termine) — si aparece algún caso, documentarlo aquí
      antes de dar el fix por cerrado.

      **Revisado**: el único otro evento que lee `localidadsala` es
      `100385005-100381314-CONTROL_FORM_100381314_CLICK.js` (guardado, `Insertar_Datos_Ser_Sala`),
      que solo lee `$("#localidadsala").val()` al hacer clic en "Guardar Cambios" — para ese momento
      tanto `cargarGrid()` como el `ONSELECTITEM` encadenado ya terminaron de resolver (son llamadas
      async disparadas en `FORM_ONLOAD`). Con el fix, ese valor sigue siendo
      `COD_LOCALIDAD_SALA_SEP` ya pintado. No se encontró ningún control/evento que dependa de que
      `ONSELECTITEM` pinte `localidadsala` antes de que `cargarGrid()` termine.

## 3. Compilar y verificar

- [x] 3.1 Llamar a `compilar_y_previsualizar` para el formulario `100385005-ser_sala` y esperar
      `exitoso: true` antes de seguir.
- [x] 3.2 Releer en frío `eventos/100385005-FORM_SCRIPTS.js` y
      `eventos/100385005-100381311-DDLSAL_ONSELECTITEM.js` para confirmar que el contenido guardado
      coincide con lo editado (el guardado de eventos vía archivo ya es atómico, pero confirmar
      igual tras compilar).

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/ser_sala.spec.js`, agregar un caso que: guarde una localidad en
      `localidadsala` para un servicio coordinado, reabra ese mismo servicio, y verifique que el
      control `localidadsala` muestra el mismo valor guardado (cubre el Requirement "Recuperación de
      la localidad del servicio coordinado al reabrir").
- [x] 4.2 Agregar un caso que guarde el servicio reabierto sin tocar `localidadsala` y verifique
      (por re-apertura o consulta directa) que `COD_LOCALIDAD_SALA_SEP` no cambió (cubre el
      Requirement "El guardado no sobrescribe la localidad con un valor vacío por un repintado
      incorrecto").
- [x] 4.3 Si el entorno de test tiene una sala con domicilio/localidad propia configurada
      (`Get_Datos_Sala` devuelve `COD_LOCALIDAD_SALA`/`LOCALIDAD` no nulos), agregar un caso que
      reabra un servicio con esa sala y confirme que `localidadsala` sigue mostrando la localidad del
      **servicio** (`COD_LOCALIDAD_SALA_SEP`), no la de la sala — este es el caso que hoy falla.

      **Nota**: el fixture usado (`COD_SERVICIO_CON_GUARDADO`=60646, `COD_SALA`=123) ya tiene
      domicilio propio no nulo (`PROC_GET_SALAS_SEPELIO_X_COD(123)` → `COD_LOCALIDAD_SALA=200193`
      ITAGUI), así que el test de 4.1 ya es el caso de 4.3: se guarda deliberadamente una localidad
      de servicio distinta a la propia de la sala (200134 MEDELLIN) para que la verificación al
      reabrir sea significativa. No hizo falta un tercer test separado.

      **Reverificado (2026-10-19)**, tras el fix completo de 2.2: `npx playwright test
      specs/ser_sala.spec.js` contra PLENITEST → los 2 tests de `localidadsala` (líneas 90 y 115,
      cubren 4.1/4.3 y 4.2) **pasan**. El único test que falla en esa corrida (`OBSERVA_INST_SERV`,
      línea 57) era por el fixture 60646 con `"ABCDEFG"` residual de una corrida previa incompleta de
      otro change — no relacionado a este fix. Se limpió el fixture (se vació `OBSERVA_INST_SERV` del
      servicio 60646 vía la UI/webservice del propio formulario, no SQL directo) y se volvió a correr
      toda la suite: **4/4 tests pasan**.

## 5. Testing con Claude in Chrome

- [ ] 5.1 Reproducir manualmente el flujo completo contra la instancia PLENITEST: crear/guardar una
      localidad en un servicio coordinado, cerrar, reabrir, y confirmar visualmente que el campo
      muestra el valor correcto antes y después de que termine de cargar toda la pantalla (incluido
      el repintado de `ddlSal`).

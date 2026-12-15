## 1. Estructura del formulario

- [x] 1.1 Con la tool MCP `crear_control`, crear el panel "Observaciones" en
      `100384967-funeraria_des_fin`, ubicado después del último panel de datos existente y **antes**
      de los botones fijos de acción (guardar, etc.) — no debajo de ellos.
      **Desvío real**: `crear_control` rechazó `tipoControl: "PANEL"` como inválido pese a que
      `TIPOS_CONTROLES.NOMBRE`/`MACRO` de la propia base confirman "PANEL" para `COD_TIPO_CONTROL=11`
      (mismo síntoma ya documentado en dos changes anteriores para HTMLBOX/PARRAFO/BUTTON —
      `listar_tipos_control` también devolvió `{}` vacío). El desarrollador creó el panel
      manualmente desde el IDE: `COD_PROCESO_SISTEMA_CONTROL 11258214`, `ID: CONTROL_FORM_11258214`,
      `COD_TIPO_CONTROL 11`, `RESPONSIVE col-md-12`. Quedó creado al final (`ORDEN` más alto); se
      reposicionó con `mover_control` a `ORDEN 10` (root), justo después de "Funciones de
      Operadores" (`11185484`, `ORDEN 9`) y antes de "Volver" (`10038333`, `ORDEN 11`) — nota:
      `nuevoControlAnteriorId` de `mover_control` inserta el control ANTES del ID indicado, no
      después como sugiere su descripción (confirmado empíricamente: dos intentos).
- [x] 1.2 Con la tool MCP `crear_control`, crear dentro de ese panel el control de texto libre tipo
      blob/textarea con ID `txtObsDestFin`, `RESPONSIVE` con clase Bootstrap `col-md-12` (sin
      estilos inline ni anchos fijos).
      **Desvío real**: mismo bug — `crear_control` rechazó `tipoControl: "TEXTAREA"` pese a
      coincidir con `TIPOS_CONTROLES.NOMBRE`/`MACRO` para `COD_TIPO_CONTROL=5`. El desarrollador
      creó el control manualmente: `COD_PROCESO_SISTEMA_CONTROL 11258215` (`ID` autogenerado
      `CONTROL_FORM_11258215`, `RESPONSIVE col-md-4`), dentro del panel `11258214`. Se corrigió con
      `modificar_control` a `ID: txtObsDestFin`, `RESPONSIVE: col-md-12`.
- [x] 1.3 Ejecutar `compilar_y_previsualizar` y, con la respuesta `exitoso: true`, releer en frío
      `form.json`/`form.html` buscando el panel y el control `txtObsDestFin` para confirmar que
      quedaron creados como se esperaba.
      **Nota de entorno**: tras el `modificar_control` de la task 1.2, el `form.json` montado en
      este checkout quedó con caché desactualizada para el control `11258215` (`ID`/`RESPONSIVE`
      viejos) pese a recompilar — mismo problema de mount local ya documentado en el change
      `2026-09-09-amo-habilitar-edicion-beneficiario-cheques-propios`. Se confirmó el estado real
      (`ID: txtObsDestFin`, `RESPONSIVE: col-md-12`, panel en `ORDEN 10` entre `11185484` y
      `10038333`) vía `obtener_estado_formulario` (fuente de verdad).

## 2. Cableado de guardado

- [x] 2.1 En `eventos/100384967-FORM_SCRIPTS.js`, función `guardarF(URL)`, reemplazar la línea
      comentada `//OBSERVACIONES_DF: $("#txtObs").val(),` (línea 248) por
      `OBSERVACIONES_DF: $("#txtObsDestFin").val(),` dentro del objeto `parametros` (parámetro
      enviado siempre, sin condicionarlo como los campos opcionales de más abajo).

## 3. Cableado de carga

- [x] 3.1 En `eventos/100384967-FORM_SCRIPTS.js`, función `cargarDatos()` (callback de éxito de
      `Get_Ser_Calle_Ser_Sep`), agregar el pintado de `resultados[0].OBSERVACIONES_DF` en
      `#txtObsDestFin` cuando no sea `null`, siguiendo el mismo patrón que las asignaciones vecinas
      (líneas 183-188).

## 4. Testing automatizado (Playwright)

- [x] 4.1 Crear `playwright/specs/funerariaDestinoFinal.spec.js` cubriendo: (a) cargar un servicio,
      escribir texto en `#txtObsDestFin`, guardar y verificar que el valor persiste al recargar el
      formulario; (b) abrir un servicio sin observación guardada y verificar que `#txtObsDestFin`
      aparece vacío.
      **Hallazgos reales durante la implementación**:
      - `FORM_ONLOAD.js` resuelve el servicio actual vía `WebserviceJKMT.Sesion.obtener("PCOD_SERVICIO_SEPELIO", ...)`,
        que pega contra `/sesiones/obtenerSesion` (sesión server-side) — **no** lee el querystring
        directamente (un `?COD_SERVICIO_SEPELIO=X` en la URL deja `#lblCodSerSep` vacío). El spec
        siembra la sesión con `POST /sesiones/guardarSesion` antes de navegar, mismo patrón que
        `crm_paso3.spec.js`.
      - Bug preexistente descubierto (no de este change, fuera de alcance): guardar un servicio
        completamente "en blanco" (sin destino final nunca cargado, ej. `COD_SERVICIO_SEPELIO
        190697`) hace que `Insertar_Dest_Final` devuelva `codError 999` / "The input string ''
        was not in a correct format." — `COD_SERVICIO_SEPELIO` llega vacío al webservice por una
        carrera entre `Sesion.obtener` (async) y el resto del onload cuando el servicio no tiene
        casi ningún campo opcional cargado. El spec de persistencia usa en cambio
        `COD_SERVICIO_SEPELIO 60646` (fixture real con destino final ya cargado, mismo usado por
        `formulario_servicio_sepelios.spec.js`), donde el guardado funciona correctamente.
      - Toolchain de Playwright para la instancia PLENITEST: nunca se había instalado
        `node_modules` en el `SpecsPath` propio de PLENITEST
        (`C:\Users\Usuario\Desktop\JAKEMATE\repos\jk3-low-code-plenitud\jk3-low-code`, sin
        `playwright/local/`). Se corrió en cambio desde el real path de la instancia DESARROLLO
        (`...\repos\jk3-low-code\jk3-low-code`, toolchain ya instalado), que ya tenía
        `playwright/local/PLENITEST.json` con `baseUrl`/credenciales — es donde se corren los
        tests contra CUALQUIER instancia en esta máquina, no solo DESARROLLO.
      - Corrido con `npm test -- specs/funerariaDestinoFinal.spec.js` (copiando el spec editado a
        ese real path primero, WinFsp no refleja ediciones de `Z:\PLENITEST` ahí en vivo): **2/2
        tests pasan**.

## 5. Verificación manual

- [x] 5.1 Verificar visualmente (captura o descripción explícita, con confirmación del
      desarrollador) que el panel "Observaciones" queda ubicado antes de los botones fijos de acción
      (no debajo) y respeta el layout responsive en al menos un ancho de pantalla reducido.
      Capturas tomadas con Playwright contra la instancia real (servicio `60646`, ancho 1400px y
      420px): panel ubicado correctamente después de "Funciones de Operadores" y antes de
      "Logística de Traslado"/"Consulta Servicio"/"Guardar Cambios"; en 420px el layout se apila
      en una sola columna sin recortes. Desarrollador confirmó ("se ve bien") pero pidió ajustar la
      etiqueta autogenerada "TEXTAREA 1" del control interno — corregido a "Observaciones" con
      `modificar_control` (`11258215`), recompilado y verificado con `obtener_estado_formulario`.

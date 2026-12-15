## 1. Implementación

- [x] 1.1 En `eventos/1002011678-FORM_SCRIPTS.js` (formulario `abm/frame_medios_cobros`, VFS
      `JK3-ADA/Forms/1002011678-frame_medios_cobros/`), editar `FRAME_MODCOBRO_CargarFrameBanco()`
      para, cuando `resultados.length > 0`, calcular por campo si `TITULAR`/`TIPO_DOCUMENTO`/
      `NRO_DOCUMENTO` viene NULL y, si alguno lo está, consultar `PROC_GET_CLIENTES_X_CODIGO` y
      completar solo esos campos puntuales con `NOMBRE`/`TIPO_DOCUMENTO`/`NRO_DOCUMENTO` del
      cliente, respetando los que ya tengan valor propio. Verificar leyendo el `.js` guardado.
- [x] 1.2 Confirmar que el caso `resultados.length == 0` (ninguna fila en
      `MEDIOS_COBROS_BANCOS`) sigue llamando a `FRAME_MODCOBRO_cargarDatosCliente("Banco")` sin
      cambios.
- [x] 1.3 Correr `compilar_y_previsualizar(formId: "1002011678")` y confirmar `exitoso: true`.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Creado `playwright/specs/frame_medios_cobros.spec.js` con los 4 casos:
      - Banco con `TITULAR`/`TIPO_DOCUMENTO`/`NRO_DOCUMENTO` propios → se muestran esos valores,
        sin llamar a `PROC_GET_CLIENTES_X_CODIGO` (espiado con `route()`).
      - Banco con fila existente y los 3 campos en NULL → se completan con nombre/documento del
        cliente.
      - Banco con solo `TITULAR` en NULL (caso mockeado vía `route.fulfill`, no existe hoy en
        DESARROLLO) → se completa solo `Titular`, `Tipo Documento`/`Nro Documento` propios quedan
        intactos.
      - Banco sin ninguna fila en `MEDIOS_COBROS_BANCOS` → fallback completo a datos del cliente,
        sin cambios.
      El frame se ejercita embebido en `111741427-cambio_medio_cobro` (tab "Modalidad de Cobro"),
      invocando `FRAME_MODCOBRO_AsignarCliente()`/`FRAME_MODCOBRO_cargarMedioCobro()` directo, ya
      que `frame_medios_cobros` no es un ABM navegable por su cuenta. Corrido
      `npm test -- specs/frame_medios_cobros.spec.js` — **los 4 casos pasan en verde**.

## 3. Verificación manual

- [x] 3.1 Guardar el medio de cobro después de cada uno de los 4 casos anteriores y confirmar que
      el flujo de guardado (`FRAMEMOD_COBRO_GUARDARMEDIOCOBRO_CLICK`) no se ve afectado — **el
      desarrollador confirmó explícitamente que la verificación manual pasó con éxito**.

## 4. Cierre

- [x] 4.1 Actualizar el Pedido de formulario JK3 (Pedido 10,
      `Pedido-2026-09-01-Fallback-Datos-Cliente-Medio-Cobro-Banco`) con `walkthrough.md` y
      `estatus: Completado` una vez verificado, vía `crear_o_actualizar_pedido_formulario` /
      `guardar_archivo_pedido`. **Hecho** — Pedido 10 cerrado con `estatus: Completado`,
      `walkthrough.md` cubre ambos alcances (fallback de cliente + nombre de banco, ver sección 5).

## 5. Mostrar nombre de banco (no código) al cargar medio de cobro Banco

- [x] 5.1 Linkear `PROC_GET_BANCOS` (`COD_METODO_WEBSERVICE` 10084681) como dependencia del
      formulario `abm/frame_medios_cobros` vía `linkear_webservice_formulario`, y confirmar que
      queda reflejado en `dependencias/dependencias.json`.
- [x] 5.2 En `eventos/1002011678-FORM_SCRIPTS.js`, editar `FRAME_MODCOBRO_CargarFrameBanco()` para
      resolver el nombre del banco a partir de `banco.COD_BANCO` (nueva función auxiliar
      `FRAME_MODCOBRO_mostrarNombreBanco`, consulta `PROC_GET_BANCOS` y filtra client-side por
      `COD_BANCO`), setear `$("#FRAME_MODCOBRO_BAN_BANCO").val(...)` con ese nombre y
      `FRAME_MODCOBRO_COD_BANCO` con el código — mismo patrón que
      `FRAME_MODCOBRO_BAN_BANCO_CLICKBUSCAR`. No se tocó `guardarMedioCobroBanco` (ya lee la
      variable, no el `.val()`).
- [x] 5.3 Correr `compilar_y_previsualizar(formId: "1002011678")` y confirmar `exitoso: true`.
      **Gotcha descubierto**: `frame_medios_cobros` es un Frame embebido — su script compilado
      queda inlineado dentro del HTML del formulario CONTENEDOR (`abm/cambio_medio_cobro`,
      COD_PROCESO_SISTEMA `111741427`) en el momento en que el CONTENEDOR se compila, no en vivo.
      Compilar solo el frame hijo no alcanza: la app seguía sirviendo la versión vieja de
      `FRAME_MODCOBRO_CargarFrameBanco()` hasta recompilar también el contenedor
      (`compilar_y_previsualizar(formId: "111741427")`). Confirmado con un test descartable que
      inspeccionó `window['FRAME_MODCOBRO_mostrarNombreBanco']` en runtime antes/después. Cualquier
      cambio futuro a este frame necesita el mismo paso extra.
- [x] 5.4 Extender `playwright/specs/frame_medios_cobros.spec.js` con un caso nuevo que confirme
      que `#FRAME_MODCOBRO_BAN_BANCO` muestra el nombre del banco (no el código numérico) al
      cargar un medio de cobro Banco existente. Corrido
      `npm test -- specs/frame_medios_cobros.spec.js` — **los 5 casos pasan en verde** (los 4 ya
      existentes + este nuevo).
- [x] 5.5 Evaluar con el desarrollador si este alcance también se anota en el Pedido 10
      (`spec.md`/`plan.md`) o si alcanza con quedar documentado acá — no asumir. **Decidido**: sí,
      se anota también en el Pedido 10 (ambos cambios se implementaron juntos en la misma sesión de
      trabajo). Cubierto en `walkthrough.md` del Pedido 10 al cerrarlo (tarea 4.1).

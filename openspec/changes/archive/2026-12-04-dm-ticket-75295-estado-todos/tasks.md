## 1. Retomar el formulario

- [x] 1.1 Liberar la inspección (`liberar_inspeccion_formulario(100841184)`) y retomar el formulario con `jkmate-form-checkout`: `buscar_formulario_vcs` y, según el `ESTADO`, `solicitar_formulario_vcs` o `tomar_formulario_vcs`, cada uno con su ok. Verificar que `JK3-ADA/Forms/100841184-listado_comprobantes_asignados/` está montado y releer su `AGENTS.md`.

## 2. Control "Todos"

- [x] 2.1 Confirmar en `form.json` que no existe un control con ID `RADIO_TODOS`. Crear con `crear_control` el radio `RADIO_TODOS` (`COD_TIPO_CONTROL` 3), `TITULO` "Todos", padre `CONTROL_FORM_100842393` (panel Estado), `ORDEN` 5, `RESPONSIVE` `col-md-4`. Verificar en la respuesta el `COD_PROCESO_SISTEMA_CONTROL` nuevo. Hecho: control 1117412587. Los `ORDEN` reales del panel ya eran 1-5 (no los vistos en la inspección), así que el 5 empató con Cobros; se corrigió con `mover_control` (Ventas antes de Todos) y quedó Todos con `ORDEN` 6, último del panel.

## 3. Eventos

- [x] 3.1 Reescribir completo `eventos/100841184-FORM_SCRIPTS.js` sumando `$("#RADIO_TODOS").attr("name", "RadiosForm");` junto a las otras cinco líneas de `RadiosForm`. Releer en frío y compararlo con el original: la única diferencia es esa línea (siguen `bloquearControles`, `bloquearSelectTalonario`, `bloquearNroComprobante`, `bloquearRangoTalonario`, `llenarCombos` y `generateAsExcel`).
- [x] 3.2 Reescribir completo `eventos/100841184-FORM_ONLOAD.js` agregando `$("#RADIO_TODOS").prop("checked", true);` después de `llenarCombos();`. Releer en frío: siguen `bloquearControles();`, `llenarCombos();` y `$("#btnImprimir").hide();`.
- [x] 3.3 Reescribir completo `eventos/100841184-1701813-BTNEXPORTAR_CLICK.js`: sumar `RADIO_TODOS` a la validación "Seleccione el tipo de listado" y agregar a la cadena `if/else if` la rama de `RADIO_TODOS` que pone en 1 `P_INCLUIR_ASIGNADOS`, `P_INCLUIR_DESASIGNADOS`, `P_INCLUIR_VENTAS` y `P_INCLUIR_COBRANZAS`, sin `P_INCLUIR_SIN_ASIGNAR`. Releer en frío y compararlo con el original: siguen iguales las validaciones de fechas, la construcción de `parametros`, el spinner, el deshabilitado de `btnExportar`, el aviso de sin datos, el filtrado de `RESULTADO`/`MENSAJE_ERROR` y el `BSAlert(error)`.
- [x] 3.4 Llamar a `compilar_y_previsualizar(100841184)`, esperar `exitoso: true` y releer en frío `form.json` (`RADIO_TODOS` tipo 3, hijo de `CONTROL_FORM_100842393`) y `form.html` (`id="RADIO_TODOS"` dentro del panel Estado).

## 4. Testing automatizado (Playwright)

- [x] 4.1 El formulario `listado_comprobantes_asignados` (100841184) ya está en `playwright/formularios.json`: lo cubre el smoke genérico y no hay spec que escribir. Correr `npm test -- -g "listado_comprobantes_asignados" --project=DESARROLLO` y verificar que pasa. Es solo smoke: confirma que el formulario abre, no el comportamiento de "Todos".

## 5. Verificación manual

- [x] 5.1 En DESARROLLO, con confirmación del desarrollador (captura o descripción explícita): al abrir, "Todos" aparece en el lugar libre al lado de "Utilizados en ventas" y viene elegido; elegir otro estado desmarca "Todos" y viceversa; exportar con "Todos" no muestra "Seleccione el tipo de listado". Si "Todos" no queda en ese lugar, ajustar su posición con `mover_control` (pasando `nuevoContenedorPadreId`) y volver a compilar. Verificada en tepic-test en lugar de DESARROLLO, por decisión del desarrollador (2026-12-04): "Todos" aparece en el lugar libre al lado de "Utilizados en ventas", viene elegido y es excluyente con los otros estados.

## 6. Cierre del formulario

- [x] 6.1 Volver a enviar el formulario 100841184 con `jkmate-form-checkout` (`enviar_formulario_vcs`, con ok) y verificar que la carpeta deja de estar en `JK3-ADA/Forms/`.

## 7. Verificación en tepic-test

- [x] 7.1 Después del pase, en tepic-test (recargando con Ctrl+F5), con confirmación del desarrollador: con "Todos", un talonario usado en el período y receptor vacío, el Excel trae filas de varios estados y personas, sin "Pendiente de asignar"; con una persona en Receptor, solo filas de esa persona; con "Asignados", solo filas de ese estado. Confirmado por el desarrollador el 2026-12-04 en tepic-test: talonario "Recibo FR Cobra1 AL" (10458), "Todos", 01/10/2026 a 03/12/2026, receptor vacio -> varias filas de distintos estados, todas de LOPEZ GALAVIZ PABLO IVAN (es el unico receptor que tuvo ese talonario en todo el año, verificado en HIST_ASIG_COMP_NO_EMITIDOS). Talonario "Recibo BR COBRA3 BA" (10469), mismo periodo, receptor vacio -> salieron los dos receptores (VILLALOBOS HERNANDEZ JHOAN DORIAN y GILBERTO ANTONIO VILLARREAL FLORES). Con una persona elegida en Receptor, salieron solo sus filas (confirmado aparte por el desarrollador). Al limpiar el Receptor con la X y volver a exportar, salieron de nuevo todas las personas (confirmado por el desarrollador). Con "Asignados" solo, el Excel trajo filas solo de ese estado (confirmado por el desarrollador). Con "Todos" y un periodo sin movimientos, aparecio "No hay datos para los filtros seleccionados" (confirmado por el desarrollador). "Pendientes" sin cambios: con "Recibo BR COBRA3 BA" dio "No hay datos" (correcto, ese talonario no tiene folios pendientes en tepic-test: 15617 cargados, 0 sin historial); con "Recibo MT CAJA AF" (50 pendientes a nombre de VIRIDIANA SIBONEY GAMBOA NUÑEZ) salieron los pendientes (confirmado por el desarrollador).

## 1. Helpers de spinner y bloqueo en FORM_SCRIPTS

- [x] 1.1 En `eventos/1111210224-FORM_SCRIPTS.js` (evento ya existente: se edita el `.js` directo, no
      se usa `crear_evento_formulario`), agregar la bandera de módulo `_salidaEnCurso = false` y las
      funciones `IniciarSalidaLarga()` / `FinalizarSalidaLarga()` según `design.md` §2: mostrar/ocultar
      `$(".spinner2")`, `prop("disabled", …)` sobre `#btn_exportar` y `#CONTROL_FORM_111121586`, y
      corte por reentrada (`IniciarSalidaLarga()` devuelve `false` si ya hay una salida en curso).
- [x] 1.2 En la misma `FORM_SCRIPTS`, quitar de `MostrarReporte` los `$(".spinner2").show()` y
      `$(".spinner2").hide()` (los tres: el inicial, el de `completado` y el de `error`), dejando el
      control del spinner exclusivamente en el wrapper del handler (`design.md` §5). No tocar el resto
      de la lógica de `MostrarReporte` ni su rama `existePrecompilador("PRJ_PLENITUD")`.
- [x] 1.3 Verificar que ninguna otra función de `FORM_SCRIPTS` (`llenargrilla`, `BT_Actualizar_Click`,
      `CargarUsuarios`, `CHK_IncluirBajas_Change`) quede tocando `.spinner2` ni el estado `disabled`
      de los dos botones.

## 2. Handler de Exportar

- [x] 2.1 En `eventos/1111210224-11185954-BTN_EXPORTAR_CLICK.js` (evento existente, edición directa
      del `.js`), envolver todo el cuerpo actual en el patrón de `design.md` §4:
      `if (!IniciarSalidaLarga()) return;` + `setTimeout(function () { try { …cuerpo actual… } finally
      { FinalizarSalidaLarga(); } }, 0);`.
- [x] 2.2 Confirmar que los dos cortes por validación del cuerpo (`BSAlert("Favor Seleccionar una
      caja")` y el camino donde `Cb_Usuario` está vacío) quedan dentro del `try`, de modo que el
      `finally` los libere, y que el callback de error de
      `WebserviceJKMT.Ejecutar("PROC_GET_CONSULTACAJA_JK3", …)` no apaga el spinner por su cuenta.
- [x] 2.3 Revisar que `dsdatos` siga estando definida en el alcance correcto tras la envoltura (hoy es
      una global implícita) y que `XLSX.writeFile(wb, filename)` siga siendo la última instrucción del
      `try`.

## 3. Handler de Reporte

- [x] 3.1 En `eventos/1111210224-111121586-CONTROL_FORM_111121586_CLICK.js` (evento existente, edición
      directa del `.js`), reemplazar el `Previsualizar_ConsultaCaja();` suelto por el mismo patrón:
      `if (!IniciarSalidaLarga()) return;` + `setTimeout(… try { Previsualizar_ConsultaCaja(); }
      finally { FinalizarSalidaLarga(); } …, 0);`.
- [x] 3.2 Comprobar que las dos salidas tempranas de `Previsualizar_ConsultaCaja` (`BSAlert("Favor
      Seleccionar una caja")` y `BSAlert("Favor Seleccionar un Usuario")`) desembocan en el `finally`
      del wrapper, sin necesidad de agregar `FinalizarSalidaLarga()` dentro de la función.
- [x] 3.3 Verificar que la rama `existePrecompilador("PRJ_PLENITUD")` de `MostrarReporte` (que sale por
      `ReporteJKMT.stimulsoft` con `return true`) queda cubierta por el spinner del wrapper.

## 4. Reordenar Chk_IncluirBajas por encima de Cb_Usuario

- [x] 4.1 Con la tool MCP `mover_control` (o `modificar_control` sobre la propiedad `ORDEN`, según lo
      que acepte la tool para el caso), dejar dentro del DIV `CONTROL_FORM_111121573` (`111121573`) el
      orden: `Chk_IncluirBajas` (`1117412255`) 1, `Cb_Usuario` (`111121572`) 2, `Cb_Empresa`
      (`111121575`) 3, `CONTROL_FORM_111747762` ("Todas", inactivo) 4, `OP_Abierta` (`111121577`) 5,
      `OP_Cerrada` (`111121576`) 6.
- [x] 4.2 No modificar `RESPONSIVE` de ninguno de esos controles: `Chk_IncluirBajas` queda en
      `col-md-10` (`design.md` §6). No editar `form.json` ni `form.html` a mano — son de solo lectura.

## 5. Compilación y verificación en frío

- [x] 5.1 Al terminar toda la tanda (eventos + reordenamiento), llamar a
      `compilar_y_previsualizar(1111210224)` y **esperar la respuesta**, confirmando `exitoso: true` /
      `compiladoExitosamente: true`.
- [x] 5.2 Releer en frío `JK3-ADA/Forms/1111210224-ConsultaCaja/form.json` buscando los `ID` puntuales
      (`Chk_IncluirBajas`, `Cb_Usuario`, `Cb_Empresa`, `OP_Abierta`, `OP_Cerrada`) y confirmar los
      `ORDEN` nuevos y que `RESPONSIVE` no cambió.
- [x] 5.3 Releer en frío `form.html` buscando `Chk_IncluirBajas` y `Cb_Usuario` y confirmar que el
      `<input type="checkbox">` del check aparece antes del `<select>` del combo dentro del bloque de
      filtros.

## 6. Verificación manual

> Playwright no corre en este entorno, así que este change no lleva grupo de testing automatizado:
> toda la cobertura se verifica a mano. **Cada ítem exige confirmación explícita del desarrollador**,
> preferentemente con captura; si no hay captura, con una descripción explícita de lo que vio.

- [x] 6.1 Con un usuario con `VER_TODAS_CAJAS_RESUELTO = 1`, confirmar que `Chk_IncluirBajas` se ve por
      encima de `Cb_Usuario` dentro del bloque de filtros, y que `Cb_Usuario` sigue por encima de
      `Cb_Empresa` y de los radios `OP_Abierta` / `OP_Cerrada`. Confirmación con captura.
- [x] 6.2 Con un usuario con `VER_TODAS_CAJAS_RESUELTO = 0`, confirmar que el check sigue oculto
      (`CargarUsuarios` esconde su `.form-group`) y que no queda un hueco por encima del combo.
      Confirmación con captura.
- [x] 6.3 Exportar una caja con muchos movimientos y confirmar que el spinner `.spinner2` se ve durante
      toda la espera y no "parpadea" — es el punto que valida la decisión de `setTimeout` de
      `design.md` §4. Confirmación con captura.
- [x] 6.4 Durante esa misma exportación, confirmar que `#btn_exportar` y `#CONTROL_FORM_111121586`
      quedan deshabilitados, y que ambos se rehabilitan al terminar. Confirmación con captura.
- [x] 6.5 Doble click sobre `#btn_exportar`: confirmar en la pestaña Network del navegador que hubo una
      sola llamada al webservice de `PROC_GET_CONSULTACAJA_JK3` y que se descargó un único `.xlsx`.
      Confirmación con captura de Network.
- [x] 6.6 Click en `#CONTROL_FORM_111121586` mientras corre la exportación: confirmar que no se dispara
      la generación de `CR_ConsultaCaja_JK3`.
- [x] 6.7 Click en `#CONTROL_FORM_111121586` sin valor en `#Cb_Usuario`: confirmar que aparece el
      `BSAlert("Favor Seleccionar un Usuario")`, que `.spinner2` no queda visible y que ambos botones
      quedan habilitados. Ídem con `#btn_exportar` sin fila seleccionada en `GRILLACAJAS`
      (`BSAlert("Favor Seleccionar una caja")`).
- [x] 6.8 Generar el reporte en una instalación con `existePrecompilador("PRJ_PLENITUD")` verdadero y en
      otra con falso, confirmando en ambas que el spinner se ve y que los botones se bloquean y se
      rehabilitan. Si solo hay una de las dos disponible, dejarlo explícito y acordar con el
      desarrollador cómo cubrir la otra.
- [x] 6.9 Confirmar que el archivo `.xlsx` se descarga efectivamente en Chrome y en el navegador que usa
      el cliente, dado el riesgo de descarga diferida anotado en `design.md`. Confirmación con captura.
- [x] 6.10 Confirmar que el layout del bloque de filtros con el check arriba se ve correcto en
      escritorio y en pantalla angosta (el check mantiene `col-md-10`). Confirmación con captura.

## Context

Estado actual (motivación en proposal.md):

- La lógica de Registrar está escrita directo en los eventos click
  (`CONTROL_FORM_100383290_CLICK.js`, `CONTROL_FORM_100383292_CLICK.js`). Buscar ya está en
  `FORM_SCRIPTS.js` (`buscarCredito`, `buscarCuota`).
- Registrar hace dos pasos:
  1. Marca la selección en la tabla semi con `Insertar_Sel_Semi_Rend_Cre/_Cuo`, en llamadas
     **sincrónicas** (último argumento `false`) y una por fila seleccionada.
  2. Llama a la generación (`Get_Fac_Comp_Rend_Cred` / `Get_Fac_Comp_Rend_Cuo_per`) en forma
     asincrónica.
- Una llamada sincrónica bloquea el hilo del navegador: un `$("#spinner").show()` que se ejecuta
  justo antes no llega a pintarse.
- `PROC_FAC_COMP_REND_CRED` no tiene `SUSPEND`: `Get_Fac_Comp_Rend_Cred` devuelve `[]`, y el
  `BSAlert(resultadosGrid[0].MENSAJE_ERROR)` actual lanza un `TypeError`.
- `PROC_FAC_COMP_REND_CUO_PER` devuelve una fila con `RESULTADO`/`MENSAJE_ERROR`.
  - `MENSAJE_ERROR` = "Algunas cuotas no se facturaron" cuando alguna configuración falla, aunque
    `RESULTADO` pueda valer 1 por la última que sí se facturó.
  - Valida que vengan tipo de comprobante (de clase Factura) y talonario.
- Los checks `IN_CHECK` / `IN_CHECK_CUO_PER` (checkbox, `COD_TIPO_CONTROL` 2) no tienen eventos.
  `change` (17) figura en `relaciones_controles` para el tipo 2. Cada combo está envuelto en un
  `div.form-group[data-COD_PROCESO_SISTEMA_CONTROL=<id>]`.

## Goals / Non-Goals

**Goals:**
- Llevar la lógica de los eventos a funciones en `FORM_SCRIPTS.js` (convención JK3: los eventos
  solo llaman funciones) y dejar un único punto para el resultado, el spinner y la limpieza.

**Non-Goals:**
- No modificar procedures ni webservices. Tampoco agregar `SUSPEND` a `PROC_FAC_COMP_REND_CRED`; el
  JS tolera la respuesta vacía.
- No reemplazar el loop de `Insertar_Sel_Semi_Rend_*` por una llamada en bloque (BLOB), aunque la
  convención lo pide: requiere tocar el SP. Queda como mejora aparte.
- No tocar los checks "Solo clientes con Cuit" ni el parámetro `PFILTRAR_CUIT_COMPLETO`.
- Solapa "Otros Comprobantes": fuera de alcance.

## Decisions

1. **Funciones nuevas en `FORM_SCRIPTS.js`**
   - `registrarCredito()` y `registrarCuota()`: validaciones, spinner, selección, generación y
     resultado.
   - `aplicarVisibilidadComprobante(idCheck, idTipCom, idTal)`: muestra u oculta los combos.
   - `finalizarRegistro(solapa, mensajeError)`: limpia o conserva la grilla y oculta el spinner.

   Los click de Registrar y los nuevos `change` de los checks solo llaman a esas funciones.
   Alternativa descartada: dejar la lógica en cada click, porque duplica el manejo del spinner y del
   resultado.

2. **Mostrar/ocultar con el contenedor del combo**: `$("#ddlTalCuo").closest(".form-group")
   .toggle(tildado)`. Así se oculta el combo con su label, sin usar estilos inline de ancho y sin
   tocar `RESPONSIVE`. No se limpia el valor al ocultar: si el usuario vuelve a tildar el check,
   recupera lo que había elegido. Alternativa descartada: la propiedad `VISIBLE` del control, que no
   está implementada en JK3.

3. **Spinner**: `$("#spinner").show()` y el resto del proceso dentro de `setTimeout(fn, 0)`. Así el
   navegador pinta el spinner antes de las llamadas sincrónicas. Las llamadas a
   `Insertar_Sel_Semi_Rend_*` siguen sincrónicas para no cambiar el orden que garantiza que la
   selección esté grabada antes de generar. El botón se deshabilita al empezar. `finalizarRegistro` lo rehabilita solo si
   no se llegó a generar nada (error al marcar la selección) o si la generación terminó bien. Si la
   generación informó error, queda deshabilitado hasta la próxima búsqueda, como ya hacía Cuotas:
   así se evita volver a facturar filas que siguen seleccionadas en la tabla semi. Alternativa descartada: encadenar todo en asincrónico con callbacks, porque
   cambia más código del necesario para el mismo resultado visible.

4. **Criterio de éxito**
   - Cuotas: éxito = la fila de respuesta trae `MENSAJE_ERROR` vacío. No se usa `RESULTADO == 1`,
     que puede ser 1 aunque haya filas sin facturar.
     - Con error, se muestra `MENSAJE_ERROR` y se recarga `GRILLA_RESUL_CUO` con
       `PROC_GET_COMP_REND_CUO_PER` (comportamiento actual).
     - Con éxito, `FuncionesGrillas.llenarGrilla("GRILLA_RESUL_CUO", [])` y `$("#FILTRO_CUOTA").val("")`.
   - Créditos: si la respuesta trae filas y `MENSAJE_ERROR` tiene valor, error. Si no, éxito.
     - Como hoy el SP no devuelve filas, en la práctica siempre es éxito: no hay forma de saber
       desde el JS qué filas fallaron.
   - Se usa `llenarGrilla(id, [])` porque `limpiarGrilla` no figura en `skills/api/api-grillas.md`.

5. **Usuario**: `COD_USUARIO: _cod_usuario` en ambas generaciones. Es la variable global de sesión
   que ya usa el Registrar de Cuotas.

6. **Fechas**
   - `FORM_ONLOAD`: `$("#txtFecCre").val(moment().format("DD/MM/YYYY"))` (lo mismo para
     `txtFecCuo`), y después `aplicarVisibilidadComprobante` para los dos checks.
   - La `FECHA` de Créditos pasa a
     `moment($("#txtFecCre").val(), "DD/MM/YYYY").format("YYYY-MM-DD")` (EVT-03). Hoy se manda
     `DD/MM/YYYY` y Firebird puede leerla como mes/día.

7. **Código reemplazado**: el bloque comentado al final de `CONTROL_FORM_100383292_CLICK.js` (versión
   anterior) se conserva comentado. El código vivo que se reemplaza se deja comentado con fecha e
   iniciales (`// 2026-11-26 DM: …`), según la convención de no borrar código.

## Risks / Trade-offs

- [Créditos no informa filas fallidas porque el SP no devuelve resultado] → la grilla se limpia
  igual. Si un crédito no tenía talonario o tipo de factura definido, el usuario no se entera.
  Mitigación: con el check obligatorio, el SP siempre usa los combos y ese caso no se da. Queda
  anotado como mejora (agregar `SUSPEND` al SP) fuera de este change.
- [Cambio de usuario en la factura de Créditos] → quien usaba el combo para facturar a nombre de
  otro deja de poder hacerlo. Es lo que se pidió y está marcado como BREAKING en la propuesta.
- [`setTimeout` + llamadas sincrónicas] → el spinner se ve, pero queda estático (sin animación)
  mientras corren las llamadas sincrónicas. Es aceptable: lo que se busca es que el usuario sepa que
  está procesando.
- [`_cod_usuario` indefinido en algún contexto de ejecución] → ya se usa en Registrar Cuotas, así que
  existe en este formulario. Se verifica en la prueba en navegador.

## Migration Plan

Solo JS. Para revertir, volver a escribir la versión anterior de cada evento (queda versionada en la
BD por `COD_MODIFICACION`). Los dos eventos `change` nuevos no se pueden borrar con una tool; para
desactivarlos, se reescribe su código vacío.

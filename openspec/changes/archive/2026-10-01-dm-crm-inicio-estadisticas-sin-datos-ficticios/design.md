## Context

- `cargarEstadisticas(TIPO)` (`eventos/112335116-FORM_SCRIPTS.js:31`) se llama desde el `FORM_ONLOAD`
  con `"MES"` y desde el toggle Mes/Año (`FORM_SCRIPTS.js:24` con `"MES"`, `:27` con `"ANIO"`).
  Ejecuta el webservice `PROC_GET_ESTADISTICAS_CRM` y escribe `resultados[0].*` en los labels,
  concatenando prefijos/sufijos sin chequear nulos (`resultados[0].MORA + "%"`, etc.).
- El SP `PROC_GET_ESTADISTICAS_CRM (COD_USUARIO INTEGER, TIPO VARCHAR(20))` asigna literales a
  todas sus columnas de salida salvo `FECHA_ACTUAL`. Se verificó contra `RDB$PROCEDURE_SOURCE` de la
  instancia DESARROLLO, que coincide con `dependencias/webservices/PROC_GET_ESTADISTICAS_CRM.md`.
- Los labels viven en el HTMLBOX `CONTROL_FORM_1117411295`, que es el primero en el DOM. Hoy
  `lblValorComisiones` trae el texto precargado "Ventas potenciales: $4".

## Goals / Non-Goals

**Goals:**
- Que el cambio sea retrocompatible: la misma firma del SP y los mismos labels, de modo que un
  cálculo real futuro solo tenga que tocar el SP.

**Non-Goals:**
- Calcular indicadores reales.
- Corregir los IDs duplicados: el HTMLBOX `CONTROL_FORM_112332183`, dentro del DIV
  `CONTROL_FORM_1117411293`, repite `lblNroCotizaciones`, `lblValorComisiones`, `lblCalificacion`,
  etc. Como `$("#id")` de jQuery solo toma el primer elemento, ese bloque nunca recibe valores y
  queda vacío.
- El texto fijo "2026" del toggle de año en `CONTROL_FORM_1117411295`.
- Reemplazar el `alert(error)` que ya existe en el callback de error de `cargarEstadisticas`.

Los tres puntos son observaciones para un change aparte.

## Decisions

1. **El SP devuelve `NULL` en lugar de eliminar columnas o ramas.** Así se mantienen la firma y el
   webservice registrado, sin tocar `PARAMS_METODOS_WEBSERV` ni el consumidor. Se conserva el
   `IF (:TIPO = 'MES') ... ELSE IF (:TIPO = 'ANIO')` aunque hoy las dos ramas sean iguales, porque
   el cálculo real va a diferir por período.
   *Alternativa descartada*: devolver `''` (no aplica, porque las columnas son `INTEGER`/`NUMERIC`)
   o `0` (sería otro dato engañoso).
2. **El formateo va en una función del `SCRIPT`.** Se agrega `formatoEstadistica(valor, prefijo,
   sufijo)` en `FORM_SCRIPTS`, declarada como función camelCase (según la convención
   `jk3-javascript-conventions`: funciones solo en `SCRIPT`, variables con `let`, DOM con jQuery
   `.text()`). Devuelve `"—"` si el valor es `null`, `undefined` o `""`; si no, devuelve
   `prefijo + valor + sufijo`. El `0` es un dato válido y se muestra.
   *Alternativa descartada*: un chequeo inline por label (duplica la lógica en ocho lugares).
3. **Si no vienen filas, se usa guion.** Si `resultados` viene vacío, todos los labels muestran "—"
   en lugar de romper con `resultados[0]` indefinido (la convención pide chequear el array antes de
   indexar).
4. **"—" como texto sin dato.** Mantiene el mismo criterio que el change
   `quitar-hardcodeo-resumen-crm-ventas` (`crm_ventas`), para que el CRM sea consistente.
5. **El código reemplazado se comenta, no se borra.** Las líneas `.text(...)` originales quedan
   comentadas con fecha, según la convención "no borrar código, comentarlo".
6. **El HTML precargado se limpia vía MCP.** El literal "Ventas potenciales: $4" se quita con
   `modificar_control` sobre la propiedad `TEXTO` de `CONTROL_FORM_1117411295`, reemplazando solo
   ese span por `<span id="lblValorComisiones"></span>`; el resto del HTML queda igual.
7. **Dos bloques se ocultan con `.toggle(hayDato)`.** Para "Cotizaciones por cerrar" y "días sin
   actividad" se usa `.toggle(hayDato)` de jQuery en lugar de un `.hide()`
   suelto, para que el bloque reaparezca si en la otra vista (Mes/Año) llega un valor. `hayDato`
   sigue el mismo criterio que `formatoEstadistica`: `null`, `undefined` y `""` no son dato; el `0`
   sí lo es. Los contenedores se ubican partiendo del label, dentro de `CONTROL_FORM_1117411295`, y
   no por clase global: `$("#lblDiasActividad").closest(".destacado-dias")`. En cotizaciones, se ocultan `#lblNroCotizaciones`
   y su hermano `.destacado-titulo`, y la flecha `<a href="/abm/crm_cotizaciones">` queda visible.
   Partir del ID evita tocar el bloque duplicado de `CONTROL_FORM_112332183`.
   *Alternativa descartada*: ocultar `.destacado-top` entero (se perdería el acceso a cotizaciones).
   *Alternativa descartada*: ocultar con CSS/clases en el HTMLBOX (exige volver a editar `TEXTO`).
   "Ventas potenciales" se probó oculto y se volvió atrás a pedido del desarrollador: sin dato
   muestra "Ventas potenciales: —" (decisión 2).

## Risks / Trade-offs

- [El SP se modifica en una base compartida] → Es un `CREATE OR ALTER` con la misma firma, y su
  único consumidor (`JKMT_DONDE_SE_USA`) es este formulario. El script queda en
  `db-scripts/crm_inicio/pendientes/` hasta que el desarrollador lo confirme.
- [Editar el `TEXTO` completo del HTMLBOX puede pisar cambios si se transcribe mal] → Se parte
  del valor actual leído de `form.json` y solo se reemplaza el literal, y después de
  `compilar_y_previsualizar` se compara `form.html`.
- [Orden de despliegue] → Si el JS se publica antes que el SP, se siguen viendo los 4, pero bien
  formateados. Si el SP se publica antes que el JS, aparecerían `null%`/`$null`. Por eso primero
  se aplica el JS y después el SP.

- [Mientras el webservice no responde, se ve "Cotizaciones por cerrar" sin número y los renglones
  vacíos] → Es un parpadeo breve y se acepta. Ocultarlos de entrada exigiría otro cambio en el
  `TEXTO` del HTMLBOX.

## Migration Plan

1. Editar `FORM_SCRIPTS.js`, cambiar el `TEXTO` del HTMLBOX y compilar.
2. Aplicar el script del SP, con confirmación del desarrollador.
3. Rollback: volver a aplicar el SP anterior (su fuente original queda comentada en el script) y
   descomentar las líneas originales de `cargarEstadisticas`.

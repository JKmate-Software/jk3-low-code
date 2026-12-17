## Context

Ver proposal.md (Why). `eventos/100384960-FORM_SCRIPTS.js` declara `verAdj` dos veces:

- Línea 569: `function verAdj(RUTA) { //modal de adjuntos }`, vacía. Nunca se ejecuta.
- Línea 705: `function verAdj(RUTA, RUTA_REAL)`, la vigente (en JS la última declaración pisa a la
  anterior). Traduce rutas viejas `ArchivosAdjuntosSAC` a `files/attachments/sacjkmtweb2`, abre
  `#modAdj` con `.modal(true)`, carga `#imgPrev` si es imagen, arma el `onclick` de `#btnDesc` con
  `window.open(ABMForm.webservice + "/" + RUTA)` y escribe la ruta en `#lblNomArMod`.

Las dos están igual en DESARROLLO y en la base del cliente (`medellin-test`, evento 13457). La
exploración del ticket solo leyó la primera aparición en la base y la tomó por la vigente.

Bootstrap: DESARROLLO (`telemedicina.jakemate.net:7950`) sirve `bootstrap.bundle.js` 4.3.1; el
servidor del cliente sirve 5.3.3. En 5.x, `Modal.jQueryInterface(config)` hace
`getOrCreateInstance` y vuelve sin mostrar si `config` no es un texto.

## Goals / Non-Goals

**Goals:**
- Que `verAdj` abra el modal con las dos versiones de Bootstrap.
- Previsualizar PDF y TXT dentro del modal, y separar "Ver en pestaña nueva" de "Descargar".

**Non-Goals:**
- Reemplazar el modal por una pestaña nueva (era el plan inicial, armado sobre la función vacía).
- Vista previa de documentos de Office (el navegador no los muestra sin un visor externo).
- Revisar el cierre del modal ni otras marcas de Bootstrap 4 del formulario compilado
  (`data-dismiss`): las genera la plataforma al compilar y el modal de "Finalizar" (`#MODFINTRA`), con
  la misma marca, ya se usa en el cliente. Se verifica a mano (tasks, sección 7).

## Decisions

1. **`.modal('show')` en lugar de `.modal(true)`.** Es la forma documentada de la plataforma
   (`skills/api/api-utilidades.md`) y la que ya usa `finPendientes`. Alternativa descartada:
   `bootstrap.Modal.getOrCreateInstance(...).show()`, que solo existe en 5.x y rompería DESARROLLO.
2. **Validar la ruta antes de abrir.** Vacía = `""`, `null`, `undefined` o los textos `"null"`/
   `"undefined"` después de `trim` (el `onclick` concatena el valor). Si `RUTA` está vacía y
   `RUTA_REAL` no, se usa `RUTA_REAL`. Aviso: `BSAlert("El adjunto no tiene un archivo asociado.")`.
   La validación va antes de `RUTA.split`, que con un `undefined` real fallaría.
3. **Comentar la `verAdj` vacía (línea 569)** con fecha y referencia al change, según la convención
   de no borrar código. No cambia el comportamiento.
4. **Edición del `.js` existente** con relectura en frío contra la copia del original: el resto del
   archivo (43 KB) no cambia.
5. **Vista previa en el HTMLBOX existente.** `modificar_control` sobre `CONTROL_FORM_10008235`
   (hoy `<label id="lblNomArMod"></label>` + `<img id="imgPrev"></img>`) para sumar
   `<iframe id="ifrPrev" class="w-100 d-none" style="height:60vh;border:0;"></iframe>` y
   `<p id="lblSinPrev" class="d-none">Este tipo de archivo no tiene vista previa.</p>`, mandando el
   `TEXTO` completo. Ancho con la clase `w-100`, no con estilo en línea; el alto del `<iframe>` sí va
   en línea porque no hay clase de alto equivalente. Alternativa descartada: crear el `<iframe>` con
   jQuery en cada apertura (deja HTML fuera de la estructura del formulario).
6. **`verAdj` decide qué mostrar.** Arma `urlAdjuntoActual = ABMForm.webservice + "/" + RUTA` y el
   nombre, oculta los tres elementos de vista previa (`d-none`, y `src` vacío en `#imgPrev` y
   `#ifrPrev` para que no quede el anterior) y muestra uno según la extensión: imagen → `#imgPrev`;
   `PDF`/`TXT` → `#ifrPrev`; resto → `#lblSinPrev`.
7. **Botones por `onclick` armado en `verAdj`**, como ya hace hoy `btnDesc`: `btnVerPes` llama a
   `abrirAdjuntoPestana()` (`window.open(urlAdjuntoActual, "_blank")`) y `btnDesc` a
   `descargarAdjunto()` (crea un `<a href download>` con jQuery, lo cliquea y lo quita). Las dos
   funciones se declaran en `FORM_SCRIPTS`. Alternativa descartada: `crear_evento_control` CLICK
   para `btnVerPes`, que dejaría a los dos botones del modal con mecanismos distintos.
8. **`btnVerPes`**: BUTTON (tipo 25) creado con `crear_control` dentro de `modAdj` (10038233),
   `RESPONSIVE` `col-md-4` como `btnDesc`, ubicado después de `btnDesc`.
9. **Sin ruta visible y botones arriba** (ajuste tras la prueba del desarrollador con un PDF en el
   cliente: los botones quedaban fuera de la vista y se veía la ruta). Se quita `<label id="lblNomArMod">`
   del HTMLBOX y se comenta la línea de `verAdj` que la llenaba; el visor baja a `60vh`.
10. **Botones debajo de la vista previa** (pedido del desarrollador tras probar en el cliente):
   `CONTROL_FORM_10008235` vuelve a `ORDEN` 1, `btnDesc` 2 y `btnVerPes` 3, con `modificar_control`.
   Se mantiene `60vh`; si con un PDF los botones quedan fuera de la vista, se baja el alto del visor.

## Risks / Trade-offs

- [El modal se abre pero no se cierra con Bootstrap 5 por `data-dismiss`] → Verificación manual en el
  cliente (task 5.1). Si pasa, es un problema de la plataforma al compilar, fuera de este change.
- [La imagen no carga porque `ABMForm.webservice` no sirve `Files/attachments` en el cliente] → Misma
  verificación manual con el trámite 336.
- [El servidor sirve PDF o TXT con `Content-Disposition: attachment`] → El `<iframe>` lo descarga en vez
  de mostrarlo. Se ve en la verificación manual; si pasa, se quitan PDF/TXT de la vista previa y quedan
  con `#lblSinPrev`.
- [Los archivos se sirven desde otro origen que el SAC] → El navegador ignora `download` y "Descargar"
  abre el archivo igual que "Ver en pestaña nueva". Si la verificación manual lo muestra, se quita
  `btnDesc` (decisión del desarrollador) en un ajuste posterior.
- [En DESARROLLO no se reproduce el error (Bootstrap 4)] → Las pruebas en DESARROLLO validan que no se
  rompe nada; la corrección del error solo se confirma en el cliente.

## Migration Plan

Sin BD. Se envía el formulario `100384960` por VCS y se despliega a Campos de Paz como cualquier
formulario. Rollback: volver a la versión anterior del evento.

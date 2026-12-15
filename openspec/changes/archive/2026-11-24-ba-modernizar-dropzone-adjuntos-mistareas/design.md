## Context

Ver `proposal.md` - Why. Puntos técnicos relevantes que no están ahí:

- `JK3-ADA/Plantillas/Portal de Tickets/` está montada en disco con `plantilla.css`/`plantilla.html`/
  `plantilla.js` como archivos **editables directamente** (permisos de escritura normales, a
  diferencia de `form.json`/`form.html` de un Form que son de solo lectura) y sin `AGENTS.md`
  propio — no hay tool MCP específica para Plantillas en el catálogo de `jk3-CREAR`
  (`listar_plantillas_jk3` solo lista plantillas base usables como `codPlantilla` al crear un
  formulario nuevo, no permite listar/editar el contenido de una ya montada). No existe mecanismo
  MCP de "compilar" una Plantilla como sí existe para un Form (`compilar_y_previsualizar`).
- Precedente confirmado de este mismo patrón (componente reutilizable agregado directo a
  `plantilla.js`/`plantilla.css` de "Portal de Tickets", sin tooling MCP): capability
  `portal_de_tickets/componente-loading-reutilizable`.
- En `abm/misTareas`, `#BTN_AGREGAR_AD` y su evento `170421183-17042424-BTN_AGREGAR_AD_CLICK.js`
  son objetos gestionados por el VFS del Form (sí requieren tools MCP: `eliminar_control` +
  `compilar_y_previsualizar`).

## Goals / Non-Goals

**Goals:**
- Una sola clase CSS reutilizable en `plantilla.css` de "Portal de Tickets", sin selectores
  acoplados a `abm/misTareas`.
- Disparo automático de `agregarArchivoDesdeAdjunto` desde `#INPUT_ADJ` (selección manual o
  drag & drop), sin tocar su lógica interna de validación/iteración.
- Panel de adjuntos reactivo al contenido real de la grilla.

**Non-Goals:**
- No se migra ningún otro input file existente del sistema a la clase nueva en este change (queda
  preparada para reutilización futura, según lo pedido — ver `proposal.md` - Fuera de alcance).
- No se agrega validación de tamaño de archivo (MB).
- No se crea ningún mecanismo de "compilación" para Plantillas — se edita `plantilla.css`
  directamente como archivo, igual que el precedente de `componente-loading-reutilizable`.

## Decisions

**1. La clase CSS vive en `plantilla.css` de "Portal de Tickets", editada directo como archivo.**
Es la dirección explícita del desarrollador (reutilización futura en otros formularios de la misma
plantilla) y ya hay precedente confirmado con `componente-loading-reutilizable`. Alternativa
descartada: agregar la clase al CSS propio de `abm/misTareas` — más simple de aplicar ahora, pero
obligaría a duplicar el CSS la próxima vez que otro formulario quiera el mismo dropzone.

**2. Drag & drop se implementa escuchando los eventos nativos del `<input type="file">`
(`change`, y `dragover`/`drop` sobre su contenedor dropzone), no reemplazando el input por un
`<div>` con lógica de drop simulada.** Mantiene `#INPUT_ADJ` como input file real (requisito del
negocio) y reutiliza `agregarArchivoDesdeAdjunto(input)` sin cambios en su firma: en el handler de
`drop` se asignan los archivos soltados a `input.files` (vía `DataTransfer`) antes de invocar la
misma función, en vez de bifurcar la lógica de agregado en dos caminos distintos (selección manual
vs. drop).

**3. Mostrar/ocultar el panel de adjuntos se resuelve consultando el estado de la grilla
(`FuncionesGrillas` / `.data(id).filas`), no con un contador propio separado.** Evita que el
contador y la grilla puedan desincronizarse; se re-evalúa cada vez que se agrega o quita una fila
(mismos puntos donde ya se llama a `agregarArchivoDesdeAdjunto`/al borrar una fila).

**4. El evento `170421183-17042424-BTN_AGREGAR_AD_CLICK.js` de `#BTN_AGREGAR_AD` se elimina junto
con el control, vía `eliminar_control` + `compilar_y_previsualizar` (no manualmente).** Evita dejar
un evento huérfano sin control asociado; verificar tras compilar que no quede referenciado en
`form.json`.

## Risks / Trade-offs

- **[Riesgo] `eliminar_control` sobre `#BTN_AGREGAR_AD` podría no limpiar automáticamente su archivo
  de evento `.js`, dejando código huérfano** → Mitigación: verificar explícitamente en
  `eventos/` tras `compilar_y_previsualizar` y, si queda el archivo, comentarlo con fecha + autor
  en vez de borrarlo directamente (convención del repo), dejando nota de por qué quedó obsoleto.
- **[Riesgo] La clase CSS nueva en `plantilla.css` podría colisionar con un selector ya existente
  si no se la nombra con suficiente especificidad** → Mitigación: usar un nombre de clase
  claramente namespaced (ej. `jkmt-dropzone-file`) y revisar `plantilla.css` antes de agregarla
  para confirmar que no exista ya algo con ese nombre.
- **[Riesgo] No existe `compilar_y_previsualizar` para Plantillas** → Mitigación: validar el
  resultado visual directamente desde el formulario consumidor (`abm/misTareas`) después de
  compilarlo a él, ya que es ahí donde se ve reflejado el CSS de la plantilla que usa.

## Migration Plan

Sin plan de rollback especial: cambios de UI/cliente sin impacto de datos. Si algo sale mal,
revertir los cambios de control/evento del formulario y el agregado de CSS de la plantilla por
separado (no están acoplados entre sí a nivel de despliegue).

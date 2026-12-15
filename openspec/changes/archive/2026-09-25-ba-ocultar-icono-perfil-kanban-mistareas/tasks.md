## 1. Implementación

- [x] 1.1 Editar `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`: en
  `construirTarea` (bloque del avatar de perfil, líneas ~503-507), condicionar el render del `div`
  del avatar a `_usuario.ES_ADMIN === 1 && codDesarrolladorFiltro === undefined` (variable de módulo
  ya declarada en la línea 3, actualizada por `BTN_BUSCAR_FILTROS_CLICK`/`BTN_LIMPIAR_FILTROS_CLICK`/
  `FORM_ONLOAD`), devolviendo un string vacío en el resto de los casos. Verificar releyendo el
  archivo modificado y confirmando que la condición cubre exactamente los tres escenarios del spec
  `misTareas/icono-perfil-condicional-admin`.
- [x] 1.2 Compilar el formulario con la tool MCP `compilar_y_previsualizar` (formulario `abm/misTareas`)
  y esperar `exitoso: true`. Verificar releyendo en frío `form.html`/`form.json` (buscando el ID del
  evento de `FORM_SCRIPTS`, no listando el árbol completo) para confirmar que el JS editado se
  propagó a la vista compilada.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Actualizar `playwright/specs/misTareas.spec.js` (ya existe) agregando casos para: (a)
  usuario no administrador nunca ve el avatar de perfil en ninguna card del kanban; (b) usuario
  administrador que busca con el filtro "Desarrollador" vacío ve el avatar en todas las cards; (c)
  usuario administrador que busca con un desarrollador puntual seleccionado (incluido el propio) no
  ve el avatar en ninguna card. Verificar corriendo la suite y confirmando que los tres casos pasan.

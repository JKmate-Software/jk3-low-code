## 1. Base de datos

- [x] 1.1 Aplicar `db-scripts/listas_precios_articulos/pendientes/alter-lista-precio-ref-part.sql`
      (agrega `LISTAS_PRECIOS_ARTICULOS.COD_LISTA_PRECIO_REF_PART` INTEGER + constraint
      `FK_LISTAS_PRECIOS_ART_REF_PART`), con confirmación explícita del programador y, según
      disponibilidad en la sesión, vía `firebird-desarrollo` o a mano en DESARROLLO. Aplicado
      2026-11-18 vía `firebird-desarrollo` → `db-scripts/listas_precios_articulos/aplicados/20261118-alter-lista-precio-ref-part.sql`.

## 2. Formulario `1111111591-listas_precios_articulos`

- [x] 2.1 Crear el control SELECT AJAX "Lista precio referencia particular" en la pestaña
      "Configuración" (`COD_PROCESO_SIST_CONTROL_PADRE` 7724), con la tool MCP `crear_control`:
      `CAMPO` `COD_LISTA_PRECIO_REF_PART`, `COD_TIPO_CONTROL` 17, `REQUERIDO` 0, `DATASET`
      `SELECT COD_LISTA_PRECIO_ARTICULO, NOMBRE FROM PROC_GET_LISTAS_PRECIOS_ART(NULL)`,
      `CAMPO_CLAVE_DATASET` `COD_LISTA_PRECIO_ARTICULO`, `CAMPO_DESC_DATASET` `NOMBRE`,
      `RESPONSIVE` `col-md-3` (mismo ancho que los demás SELECT de la pestaña). Control creado:
      `COD_PROCESO_SISTEMA_CONTROL` 11258314 (`CONTROL_FORM_11258314`).
- [x] 2.2 Compilar con `compilar_y_previsualizar` y verificar en frío (releer el archivo) que
      `form.json` tiene el control con `CAMPO: "COD_LISTA_PRECIO_REF_PART"` y que `form.html`
      renderiza el `<select>` correspondiente en la pestaña "Configuración". Compilación
      `exitoso: true`; confirmado en `form.json` (línea 201) y `form.html` (línea 130,
      `<select name="COD_LISTA_PRECIO_REF_PART" id="CONTROL_FORM_11258314">`).
- [x] 2.3 Probar en el formulario: crear o editar una lista de precios de artículos, elegir una
      lista de precio de referencia particular, guardar, y confirmar (releyendo el registro) que
      `LISTAS_PRECIOS_ARTICULOS.COD_LISTA_PRECIO_REF_PART` quedó grabado. Probado con Claude in
      Chrome contra `http://telemedicina.jakemate.net:15200/abm/listas_precios_articulos`: en el
      registro "EXCEDENTES" (`COD_LISTA_PRECIO_ARTICULO` 7) se eligió "MAPFRE" como lista de
      referencia particular, se guardó ("Registro modificado correctamente") y se confirmó por
      `firebird-desarrollo` que `COD_LISTA_PRECIO_REF_PART = 6` quedó grabado en esa fila.

## 3. Testing automatizado (Playwright)

- `1111111591-listas_precios_articulos` ya está en `playwright/formularios.json`: el spec genérico
  `playwright/specs/_smoke.spec.js` lo cubre (abre, controles responden) sin necesidad de un spec
  puntual. Se corre con `npm test -- -g "listas_precios_articulos"` (ver
  `docs/testing/playwright-config.md` para el `playwright/local/<Entorno>.json` de cada máquina).

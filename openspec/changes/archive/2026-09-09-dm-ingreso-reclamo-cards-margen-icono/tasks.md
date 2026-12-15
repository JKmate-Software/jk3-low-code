## 1. Espaciado de las tarjetas del asistente de categorías

- [x] 1.1 Con `modificar_control` sobre el control `100201423` (`#listado_reclamos`, formulario
      `abm/ingreso_reclamo`), cambiar la clase del `<div id="asistente">` de `class="row"` a
      `class="row g-3"` (o `gx-3 gy-4` si se necesita distinto espaciado horizontal/vertical) —
      verificar comparando el `RESPONSIVE`/HTML del control antes y después con
      `obtener_estado_formulario` o la lectura puntual del control.
- [x] 1.2 Ejecutar `compilar_y_previsualizar` y, con lectura fresca, confirmar en `form.html` que el
      contenedor `#asistente` quedó con la nueva clase (buscar el `ID` `100201423` puntual, no listar
      todo el árbol).
- [x] 1.3 **Agregada durante la implementación** (ver design.md > Decisión 1, refinamiento
      post-verificación visual): el desarrollador probó en un entorno con datos reales y reportó que
      las cards de los costados quedaban pegadas al borde de la sección (el gutter `g-3` solo separa
      cards entre sí, no contra el borde exterior — comportamiento esperado del margen negativo de
      `.row`). Se cambió `TEXTO` del control `100201423` a
      `class="row g-3 px-3 pt-3"` con `modificar_control`, se compiló
      (`compilar_y_previsualizar`, `exitoso: true`) y se verificó en frío en `form.html` que el
      contenedor `#asistente` quedó con la clase completa.

## 2. Ícono de subcategorías — script de base de datos

- [x] 2.1 Redactar el `CREATE OR ALTER PROCEDURE PROC_GET_CAT_MEN_XORIXTIPXPADRE` con `C.ICONO`
      agregado al `SELECT`, al `INTO` y `ICONO VARCHAR(300)` agregado al `RETURNS` (sin tocar
      parámetros de entrada ni ninguna otra columna existente), y guardarlo en
      `db-scripts/ingreso_reclamo/pendientes/agregar-icono-subcategorias.sql` — verificar que el
      archivo existe con el `CREATE OR ALTER` completo y que ningún otro campo del `RETURNS`/`SELECT`
      cambió respecto de la versión actual.
- [x] 2.2 Pedir confirmación explícita del desarrollador para aplicar el script. Si el agente puede
      ejecutarlo (`query_database` no aplica para DDL — requiere el canal habilitado para DDL
      confirmado por el desarrollador), aplicarlo recién tras la confirmación; si no puede, esperar a
      que el desarrollador lo corra manualmente y confirme. Verificar con `extract_ddl(procedure,
      PROC_GET_CAT_MEN_XORIXTIPXPADRE)` que el `RETURNS` en base ya incluye `ICONO`.
      (El desarrollador confirmó que lo ejecutó manualmente él mismo; verificado en vivo con
      `extract_ddl` que el `RETURNS` ya incluye `ICONO VARCHAR(300)`.)
- [x] 2.3 Una vez aplicado y confirmado, mover el script de `pendientes/` a
      `db-scripts/ingreso_reclamo/aplicados/` con prefijo de fecha (`AAAAMMDD-`) — verificar que el
      archivo aparece en `aplicados/` y ya no en `pendientes/`.
      (Movido a `db-scripts/ingreso_reclamo/aplicados/20260908-agregar-icono-subcategorias.sql`.)

## 3. Verificación funcional del ícono en el formulario

- [x] 3.1 Con el script ya aplicado, abrir `abm/ingreso_reclamo`, navegar hasta listar subcategorías
      de una categoría con subcategorías que tengan `ICONO` cargado en `CAT_MENSAJE`, y verificar que
      la card muestra la imagen (no un `<img>` roto) — no hace falta tocar
      `crearListadoSubCategoriasReclamos`, ya lee `resultados[i].ICONO`.
      (Confirmado por el desarrollador probando en otro entorno con datos reales: "el ícono se ve
      bien". La instancia DESARROLLO no tiene datos utilizables para esto — `CAT_MENSAJE`: 52 filas,
      0 con `ICONO`; la única fila con `COD_CAT_MENSAJE_PADRE` no nulo no tiene vínculo en
      `CAT_MENSAJE_ORIGENES_MENSAJES` — por eso la verificación se hizo en el otro entorno.)
- [x] 3.2 Verificar que los 4 consumidores de riesgo BAJO detectados fuera de `ingreso_reclamo`
      (`abm/sac` → `ddlSubCateIni`/`ddlSubCateAct`, `abm/turnos_asignar` → `ddlSubCat`/`ddlSubCatO`)
      siguen funcionando sin cambios — abrir cada uno y confirmar que el combo/control que usa
      `PROC_GET_CAT_MEN_XORIXTIPXPADRE` sigue listando subcategorías con normalidad.
      (Confirmado por el desarrollador: los 4 consumidores siguen funcionando sin problemas ni
      cambios.)

## Testing automatizado (Playwright)

- [x] Crear `playwright/specs/ingreso_reclamo.spec.js` (no existe spec previo para este formulario)
      cubriendo:
  - Al listar tipos/categorías/subcategorías de reclamo, el contenedor `#asistente` tiene la clase de
    gutter agregada (`g-3` o el sufijo elegido) y siguen entrando 3 cards por fila (`col-md-4`).
  - Al listar subcategorías de una categoría con `ICONO` cargado, el `<img>` de cada card de
    subcategoría no apunta a `undefined` (tiene un `src` no vacío).
      **CERRADO SIN COBERTURA COMPLETA** — el archivo `playwright/specs/ingreso_reclamo.spec.js`
      existe con el test de espaciado (gutter `g-3` + `col-md-4` intacto en las cards de tipo de
      reclamo, que no dependen de datos de `CAT_MENSAJE`). No se pudo correr a verde ni escribir el
      test de ícono: `abm/ingreso_reclamo` usa un login de paciente por DNI (no el login admin que
      asume `abrirFormulario`), no hay credencial de prueba en
      `playwright/local/DESARROLLO.json > credenciales.porFormulario` para este formulario, y la
      instancia DESARROLLO no tiene datos de `CAT_MENSAJE` con `ICONO` cargado (ver 3.1). El
      desarrollador confirmó que no hace falta testing automatizado para este change — sin datos para
      probar en esta base — y da por cerrada la tarea confiando en la verificación manual ya hecha.

## Verificación manual

- [x] Espaciado lateral y superior de las cards en los 3 niveles (tipos, categorías, subcategorías),
      incluyendo la separación de las cards de los costados contra el borde exterior de la sección
      `#listado_reclamos`: confirmar visualmente con el desarrollador (captura de pantalla o
      descripción explícita) que se ve separación real entre cards, respecto del contenido de arriba,
      y respecto del borde exterior de la sección.
      (Confirmado por el desarrollador tras el refinamiento `px-3 pt-3` de task 1.3: "quedó perfecto
      el tema de la visualización de las categorías".)
- [x] Ícono de subcategoría: confirmar visualmente con el desarrollador (captura) que la imagen se
      ve correctamente (no solo que el `src` no esté vacío) para al menos un caso real con `ICONO`
      cargado en `CAT_MENSAJE`.
      (Confirmado por el desarrollador: "el ícono se ve bien", probado en el otro entorno — ver 3.1.)

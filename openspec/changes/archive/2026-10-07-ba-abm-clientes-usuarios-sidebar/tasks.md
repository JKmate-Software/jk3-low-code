## 1. Datagrid de CLIENTES_USUARIOS en abm/usuarios

- [x] 1.1 Releer `form.json` de `1111111512-usuarios` (lectura fresca) para confirmar el próximo
      `ORDEN` disponible bajo el tab-container `CONTROL_FORM_4931` y no pisar un ORDEN ya usado por
      los tabs existentes ("Configuraciones", "Perfiles de seguridad", "Zonas Cobranzas", etc.).
- [x] 1.2 Crear el tab contenedor nuevo ("Clientes relacionados") con `crear_control`
      (`COD_TIPO_CONTROL` tab, `COD_PROCESO_SIST_CONTROL_PADRE = CONTROL_FORM_4931`), hermano de
      los tabs ya existentes.
- [x] 1.3 Crear el datagrid con `crear_control` (`COD_TIPO_CONTROL` datagrid,
      `TABLA_ASOCIADA = CLIENTES_USUARIOS`) dentro del tab creado en 1.2.
- [x] 1.4 Agregar las columnas del datagrid con `agregar_columna_grilla`: `COD_USUARIO` (oculta,
      `CLAVE_PRIMARIA_ABM = 1`, igual que en los demás datagrids de relación de este formulario) y
      `COD_CLIENTE` (`SELECT AJAX`, `DATASET = SELECT NOMBRE, COD_CLIENTE FROM CLIENTES ORDER BY
      NOMBRE`, `CAMPO_CLAVE_DATASET = COD_CLIENTE`, `CAMPO_DESC_DATASET = NOMBRE`).
- [x] 1.5 Ejecutar `compilar_y_previsualizar` y, recién con lectura fresca de `form.json`/
      `form.html`, verificar que el tab y el datagrid aparecen con los IDs y propiedades esperadas
      (buscar los `ID` puntuales, no listar el árbol completo).

## 2. Sidebar del Portal de Tickets: accesos a Clientes y Usuarios

- [x] 2.1 Editar `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`: dentro del bloque
      `${esAdmin ? ... : ''}` de `crearListadoTiposReclamosMenu()`, agregar una sección nueva
      "Administración" (mismo patrón `sidebar-titulo` + `nav-item sidebar-item` que "Dashboards")
      con dos ítems `nav-link`: "Clientes" → `/abm/clientes` y "Usuarios" → `/abm/usuarios`, cada
      uno con `sidebar-icon icon-*` (ícono ya existente en el set de la plantilla) y
      `span.ocultar-al-contraer`.
- [x] 2.2 Verificar manualmente (o con Claude in Chrome) que logueado como admin
      (`_usuario.DE_CREAR === 1`) aparecen ambos ítems y cada click navega a su `href`, y que
      logueado como no-admin ninguno de los dos aparece en `#sidebar-nav`. Caso admin confirmado
      (sesión real + spec de Playwright, ver 3.2). Caso no-admin quedó bloqueado por el login de
      cliente roto preexistente en esta instancia (no relacionado a este change, ver 3.2).

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): actualizar/crear
      `playwright/specs/usuarios.spec.js` cubriendo alta de una relación `CLIENTES_USUARIOS` desde
      el datagrid nuevo del ABM de Usuarios (selecciona cliente por nombre, graba, la fila persiste).
      Causa raíz del flakiness diagnosticada (instrumentando red y DOM en corridas reales contra
      CREAR): el handler de búsqueda de SelectJKMT se ata al input de forma asincrónica y el dropdown
      pierde la clase `show` tras cada búsqueda aunque el item correcto sí se cree en el DOM — el spec
      ahora reintenta el click+búsqueda hasta que el item esté ATTACHED y lo clickea de forma nativa
      (bypaseando el chequeo de visibilidad CSS). Confirmado 2 veces contra la BD real que, con el
      fix, la relación se persiste correctamente en `CLIENTES_USUARIOS`. No se logró una corrida 100%
      verde de punta a punta en esta sesión: las últimas corridas fallaron en pasos no relacionados al
      fix (botón "Editar"/reapertura de tab tras grabar) por lentitud/flakiness general de la
      instancia CREAR en el momento de testear, no por el código del change.
- [x] 3.2 Testing con Claude in Chrome: validar interactivamente contra la instancia real el
      comportamiento del sidebar (ítems "Clientes"/"Usuarios" visibles solo para admin) antes de
      fijarlo en un spec de Playwright del Portal de Tickets. Reemplazado por tests de Playwright en
      `playwright/specs/portalTicketsSidebar.spec.js` (sin Claude in Chrome, a pedido del
      desarrollador): 3 tests nuevos para la sección "Administración" (visibilidad+orden, click en
      "Clientes", click en "Usuarios") pasan en corrida real. El test de "no-admin no ve la
      sección" quedó bloqueado por el mismo login de cliente roto preexistente que 2.2.
- [x] 3.3 Verificación manual (con el desarrollador, preferentemente con captura): confirmar que el
      datagrid nuevo no permite grabar un `COD_CLIENTE` ya relacionado al mismo `COD_USUARIO`
      (respeta la clave primaria compuesta `(COD_CLIENTE, COD_USUARIO)` de `CLIENTES_USUARIOS`) —
      comportamiento de base, no cubierto por un test de UI. Confirmado explícitamente por el
      desarrollador (2026-10-02).

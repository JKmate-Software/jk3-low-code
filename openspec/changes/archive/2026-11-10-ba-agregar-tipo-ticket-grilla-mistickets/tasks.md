## 1. Base de datos — PROC_GET_TICKETS_ADMIN_PORTAL

- [x] 1.1 Redactar el script `ALTER PROCEDURE PROC_GET_TICKETS_ADMIN_PORTAL` con el campo nuevo
      `TIPO_TICKET VARCHAR(50)` en el `RETURNS` y escribirlo en
      `db-scripts/misTicketsInterno/pendientes/alter-proc-get-tickets-admin-portal-tipo-ticket.sql`
      (no ejecutar contra la base — solo redactar el archivo). Verificar completitud leyendo el
      script generado y confirmando que conserva el resto del `RETURNS`/cuerpo sin alterar.
- [x] 1.2 En las 5 ramas `SELECT`/`INTO` del procedure (orden ASC, orden DESC, agenda ASC, agenda
      DESC, orden por fecha de evento), agregar `LEFT JOIN TIPOS_TICKET TT ON TT.COD_TIPO_TICKET =
      R.COD_TIPO_TICKET` y `TT.DESCRIPCION` al `SELECT`/`INTO :TIPO_TICKET` correspondiente.
      Verificar contando las 5 ocurrencias de `TT.DESCRIPCION` en el script final (una por rama).
- [x] 1.3 Pedir confirmación explícita al desarrollador antes de ejecutar el script. Si el agente
      puede ejecutarlo (`query_database` no aplica para DDL — requiere la vía que el desarrollador
      indique), ejecutarlo recién tras la confirmación y mover el archivo a
      `db-scripts/misTicketsInterno/aplicados/AAAAMMDD-alter-proc-get-tickets-admin-portal-tipo-ticket.sql`.
      Si el desarrollador lo corre manualmente, mover el archivo a `aplicados/` solo cuando confirme
      que ya lo aplicó. **(Ejecutado manualmente por el desarrollador; durante la primera corrida se
      encontró que faltaba agregar `TT` a los 3 `PLAN JOIN` explícitos del procedure — se corrigió
      con `TT NATURAL` (TIPOS_TICKET no tiene PK/índice, a diferencia de lo asumido en design.md) y
      el desarrollador confirmó la corrida exitosa del script corregido. Movido a
      `aplicados/20261110-alter-proc-get-tickets-admin-portal-tipo-ticket.sql`.)**
- [x] 1.4 Verificar con `extract_ddl(type: "procedure", name: "PROC_GET_TICKETS_ADMIN_PORTAL")` que
      el `RETURNS` final incluye `TIPO_TICKET VARCHAR(50)` y que las 5 ramas seleccionan
      `TT.DESCRIPCION`, recién después de que el script fue aplicado (paso 1.3). **Verificado.**

## 2. Webservice PROC_GET_TICKETS_ADMIN_PORTAL

- [x] 2.1 Una vez aplicado el cambio de procedure (tarea 1.3/1.4), verificar con
      `consultar_webservice_por_nombre("PROC_GET_TICKETS_ADMIN_PORTAL")` si el dataset de salida ya
      refleja el campo `TIPO_TICKET` nuevo (al ser `SELECT * FROM PROC_GET_TICKETS_ADMIN_PORTAL(...)`,
      debería propagarse solo). Si no aparece, actualizar el webservice con `modificar_webservice`
      para que su metadata de columnas de salida incluya `TIPO_TICKET`. **Verificado: SSQL es
      `SELECT * FROM PROC_GET_TICKETS_ADMIN_PORTAL(...)`, sin metadata estática de columnas de
      salida — se propaga solo, no requiere `modificar_webservice`.**

## 3. Grilla GRID_MISTICKETS — columna "Tipo"

- [x] 3.1 **(Revisado durante implementación — ver design.md "Columna 'Tipo' de la grilla": un
      evento `ONPINTARCELDA` de columna no se dispara en esta grilla, confirmado con el precedente
      ya deshabilitado de la columna 1)**. Editar `eventos/170421179-FORM_SCRIPTS.js`, función
      `armarFilasGrilla()`, la línea que arma `el.TIPO_SISTEMA`, para que agregue una segunda línea
      con `el.TIPO_TICKET` (clase `small text-muted`) cuando venga cargado, sin tocar el resto de la
      función ni el caso de `TIPO_SISTEMA` vacío (sigue usando `CLASE_VACIO`/`TEXTO_VACIO`).
- [x] 3.2 Llamar a `compilar_y_previsualizar` para el formulario `170421179-misTicketsInterno`.
      Esperar `exitoso: true` antes de continuar. (Editar un evento ya existente no regenera
      `form.html` por sí solo — ver `AGENTS.md` del formulario.) **`exitoso: true`.**
- [x] 3.3 Con una lectura fresca de `eventos/170421179-FORM_SCRIPTS.js` (o `form.html` si expone el
      JS compilado), confirmar que el cambio quedó persistido tal como se escribió. **Confirmado.**

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): actualizar o crear
      `playwright/specs/misTicketsInterno.spec.js` con un caso que valide que la columna "Tipo" de
      `GRID_MISTICKETS` muestra dos líneas (Tipo Sistema + Tipo de Ticket) para un ticket con
      `COD_TIPO_TICKET` cargado, y que no muestra una segunda línea vacía para un ticket con el
      campo nulo. **Ampliado a pedido del desarrollador durante la implementación**: agregados 2
      casos más — sin Tipo Sistema pero con Tipo de Ticket (se muestra solo este último, mismo
      formato `small text-muted`) y sin ninguno de los dos (fallback `-`). 4 tests nuevos, todos
      verdes (`npm test -- specs/misTicketsInterno.spec.js -g "columna .Tipo."` → 4 passed).
- [x] 4.2 Verificación manual: pedir al desarrollador que confirme visualmente (captura o
      descripción explícita) que la columna "Tipo" se ve como en el mockup de proposal.md, en al
      menos un ticket real con Tipo de Ticket distinto de "OTRO / SIN DETERMINAR". **Confirmado por
      el desarrollador con captura real** (fila `CRM` / `ERROR`, y también visible el caso sin Tipo
      Sistema agregado durante la implementación).

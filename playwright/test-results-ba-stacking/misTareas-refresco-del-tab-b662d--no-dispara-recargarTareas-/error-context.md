# Instructions

- Following Playwright test failed.
- Explain why, be concise, respect Playwright best practices.
- Provide a snippet of code with the fix, if possible.

# Test info

- Name: misTareas.spec.js >> refresco del tablero al cerrar el detalle, solo si hubo cambios (ba-mistareas-modal-stacking-refresh) >> un guardado de adjunto fallido no cuenta como cambio: cerrar el detalle no dispara recargarTareas()
- Location: specs\misTareas.spec.js:5125:3

# Error details

```
Test timeout of 30000ms exceeded.
```

```
Error: locator.click: Test timeout of 30000ms exceeded.
Call log:
  - waiting for locator('#BUTTON_ENVIAR')
    - locator resolved to <button type="button" id="BUTTON_ENVIAR" class="btn btn-primary btn-block mb-1 text-white">…</button>
  - attempting click action
    2 × waiting for element to be visible, enabled and stable
      - element is visible, enabled and stable
      - scrolling into view if needed
      - done scrolling
      - <td>adjuntos/1793882887778_adjunto-test.png </td> from <div id="modal-adjuntar-archivos-tarea" data-cod_proceso_sistema_control="170772629" class="form-group modal CONTROL_ABM col-md-12" data-nombre_control="MODAL - #modal-adjuntar-archivos-tarea">…</div> subtree intercepts pointer events
    - retrying click action
    - waiting 20ms
    - waiting for element to be visible, enabled and stable
    - element is visible, enabled and stable
    - scrolling into view if needed
    - done scrolling
    - <th rowspan="1" colspan="1" tabindex="0" data-orden="2" class="sorting" data-oculta="0" data-lookup="0" data-campo="RUTA" data-editable="0" data-requerido="0" data-clave_primaria="0" data-clave_primaria_abm="0" data-tipo_control_html="INPUT" data-id="CONTROL_GRID_17042422_2" aria-controls="DataTables_Table_2" data-cod_proceso_sistema_control="17042422" aria-label="RUTA: Activar para ordenar la columna de manera ascendente">RUTA</th> from <div id="modal-adjuntar-archivos-tarea" data-cod_proceso_sistema_control="170772629" class="form-group modal CONTROL_ABM col-md-12" data-nombre_control="MODAL - #modal-adjuntar-archivos-tarea">…</div> subtree intercepts pointer events
  2 × retrying click action
      - waiting 100ms
      - waiting for element to be visible, enabled and stable
      - element is visible, enabled and stable
      - scrolling into view if needed
      - done scrolling
      - <div class="modal-header">…</div> from <div id="modal-adjuntar-archivos-tarea" data-cod_proceso_sistema_control="170772629" class="form-group modal CONTROL_ABM col-md-12" data-nombre_control="MODAL - #modal-adjuntar-archivos-tarea">…</div> subtree intercepts pointer events
  8 × retrying click action
      - waiting 500ms
      - waiting for element to be visible, enabled and stable
      - element is visible, enabled and stable
      - scrolling into view if needed
      - done scrolling
      - <td>adjuntos/1793882887778_adjunto-test.png </td> from <div id="modal-adjuntar-archivos-tarea" data-cod_proceso_sistema_control="170772629" class="form-group modal CONTROL_ABM col-md-12" data-nombre_control="MODAL - #modal-adjuntar-archivos-tarea">…</div> subtree intercepts pointer events
    - retrying click action
      - waiting 500ms
      - waiting for element to be visible, enabled and stable
      - element is visible, enabled and stable
      - scrolling into view if needed
      - done scrolling
      - <th rowspan="1" colspan="1" tabindex="0" data-orden="2" class="sorting" data-oculta="0" data-lookup="0" data-campo="RUTA" data-editable="0" data-requerido="0" data-clave_primaria="0" data-clave_primaria_abm="0" data-tipo_control_html="INPUT" data-id="CONTROL_GRID_17042422_2" aria-controls="DataTables_Table_2" data-cod_proceso_sistema_control="17042422" aria-label="RUTA: Activar para ordenar la columna de manera ascendente">RUTA</th> from <div id="modal-adjuntar-archivos-tarea" data-cod_proceso_sistema_control="170772629" class="form-group modal CONTROL_ABM col-md-12" data-nombre_control="MODAL - #modal-adjuntar-archivos-tarea">…</div> subtree intercepts pointer events
    - retrying click action
      - waiting 500ms
      - waiting for element to be visible, enabled and stable
      - element is visible, enabled and stable
      - scrolling into view if needed
      - done scrolling
      - <div class="modal-header">…</div> from <div id="modal-adjuntar-archivos-tarea" data-cod_proceso_sistema_control="170772629" class="form-group modal CONTROL_ABM col-md-12" data-nombre_control="MODAL - #modal-adjuntar-archivos-tarea">…</div> subtree intercepts pointer events
    - retrying click action
      - waiting 500ms
      - waiting for element to be visible, enabled and stable
      - element is visible, enabled and stable
      - scrolling into view if needed
      - done scrolling
      - <div class="modal-header">…</div> from <div id="modal-adjuntar-archivos-tarea" data-cod_proceso_sistema_control="170772629" class="form-group modal CONTROL_ABM col-md-12" data-nombre_control="MODAL - #modal-adjuntar-archivos-tarea">…</div> subtree intercepts pointer events
  - retrying click action
    - waiting 500ms
    - waiting for element to be visible, enabled and stable
    - element is visible, enabled and stable
    - scrolling into view if needed
    - done scrolling
    - <td>adjuntos/1793882887778_adjunto-test.png </td> from <div id="modal-adjuntar-archivos-tarea" data-cod_proceso_sistema_control="170772629" class="form-group modal CONTROL_ABM col-md-12" data-nombre_control="MODAL - #modal-adjuntar-archivos-tarea">…</div> subtree intercepts pointer events
  - retrying click action
    - waiting 500ms
    - waiting for element to be visible, enabled and stable
    - element is visible, enabled and stable
    - scrolling into view if needed
    - done scrolling
    - <th rowspan="1" colspan="1" tabindex="0" data-orden="2" class="sorting" data-oculta="0" data-lookup="0" data-campo="RUTA" data-editable="0" data-requerido="0" data-clave_primaria="0" data-clave_primaria_abm="0" data-tipo_control_html="INPUT" data-id="CONTROL_GRID_17042422_2" aria-controls="DataTables_Table_2" data-cod_proceso_sistema_control="17042422" aria-label="RUTA: Activar para ordenar la columna de manera ascendente">RUTA</th> from <div id="modal-adjuntar-archivos-tarea" data-cod_proceso_sistema_control="170772629" class="form-group modal CONTROL_ABM col-md-12" data-nombre_control="MODAL - #modal-adjuntar-archivos-tarea">…</div> subtree intercepts pointer events
  - retrying click action
    - waiting 500ms
    - waiting for element to be visible, enabled and stable

```

# Page snapshot

```yaml
- generic [ref=f4e1]:
  - generic [ref=f4e2]:
    - complementary [ref=f4e3]:
      - generic [ref=f4e4]:
        - img "JakeMate" [ref=f4e5]
        - img "JakeMate"
      - list [ref=f4e6]:
        - button "" [ref=f4e7] [cursor=pointer]
        - generic [ref=f4e9]:
          - listitem [ref=f4e10]: Módulos del portal
          - generic [ref=f4e11]:
            - listitem [ref=f4e12]:
              - link " Panel principal" [ref=f4e13] [cursor=pointer]:
                - /url: /abm/dashboardTicketsInterno
                - generic [ref=f4e14]: 
                - generic [ref=f4e15]: Panel principal
              - link " Nuevo ticket" [ref=f4e16] [cursor=pointer]:
                - /url: /abm/emisionreclamo?codCatMensaje=1003
                - generic [ref=f4e17]: 
                - generic [ref=f4e18]: Nuevo ticket
              - link " Mis tickets" [ref=f4e19] [cursor=pointer]:
                - /url: /abm/misTicketsInterno
                - generic [ref=f4e20]: 
                - generic [ref=f4e21]: Mis tickets
              - link " Mi agenda" [ref=f4e22] [cursor=pointer]:
                - /url: /abm/agendaEventoTickets
                - generic [ref=f4e23]: 
                - generic [ref=f4e24]: Mi agenda
              - link " Mis Tareas" [ref=f4e25] [cursor=pointer]:
                - /url: /abm/misTareas
                - generic [ref=f4e26]: 
                - generic [ref=f4e27]: Mis Tareas
              - link " Guias y ayuda" [ref=f4e28] [cursor=pointer]:
                - /url: /abm/helpDesk
                - generic [ref=f4e29]: 
                - generic [ref=f4e30]: Guias y ayuda
              - link " Novedades" [ref=f4e31] [cursor=pointer]:
                - /url: /abm/helpDesk
                - generic [ref=f4e32]: 
                - generic [ref=f4e33]: Novedades
              - link " Factura proveedor" [ref=f4e34] [cursor=pointer]:
                - /url: /abm/facturaproveedor
                - generic [ref=f4e35]: 
                - generic [ref=f4e36]: Factura proveedor
            - listitem [ref=f4e37]: Dashboards
            - listitem [ref=f4e38]:
              - link " Estadisticas de equipo" [ref=f4e39] [cursor=pointer]:
                - /url: /abm/dashboardDesarrollo
                - generic [ref=f4e40]: 
                - generic [ref=f4e41]: Estadisticas de equipo
            - listitem [ref=f4e42]: Administración
            - listitem [ref=f4e43]:
              - link " Clientes" [ref=f4e44] [cursor=pointer]:
                - /url: /abm/clientes
                - generic [ref=f4e45]: 
                - generic [ref=f4e46]: Clientes
              - link " Usuarios" [ref=f4e47] [cursor=pointer]:
                - /url: /abm/usuarios
                - generic [ref=f4e48]: 
                - generic [ref=f4e49]: Usuarios
            - listitem [ref=f4e50]: Informacion
          - listitem [ref=f4e52]:
            - link " Pendientes":
              - /url: /abmInterno
              - generic: 
              - generic: Pendientes
            - link " Historial":
              - /url: /abmInterno
              - generic: 
              - generic: Historial
            - link " Configuracion":
              - /url: /abmInterno
              - generic: 
              - generic: Configuracion
          - listitem [ref=f4e53]
    - generic [ref=f4e54]:
      - navigation [ref=f4e55]:
        - generic [ref=f4e57]:
          - generic [ref=f4e58]:
            - text: 
            - generic [ref=f4e59]: Portal de tickets
          - text: 
          - generic [ref=f4e60]:
            - link "" [ref=f4e61] [cursor=pointer]:
              - /url: /account/logout
            - generic [ref=f4e62]:
              - generic [ref=f4e63] [cursor=pointer]: 
              - generic [ref=f4e64]: BAUTISTAR
      - generic [ref=f4e67]:
        - navigation [ref=f4e68]:
          - link "Inicio" [ref=f4e69] [cursor=pointer]:
            - /url: /abm/dashboardTicketsInterno
          - generic [ref=f4e70]: 
          - generic [ref=f4e71]: Mis Tareas
        - generic [ref=f4e72]:
          - generic [ref=f4e73]: Administrador de tareas
          - text: ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓   
          - button " Filtros" [ref=f4e76] [cursor=pointer]:
            - generic [ref=f4e77]: 
            - text: Filtros
          - button " Archivados" [ref=f4e79] [cursor=pointer]:
            - generic [ref=f4e80]: 
            - text: Archivados
          - button " Refrescar" [ref=f4e82] [cursor=pointer]:
            - generic [ref=f4e83]: 
            - text: Refrescar
          - button " Agregar Tarea" [ref=f4e85] [cursor=pointer]:
            - generic [ref=f4e86]: 
            - text: Agregar Tarea
          - generic [ref=f4e88]:
            - paragraph [ref=f4e89]: Segui el estado de todas tus tareas
            - paragraph
          - text:              
          - generic [ref=f4e93]:
            - generic [ref=f4e95]:
              - generic [ref=f4e96]:
                - generic [ref=f4e97]: POR INICIAR
                - generic [ref=f4e100]:
                  - generic "0" [ref=f4e101]
                  - button "" [ref=f4e102] [cursor=pointer]
              - generic [ref=f4e104]: Sin tareas
            - generic [ref=f4e107]:
              - generic [ref=f4e108]:
                - generic [ref=f4e109]: INICIADOS
                - generic [ref=f4e112]:
                  - generic "1" [ref=f4e113]
                  - button "" [ref=f4e114] [cursor=pointer]
              - generic [ref=f4e118]:
                - generic [ref=f4e119]: "#D-900701"
                - generic "Test PW refresco al cerrar detalle" [ref=f4e122]
                - generic [ref=f4e124]:
                  - generic [ref=f4e125]:
                    - generic [ref=f4e126]: 
                    - text: 0:00 hs
                  - generic [ref=f4e127]:
                    - generic [ref=f4e128]: 
                    - text: 1 est.
                - generic [ref=f4e129]: ALTA
            - generic [ref=f4e132]:
              - generic [ref=f4e133]:
                - generic [ref=f4e134]: REABIERTA
                - generic [ref=f4e137]:
                  - generic "0" [ref=f4e138]
                  - button "" [ref=f4e139] [cursor=pointer]
              - generic [ref=f4e141]: Sin tareas
            - generic [ref=f4e144]:
              - generic [ref=f4e145]:
                - generic [ref=f4e146]:
                  - generic [ref=f4e148]: EN CURSO
                  - button "" [ref=f4e149] [cursor=pointer]
                - generic [ref=f4e151]:
                  - generic "0" [ref=f4e152]
                  - button "" [ref=f4e153] [cursor=pointer]
              - generic [ref=f4e155]: Sin tareas
            - generic [ref=f4e158]:
              - generic [ref=f4e159]:
                - generic [ref=f4e160]: FINALIZA DESARROLLO
                - generic [ref=f4e163]:
                  - generic "0" [ref=f4e164]
                  - button "" [ref=f4e165] [cursor=pointer]
              - generic [ref=f4e167]: Sin tareas
            - generic [ref=f4e170]:
              - generic [ref=f4e171]:
                - generic [ref=f4e172]: FINALIZADA
                - generic [ref=f4e175]:
                  - generic "0" [ref=f4e176]
                  - button "" [ref=f4e177] [cursor=pointer]
              - generic [ref=f4e179]: Sin tareas
          - text: Buscar por nro, asunto, estado... ↓ ↓ ↓ ↓                         ↓ ↓ ↓ ↓    
          - generic [ref=f4e182]:
            - generic [ref=f4e183]:
              - heading [level=4] [ref=f4e184]:
                - strong [ref=f4e185]: "#D-900701"
                - text: · Test PW refresco al cerrar detalle
              - button "×" [ref=f4e186] [cursor=pointer]
            - generic [ref=f4e187]:
              - generic [ref=f4e189]:
                - generic [ref=f4e191]:
                  - generic [ref=f4e192]:
                    - generic [ref=f4e193]: Descripcion
                    - button "" [ref=f4e196] [cursor=pointer]
                  - generic [ref=f4e201]:
                    - paragraph [ref=f4e203]: Fixture de test
                    - generic [ref=f4e206]:
                      - generic [ref=f4e207]: 
                      - generic [ref=f4e208]: Archivos adjuntos (0)
                - generic [ref=f4e210]:
                  - generic [ref=f4e211]: Control de horarios
                  - generic [ref=f4e214]:
                    - generic [ref=f4e216]:
                      - generic [ref=f4e217]: No hay registros de horarios.
                      - generic [ref=f4e219]: No hay mensajes para esta asignación.
                    - generic [ref=f4e221]:
                      - generic [ref=f4e222]: Comentario interno
                      - textbox [ref=f4e223]
                    - button " 1" [ref=f4e225] [cursor=pointer]:
                      - generic [ref=f4e226]: 
                      - generic: "1"
                    - button "" [ref=f4e228] [cursor=pointer]
              - generic [ref=f4e231]:
                - generic [ref=f4e233]:
                  - generic [ref=f4e234]:
                    - generic [ref=f4e235]: Datos de la tarea
                    - generic [ref=f4e238] [cursor=pointer]:
                      - generic [ref=f4e239]: Editar
                      - generic [ref=f4e240]: 
                  - generic [ref=f4e243]:
                    - generic [ref=f4e244]:
                      - generic [ref=f4e245]: Estado
                      - generic [ref=f4e246] [cursor=pointer]: INICIADA
                    - generic [ref=f4e247]:
                      - generic [ref=f4e248]: Prioridad
                      - generic [ref=f4e249] [cursor=pointer]: ALTA
                    - generic [ref=f4e250]:
                      - generic [ref=f4e251]: Desarrollador creador
                      - generic [ref=f4e252]: BAUTISTAR
                    - generic [ref=f4e253]:
                      - generic [ref=f4e254]: Desarrollador modifica
                      - generic [ref=f4e255]: BAUTISTAR
                    - generic [ref=f4e256]:
                      - generic [ref=f4e257]: Desarrollador
                      - generic [ref=f4e258]: BAUTISTAR
                    - generic [ref=f4e259]:
                      - generic [ref=f4e260]: Responsable
                      - generic [ref=f4e261]: BAUTISTAR
                    - generic [ref=f4e262]:
                      - generic [ref=f4e263]: Proceso sistema
                      - generic [ref=f4e264]: "-"
                    - generic [ref=f4e265]:
                      - generic [ref=f4e266]: Tipo
                      - generic [ref=f4e267]: "-"
                    - generic [ref=f4e268]:
                      - generic [ref=f4e269]: Empresa
                      - generic [ref=f4e270]: "-"
                    - generic [ref=f4e271]:
                      - generic [ref=f4e272]: Compromiso
                      - generic [ref=f4e273]: "-"
                    - generic [ref=f4e275]:
                      - generic [ref=f4e276]: Avance declarado
                      - generic [ref=f4e277]: 0%
                    - generic [ref=f4e280]:
                      - generic [ref=f4e281]: Horas sobre estimado
                      - generic [ref=f4e282]:
                        - generic [ref=f4e283]: 0:00 hs /
                        - generic [ref=f4e284]: 1 hs
                - generic [ref=f4e288]:
                  - generic [ref=f4e290]:
                    - generic [ref=f4e291]: 
                    - text: Otras tareas del ticket
                  - generic [ref=f4e292]: No hay otras tareas asociadas al ticket.
                - generic [ref=f4e295]:
                  - generic [ref=f4e296]:
                    - generic [ref=f4e299]:
                      - generic [ref=f4e300]: 
                      - text: Agenda / planificación
                    - generic [ref=f4e301]: No hay agendas registradas.
                  - generic [ref=f4e302]: Agendar
                - generic [ref=f4e308]:
                  - generic [ref=f4e309]: Acciones
                  - generic [ref=f4e312]:
                    - button "Derivar a otro desarrollador" [ref=f4e314] [cursor=pointer]
                    - button "Archivar" [ref=f4e316] [cursor=pointer]
              - text:    
          - generic [ref=f4e318]:
            - generic [ref=f4e319]:
              - heading "Adjuntar archivo" [level=4] [ref=f4e320]
              - button "×" [ref=f4e321] [cursor=pointer]
            - generic [ref=f4e324]:
              - generic [ref=f4e325]: PANEL 1
              - generic [ref=f4e326]:
                - generic [ref=f4e327]:
                  - generic [ref=f4e328]: Agregar adjunto
                  - button "Choose File" [ref=f4e329] [cursor=pointer]
                - button " Agregar" [active] [ref=f4e331] [cursor=pointer]:
                  - generic [ref=f4e332]: 
                  - text: Agregar
                - generic [ref=f4e334]:
                  - generic [ref=f4e335]: PANEL 1
                  - generic [ref=f4e337]:
                    - generic [ref=f4e343]:
                      - grid [ref=f4e346]:
                        - rowgroup [ref=f4e347]:
                          - row [ref=f4e348]:
                            - text: ↓
                            - 'columnheader "NOMBRE: Activar para ordenar la columna de manera ascendente" [ref=f4e349] [cursor=pointer]': NOMBRE ↓
                            - 'columnheader "RUTA: Activar para ordenar la columna de manera ascendente" [ref=f4e350] [cursor=pointer]': RUTA ↓
                            - 'columnheader "ACCION: Activar para ordenar la columna de manera ascendente" [ref=f4e351] [cursor=pointer]': ACCION ↓
                      - grid [ref=f4e353]:
                        - text: ↓ ↓ ↓ ↓
                        - rowgroup [ref=f4e354]:
                          - row [ref=f4e355]:
                            - gridcell " adjunto-test png" [ref=f4e356]:
                              - generic [ref=f4e357]:
                                - generic [ref=f4e358]: 
                                - generic [ref=f4e360]:
                                  - generic [ref=f4e361]: adjunto-test
                                  - generic [ref=f4e362] [cursor=pointer]: png
                            - gridcell "adjuntos/1793882887778_adjunto-test.png" [ref=f4e363]
                            - gridcell [ref=f4e364]:
                              - generic [ref=f4e365]:
                                - button "Ver " [ref=f4e366] [cursor=pointer]:
                                  - generic [ref=f4e367]: Ver
                                  - generic [ref=f4e368]: 
                                - button "Borrar " [ref=f4e369] [cursor=pointer]:
                                  - generic [ref=f4e370]: Borrar
                                  - generic [ref=f4e371]: 
                    - text:  
          - text:  
  - text: 
  - generic:  
  - text:     
```

# Test source

```ts
  5041 | test.describe('refresco del tablero al cerrar el detalle, solo si hubo cambios (ba-mistareas-modal-stacking-refresh)', () => {
  5042 |   test('agregar un adjunto y cerrar el detalle dispara recargarTareas()', async ({ page }) => {
  5043 |     const spies = mockearDetalleParaRefrescoAlCerrar(page);
  5044 |     await abrirMisTareas(page);
  5045 |     await abrirDetalleTareaRefresco(page);
  5046 |     const llamadasAntes = spies.getLlamadasGetAsignacion();
  5047 | 
  5048 |     await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
  5049 |     const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
  5050 |     await expect(modalAdjuntos).toBeVisible();
  5051 |     await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
  5052 |       name: 'adjunto-test.png',
  5053 |       mimeType: 'image/png',
  5054 |       buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
  5055 |     });
  5056 |     await modalAdjuntos.locator('#BTN_AGREGAR_AD').click();
  5057 |     await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBeGreaterThan(0);
  5058 |     await page.locator('#BUTTON_ENVIAR').click();
  5059 |     await expect.poll(() => page.evaluate(() => window.huboCambiosDetalleTarea)).toBe(true);
  5060 |     await modalAdjuntos.locator('.modal-dialog .modal-header .close').click();
  5061 |     await expect(modalAdjuntos).toBeHidden();
  5062 | 
  5063 |     await cerrarModalDetalleTarea(page);
  5064 |     await expect.poll(() => spies.getLlamadasGetAsignacion()).toBeGreaterThan(llamadasAntes);
  5065 |   });
  5066 | 
  5067 |   test('editar la descripción y cerrar el detalle dispara recargarTareas()', async ({ page }) => {
  5068 |     const spies = mockearDetalleParaRefrescoAlCerrar(page);
  5069 |     await abrirMisTareas(page);
  5070 |     await abrirDetalleTareaRefresco(page);
  5071 |     const llamadasAntes = spies.getLlamadasGetAsignacion();
  5072 | 
  5073 |     await page.locator('button[onclick="abrirModalEdicion()"]').click();
  5074 |     await expect(page.locator('#modal-editar-desc')).toBeVisible();
  5075 |     await page.locator('#editar-descripcion').fill('Descripción editada por el test');
  5076 |     await page.locator('#CONTROL_FORM_17042437').click();
  5077 |     await expect.poll(() => page.evaluate(() => window.huboCambiosDetalleTarea)).toBe(true);
  5078 | 
  5079 |     await cerrarModalDetalleTarea(page);
  5080 |     await expect.poll(() => spies.getLlamadasGetAsignacion()).toBeGreaterThan(llamadasAntes);
  5081 |   });
  5082 | 
  5083 |   test('derivar la tarea y cerrar el detalle dispara recargarTareas()', async ({ page }) => {
  5084 |     const spies = mockearDetalleParaRefrescoAlCerrar(page);
  5085 |     await abrirMisTareas(page);
  5086 |     await abrirDetalleTareaRefresco(page);
  5087 |     const llamadasAntes = spies.getLlamadasGetAsignacion();
  5088 | 
  5089 |     await page.locator('#CONTROL_FORM_17042393').click();
  5090 |     const modalDerivar = page.locator('#modal-derivar');
  5091 |     await expect(modalDerivar).toBeVisible();
  5092 | 
  5093 |     const selectDesarrollador = modalDerivar.locator('#selDesDerivar');
  5094 |     await expect.poll(() => selectDesarrollador.locator('option').count()).toBeGreaterThan(1);
  5095 |     const valorDesarrollador = await selectDesarrollador.locator('option').nth(1).getAttribute('value');
  5096 |     await selectDesarrollador.selectOption(valorDesarrollador);
  5097 | 
  5098 |     const selectTipo = modalDerivar.locator('#selTipoDerivar');
  5099 |     await expect.poll(() => selectTipo.locator('option').count()).toBeGreaterThan(1);
  5100 |     const valorTipo = await selectTipo.locator('option').nth(1).getAttribute('value');
  5101 |     await selectTipo.selectOption(valorTipo);
  5102 | 
  5103 |     await page.locator('#txtNotaDerivar').fill('Nota de derivación del test');
  5104 |     await page.locator('#CONTROL_FORM_170422497').click();
  5105 |     await expect(modalDerivar).toBeHidden();
  5106 |     await expect.poll(() => page.evaluate(() => window.huboCambiosDetalleTarea)).toBe(true);
  5107 | 
  5108 |     await cerrarModalDetalleTarea(page);
  5109 |     await expect.poll(() => spies.getLlamadasGetAsignacion()).toBeGreaterThan(llamadasAntes);
  5110 |   });
  5111 | 
  5112 |   test('cerrar el detalle sin ningún cambio no dispara recargarTareas()', async ({ page }) => {
  5113 |     const spies = mockearDetalleParaRefrescoAlCerrar(page);
  5114 |     await abrirMisTareas(page);
  5115 |     await abrirDetalleTareaRefresco(page);
  5116 |     const llamadasAntes = spies.getLlamadasGetAsignacion();
  5117 | 
  5118 |     await cerrarModalDetalleTarea(page);
  5119 |     // No hay ninguna señal de "ya terminó" a esperar (es, precisamente, la ausencia de una llamada)
  5120 |     // -- se da un margen fijo para que una llamada indebida termine de viajar antes de comprobar.
  5121 |     await page.waitForTimeout(1000);
  5122 |     expect(spies.getLlamadasGetAsignacion()).toBe(llamadasAntes);
  5123 |   });
  5124 | 
  5125 |   test('un guardado de adjunto fallido no cuenta como cambio: cerrar el detalle no dispara recargarTareas()', async ({ page }) => {
  5126 |     const spies = mockearDetalleParaRefrescoAlCerrar(page, { setArchivoOk: false });
  5127 |     await abrirMisTareas(page);
  5128 |     await abrirDetalleTareaRefresco(page);
  5129 |     const llamadasAntes = spies.getLlamadasGetAsignacion();
  5130 | 
  5131 |     await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
  5132 |     const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
  5133 |     await expect(modalAdjuntos).toBeVisible();
  5134 |     await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
  5135 |       name: 'adjunto-test.png',
  5136 |       mimeType: 'image/png',
  5137 |       buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
  5138 |     });
  5139 |     await modalAdjuntos.locator('#BTN_AGREGAR_AD').click();
  5140 |     await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBeGreaterThan(0);
> 5141 |     await page.locator('#BUTTON_ENVIAR').click();
       |                                          ^ Error: locator.click: Test timeout of 30000ms exceeded.
  5142 |     await expect(page.getByText('Error simulado de test')).toBeVisible();
  5143 |     await modalAdjuntos.locator('.modal-dialog .modal-header .close').click();
  5144 |     await expect(modalAdjuntos).toBeHidden();
  5145 | 
  5146 |     expect(await page.evaluate(() => window.huboCambiosDetalleTarea)).toBe(false);
  5147 | 
  5148 |     await cerrarModalDetalleTarea(page);
  5149 |     await page.waitForTimeout(1000);
  5150 |     expect(spies.getLlamadasGetAsignacion()).toBe(llamadasAntes);
  5151 |   });
  5152 | 
  5153 |   test('un guardado de descripción fallido no cuenta como cambio: cerrar el detalle no dispara recargarTareas()', async ({ page }) => {
  5154 |     const spies = mockearDetalleParaRefrescoAlCerrar(page, { editarDescOk: false });
  5155 |     await abrirMisTareas(page);
  5156 |     await abrirDetalleTareaRefresco(page);
  5157 |     const llamadasAntes = spies.getLlamadasGetAsignacion();
  5158 | 
  5159 |     await page.locator('button[onclick="abrirModalEdicion()"]').click();
  5160 |     await expect(page.locator('#modal-editar-desc')).toBeVisible();
  5161 |     await page.locator('#editar-descripcion').fill('Descripción editada por el test');
  5162 |     await page.locator('#CONTROL_FORM_17042437').click();
  5163 |     await page.waitForTimeout(500);
  5164 | 
  5165 |     expect(await page.evaluate(() => window.huboCambiosDetalleTarea)).toBe(false);
  5166 | 
  5167 |     await page.locator('#modal-editar-desc .modal-header .close').click();
  5168 |     await cerrarModalDetalleTarea(page);
  5169 |     await page.waitForTimeout(1000);
  5170 |     expect(spies.getLlamadasGetAsignacion()).toBe(llamadasAntes);
  5171 |   });
  5172 | });
  5173 | 
  5174 | // Change: ba-fix-modal-archivados-mistareas (tarea JKmate #6655, specs: misTareas/busqueda-modal-
  5175 | // archivados, misTareas/dimensionamiento-fijo-modales-tareas, misTareas/busqueda-orden-modal-
  5176 | // tareas-columna). Cubre el fix del buscador de #modal-archivados (CONTROL_FORM_170422488, antes
  5177 | // roto por el rebind global de moverBusqueda() -- ver comentario en recargarTareas/
  5178 | // FORM_SCRIPTS.js), el tamaño fijo de ambos modales al buscar/reordenar, y el ocultamiento de la
  5179 | // barra nativa de DataTables en #modal-tareas-columna.
  5180 | 
  5181 | test('escribir en "Buscar" filtra GRID_ARCHIVADOS y vaciarlo restaura todas las filas en el orden vigente', async ({ page }) => {
  5182 |   const esperaInicial = esperaRespuestaGetAsignacionDesarrolladores(page);
  5183 |   await abrirMisTareas(page);
  5184 |   const filasIniciales = await filasWebservice(await esperaInicial);
  5185 |   const archivadasIniciales = filasIniciales.filter((f) => (f.ESTADO_ASIGNACION || '').toUpperCase() === 'ARCHIVADO');
  5186 |   test.skip(archivadasIniciales.length < 1, 'Se necesita al menos 1 tarea ARCHIVADO en la instancia real para este test.');
  5187 | 
  5188 |   await page.locator('#BTN_ARCHIVADOS').click();
  5189 |   await expect(page.locator('#modal-archivados')).toBeVisible();
  5190 | 
  5191 |   const primeraFila = page.locator('#GRID_ARCHIVADOS table tbody tr').first();
  5192 |   const codigoBuscado = (await primeraFila.locator('td:nth-child(2)').innerText()).trim().replace(/^#D-/, '');
  5193 | 
  5194 |   const buscador = page.locator('#CONTROL_FORM_170422488');
  5195 |   await buscador.fill(codigoBuscado);
  5196 | 
  5197 |   await expect.poll(() => codigosEnGridArchivados(page), {
  5198 |     message: 'esperando que el filtro deje solo las filas que matchean',
  5199 |   }).toEqual([codigoBuscado]);
  5200 | 
  5201 |   // DataTables deja una única fila placeholder (.dataTables_empty, "No se encontraron
  5202 |   // resultados") cuando el filtro no matchea nada -- no queda en 0 <tr>. codigosEnGridArchivados
  5203 |   // ya la ignora (su regex #D-(\d+) no matchea el texto del placeholder).
  5204 |   await buscador.fill('xyz-termino-sin-coincidencias-posibles-9999');
  5205 |   await expect.poll(() => codigosEnGridArchivados(page), {
  5206 |     message: 'esperando que un término sin coincidencias deje la grilla sin tareas',
  5207 |   }).toEqual([]);
  5208 | 
  5209 |   await buscador.fill('');
  5210 |   const ordenEsperado = archivadasIniciales.map((f) => String(f.COD_ASIGNACION_JK3));
  5211 |   await expect.poll(() => codigosEnGridArchivados(page), {
  5212 |     message: 'esperando que vaciar el buscador restaure todas las filas',
  5213 |   }).not.toEqual([]);
  5214 |   await verificarPrimeraPaginaEnOrden(page, ordenEsperado);
  5215 | });
  5216 | 
  5217 | // El alto/ancho de ambos modales viene del scroll interno de .dataTables_scrollBody (ver
  5218 | // CSS_AJUSTES_MISTAREAS, form.json control 170772588) -- se mide el bounding box de .modal-dialog
  5219 | // antes/después, no el de la grilla, porque lo que no debe cambiar es el tamaño del modal en sí.
  5220 | test('el tamaño de #modal-archivados no cambia al buscar ni al reordenar', async ({ page }) => {
  5221 |   await abrirMisTareas(page);
  5222 |   await page.locator('#BTN_ARCHIVADOS').click();
  5223 |   await expect(page.locator('#modal-archivados')).toBeVisible();
  5224 | 
  5225 |   const dialogo = page.locator('#modal-archivados .modal-dialog');
  5226 |   const tamanoInicial = await dialogo.boundingBox();
  5227 |   test.skip(!tamanoInicial, 'No se pudo medir #modal-archivados .modal-dialog.');
  5228 | 
  5229 |   await page.locator('#CONTROL_FORM_170422489').selectOption('2'); // "Mas antiguos"
  5230 |   await page.waitForTimeout(300);
  5231 |   const tamanoTrasOrden = await dialogo.boundingBox();
  5232 |   expect(tamanoTrasOrden.height).toBe(tamanoInicial.height);
  5233 |   expect(tamanoTrasOrden.width).toBe(tamanoInicial.width);
  5234 | 
  5235 |   // DataTables deja una fila placeholder (.dataTables_empty) cuando el filtro no matchea nada, no
  5236 |   // queda en 0 <tr> -- se espera esa fila en vez de un count() de 0.
  5237 |   await page.locator('#CONTROL_FORM_170422488').fill('xyz-termino-sin-coincidencias-posibles-9999');
  5238 |   await expect(page.locator('#GRID_ARCHIVADOS .dataTables_empty')).toBeVisible();
  5239 |   const tamanoTrasBuscar = await dialogo.boundingBox();
  5240 |   expect(tamanoTrasBuscar.height).toBe(tamanoInicial.height);
  5241 |   expect(tamanoTrasBuscar.width).toBe(tamanoInicial.width);
```
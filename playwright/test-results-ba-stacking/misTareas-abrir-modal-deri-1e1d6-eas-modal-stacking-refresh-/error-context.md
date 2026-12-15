# Instructions

- Following Playwright test failed.
- Explain why, be concise, respect Playwright best practices.
- Provide a snippet of code with the fix, if possible.

# Test info

- Name: misTareas.spec.js >> abrir #modal-derivar con modal-detalle-tarea activo lo muestra completo y por encima (fix tarea #6594, stacking: ba-mistareas-modal-stacking-refresh)
- Location: specs\misTareas.spec.js:1343:3

# Error details

```
Test timeout of 30000ms exceeded.
```

```
Error: locator.click: Test timeout of 30000ms exceeded.
Call log:
  - waiting for locator('.kanban-card').first()

```

# Page snapshot

```yaml
- generic [active] [ref=f4e1]:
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
          - text: ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓ ↓                      
          - button " Filtros" [ref=f4e76] [cursor=pointer]:
            - generic [ref=f4e77]: 
            - text: Filtros
          - button " Archivados 10" [ref=f4e79] [cursor=pointer]:
            - generic [ref=f4e80]: 
            - text: Archivados
            - generic: "10"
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
                  - generic "3" [ref=f4e113]
                  - button "" [ref=f4e114] [cursor=pointer]
              - generic [ref=f4e116]:
                - generic [ref=f4e118]:
                  - generic [ref=f4e120]:
                    - generic [ref=f4e121]: "#D-6127"
                    - generic [ref=f4e122] [cursor=pointer]: "#T-74822"
                    - generic "no vale FUTURO S.A." [ref=f4e123] [cursor=pointer]
                  - generic "Tarea test" [ref=f4e124]
                  - generic [ref=f4e125]: Desarrollo
                  - generic [ref=f4e128]:
                    - generic [ref=f4e129]:
                      - generic [ref=f4e130]: 
                      - text: 0:58 hs
                    - generic [ref=f4e131]:
                      - generic [ref=f4e132]: 
                      - text: 1 est.
                  - generic [ref=f4e133]:
                    - generic "Compromiso vencido" [ref=f4e135]: 1 ene
                    - generic [ref=f4e137] [cursor=pointer]: CRÍTICA
                - generic [ref=f4e139]:
                  - generic [ref=f4e141]:
                    - generic [ref=f4e142]: "#D-6113"
                    - generic [ref=f4e143] [cursor=pointer]: "#T-74822"
                    - generic "no vale FUTURO S.A." [ref=f4e144] [cursor=pointer]
                  - generic "Test PW color compromiso 0 1790171165600" [ref=f4e145]
                  - generic [ref=f4e146]: Desarrollo
                  - generic [ref=f4e149]:
                    - generic [ref=f4e150]:
                      - generic [ref=f4e151]: 
                      - text: 0 hs
                    - generic [ref=f4e152]:
                      - generic [ref=f4e153]: 
                      - text: 1 est.
                  - generic [ref=f4e154]:
                    - generic "Compromiso vencido" [ref=f4e156]: 23 sept
                    - generic [ref=f4e158] [cursor=pointer]: ALTA
                - generic [ref=f4e160]:
                  - generic [ref=f4e161]: "#D-6231"
                  - generic "Test PW editar minimo 1793732221870" [ref=f4e164]
                  - generic [ref=f4e165]: Desarrollo
                  - generic [ref=f4e168]:
                    - generic [ref=f4e169]:
                      - generic [ref=f4e170]: 
                      - text: 0 hs
                    - generic [ref=f4e171]:
                      - generic [ref=f4e172]: 
                      - text: 1 est.
                  - generic [ref=f4e173]: SIN ASIGNAR
            - generic [ref=f4e176]:
              - generic [ref=f4e177]:
                - generic [ref=f4e178]: REABIERTA
                - generic [ref=f4e181]:
                  - generic "0" [ref=f4e182]
                  - button "" [ref=f4e183] [cursor=pointer]
              - generic [ref=f4e185]: Sin tareas
            - generic [ref=f4e188]:
              - generic [ref=f4e189]:
                - generic [ref=f4e190]:
                  - generic [ref=f4e192]: EN CURSO
                  - button "" [ref=f4e193] [cursor=pointer]
                - generic [ref=f4e195]:
                  - generic "1" [ref=f4e196]
                  - button "" [ref=f4e197] [cursor=pointer]
              - generic [ref=f4e201]:
                - generic [ref=f4e202]: "#D-6230"
                - generic "Test PW minimo 1793732212085" [ref=f4e205]
                - generic [ref=f4e206]: Desarrollo
                - generic [ref=f4e210]:
                  - generic [ref=f4e211]: 
                  - generic [ref=f4e212]: 41:34:38
                - generic [ref=f4e213]: SIN ASIGNAR
            - generic [ref=f4e216]:
              - generic [ref=f4e217]:
                - generic [ref=f4e218]: FINALIZA DESARROLLO
                - generic [ref=f4e221]:
                  - generic "27" [ref=f4e222]
                  - button "" [ref=f4e223] [cursor=pointer]
              - generic [ref=f4e225]:
                - generic [ref=f4e227]:
                  - generic [ref=f4e228]: "#D-6229"
                  - generic "Test PW sin compromiso 1793732027520" [ref=f4e231]
                  - generic [ref=f4e232]: Desarrollo
                  - generic [ref=f4e235]:
                    - generic [ref=f4e236]:
                      - generic [ref=f4e237]: 
                      - text: 0:06 hs
                    - generic [ref=f4e238]:
                      - generic [ref=f4e239]: 
                      - text: 1 est.
                  - generic [ref=f4e240]: MEDIA
                - generic [ref=f4e243]:
                  - generic [ref=f4e244]: "#D-6222"
                  - generic "Test PW editar minimo 1793712960114" [ref=f4e247]
                  - generic [ref=f4e248]: Desarrollo
                  - generic [ref=f4e251]:
                    - generic [ref=f4e252]:
                      - generic [ref=f4e253]: 
                      - text: 0:00 hs
                    - generic [ref=f4e254]:
                      - generic [ref=f4e255]: 
                      - text: 1 est.
                  - generic [ref=f4e256]: SIN ASIGNAR
                - generic [ref=f4e259]:
                  - generic [ref=f4e260]: "#D-6226"
                  - generic "Test PW multilinea 1793713574803" [ref=f4e263]
                  - generic [ref=f4e264]: Desarrollo
                  - generic [ref=f4e267]:
                    - generic [ref=f4e268]:
                      - generic [ref=f4e269]: 
                      - text: 0:07 hs
                    - generic [ref=f4e270]:
                      - generic [ref=f4e271]: 
                      - text: 1 est.
                  - generic [ref=f4e272]: MEDIA
                - generic [ref=f4e275]:
                  - generic [ref=f4e276]: "#D-6169"
                  - generic "Ocultar por defecto el popover de filtros en ABM Mis Tareas (flash al cargar)" [ref=f4e279]
                  - generic [ref=f4e280]: DEFECTO
                  - generic [ref=f4e283]:
                    - generic [ref=f4e284]:
                      - generic [ref=f4e285]: 
                      - text: 0:01 hs
                    - generic [ref=f4e286]:
                      - generic [ref=f4e287]: 
                      - text: 1 est.
                  - generic [ref=f4e288]: BAJA
                - generic [ref=f4e291]:
                  - generic [ref=f4e292]: "#D-6217"
                  - generic "Test PW sin compromiso 1793712602218" [ref=f4e295]
                  - generic [ref=f4e296]: Desarrollo
                  - generic [ref=f4e299]:
                    - generic [ref=f4e300]:
                      - generic [ref=f4e301]: 
                      - text: 0:00 hs
                    - generic [ref=f4e302]:
                      - generic [ref=f4e303]: 
                      - text: 1 est.
                  - generic [ref=f4e304]: MEDIA
                - generic [ref=f4e307]:
                  - generic [ref=f4e308]: "#D-6218"
                  - generic "Test PW minimo 1793712736863" [ref=f4e311]
                  - generic [ref=f4e312]: Desarrollo
                  - generic [ref=f4e315]:
                    - generic [ref=f4e316]:
                      - generic [ref=f4e317]: 
                      - text: 0:00 hs
                    - generic [ref=f4e318]:
                      - generic [ref=f4e319]: 
                      - text: 0 est.
                  - generic [ref=f4e320]: SIN ASIGNAR
                - generic [ref=f4e323]:
                  - generic [ref=f4e324]: "#D-6219"
                  - generic "Test PW editar minimo 1793712748001" [ref=f4e327]
                  - generic [ref=f4e328]: Desarrollo
                  - generic [ref=f4e331]:
                    - generic [ref=f4e332]:
                      - generic [ref=f4e333]: 
                      - text: 0:00 hs
                    - generic [ref=f4e334]:
                      - generic [ref=f4e335]: 
                      - text: 1 est.
                  - generic [ref=f4e336]: SIN ASIGNAR
                - generic [ref=f4e339]:
                  - generic [ref=f4e340]: "#D-6220"
                  - generic "Test PW sin compromiso 1793712810562" [ref=f4e343]
                  - generic [ref=f4e344]: Desarrollo
                  - generic [ref=f4e347]:
                    - generic [ref=f4e348]:
                      - generic [ref=f4e349]: 
                      - text: 0:05 hs
                    - generic [ref=f4e350]:
                      - generic [ref=f4e351]: 
                      - text: 1 est.
                  - generic [ref=f4e352]: MEDIA
                - generic [ref=f4e355]:
                  - generic [ref=f4e357]:
                    - generic [ref=f4e358]: "#D-6227"
                    - generic [ref=f4e359] [cursor=pointer]: "#T-74829"
                    - generic "no vale FUTURO S.A." [ref=f4e360] [cursor=pointer]
                  - generic "Test PW salto de linea comentario 1793713586840" [ref=f4e361]
                  - generic [ref=f4e362]: Desarrollo
                  - generic [ref=f4e365]:
                    - generic [ref=f4e366]:
                      - generic [ref=f4e367]: 
                      - text: 0:00 hs
                    - generic [ref=f4e368]:
                      - generic [ref=f4e369]: 
                      - text: 1 est.
                  - generic [ref=f4e370]: MEDIA
                - generic [ref=f4e373]:
                  - generic [ref=f4e374]: "#D-6228"
                  - generic "Test PW salto de linea comentario 1793729749293" [ref=f4e377]
                  - generic [ref=f4e378]: Desarrollo
                  - generic [ref=f4e381]:
                    - generic [ref=f4e382]:
                      - generic [ref=f4e383]: 
                      - text: 0:00 hs
                    - generic [ref=f4e384]:
                      - generic [ref=f4e385]: 
                      - text: 1 est.
                  - generic [ref=f4e386]: MEDIA
                - generic [ref=f4e389]:
                  - generic [ref=f4e390]: "#D-6205"
                  - generic "Test PW sin compromiso 1792507835419" [ref=f4e393]
                  - generic [ref=f4e394]: Desarrollo
                  - generic [ref=f4e397]:
                    - generic [ref=f4e398]:
                      - generic [ref=f4e399]: 
                      - text: 213:23 hs
                    - generic [ref=f4e400]:
                      - generic [ref=f4e401]: 
                      - text: 1 est.
                  - generic [ref=f4e402]: MEDIA
                - generic [ref=f4e405]:
                  - generic [ref=f4e406]: "#D-6199"
                  - generic "Test PW sin compromiso 1791904722276" [ref=f4e409]
                  - generic [ref=f4e410]: Desarrollo
                  - generic [ref=f4e413]:
                    - generic [ref=f4e414]:
                      - generic [ref=f4e415]: 
                      - text: 1:36 hs
                    - generic [ref=f4e416]:
                      - generic [ref=f4e417]: 
                      - text: 1 est.
                  - generic [ref=f4e418]: MEDIA
                - generic [ref=f4e421]:
                  - generic [ref=f4e422]: "#D-6115"
                  - generic "Test PW color compromiso -1 1790171169401" [ref=f4e425]
                  - generic [ref=f4e426]: Desarrollo
                  - generic [ref=f4e429]:
                    - generic [ref=f4e430]:
                      - generic [ref=f4e431]: 
                      - text: 0:09 hs
                    - generic [ref=f4e432]:
                      - generic [ref=f4e433]: 
                      - text: 1 est.
                  - generic [ref=f4e434]: MEDIA
                - generic [ref=f4e437]:
                  - generic [ref=f4e438]: "#D-6210"
                  - generic "asd" [ref=f4e441]
                  - generic [ref=f4e442]: Desarrollo
                  - generic [ref=f4e445]:
                    - generic [ref=f4e446]:
                      - generic [ref=f4e447]: 
                      - text: 0:00 hs
                    - generic [ref=f4e448]:
                      - generic [ref=f4e449]: 
                      - text: 0 est.
                  - generic [ref=f4e450]: SIN ASIGNAR
                - generic [ref=f4e453]:
                  - generic [ref=f4e455]:
                    - generic [ref=f4e456]: "#D-6221"
                    - generic [ref=f4e457] [cursor=pointer]: "#T-74822"
                    - generic "no vale FUTURO S.A." [ref=f4e458] [cursor=pointer]
                  - generic "Test PW minimo 1793712949209" [ref=f4e459]
                  - generic [ref=f4e460]: Desarrollo
                  - generic [ref=f4e463]:
                    - generic [ref=f4e464]:
                      - generic [ref=f4e465]: 
                      - text: 5:06 hs
                    - generic [ref=f4e466]:
                      - generic [ref=f4e467]: 
                      - text: 0 est.
                  - generic [ref=f4e468]: SIN ASIGNAR
                - generic [ref=f4e471]:
                  - generic [ref=f4e472]: "#D-6212"
                  - generic "Test PW editar minimo 1793281483347" [ref=f4e475]
                  - generic [ref=f4e476]: Desarrollo
                  - generic [ref=f4e479]:
                    - generic [ref=f4e480]:
                      - generic [ref=f4e481]: 
                      - text: 0:00 hs
                    - generic [ref=f4e482]:
                      - generic [ref=f4e483]: 
                      - text: 0 est.
                  - generic [ref=f4e484]: SIN ASIGNAR
                - generic [ref=f4e487]:
                  - generic [ref=f4e488]: "#D-6214"
                  - generic "Test PW editar minimo 1793281607801" [ref=f4e491]
                  - generic [ref=f4e492]: Desarrollo
                  - generic [ref=f4e495]:
                    - generic [ref=f4e496]:
                      - generic [ref=f4e497]: 
                      - text: 0:01 hs
                    - generic [ref=f4e498]:
                      - generic [ref=f4e499]: 
                      - text: 1 est.
                  - generic [ref=f4e500]: SIN ASIGNAR
                - generic [ref=f4e503]:
                  - generic [ref=f4e505]:
                    - generic [ref=f4e506]: "#D-6215"
                    - generic [ref=f4e507] [cursor=pointer]: "#T-74818"
                    - generic "JARDINES DE PAZ S.A." [ref=f4e508] [cursor=pointer]
                  - 'generic "[Ticket: 74818] Activos Fijos" [ref=f4e509]'
                  - generic [ref=f4e510]: DEFECTO
                  - generic [ref=f4e513]:
                    - generic [ref=f4e514]:
                      - generic [ref=f4e515]: 
                      - text: 0:00 hs
                    - generic [ref=f4e516]:
                      - generic [ref=f4e517]: 
                      - text: 0 est.
                  - generic [ref=f4e518]: SIN ASIGNAR
                - generic [ref=f4e521]:
                  - generic [ref=f4e522]: "#D-6216"
                  - generic "Test PW multilinea 1793373303795" [ref=f4e525]
                  - generic [ref=f4e526]: Desarrollo
                  - generic [ref=f4e529]:
                    - generic [ref=f4e530]:
                      - generic [ref=f4e531]: 
                      - text: 0:00 hs
                    - generic [ref=f4e532]:
                      - generic [ref=f4e533]: 
                      - text: 1 est.
                  - generic [ref=f4e534]: MEDIA
                - generic [ref=f4e537]:
                  - generic [ref=f4e538]: "#D-6116"
                  - generic "Test PW color compromiso 7 1790171170605" [ref=f4e541]
                  - generic [ref=f4e542]: Desarrollo
                  - generic [ref=f4e545]:
                    - generic [ref=f4e546]:
                      - generic [ref=f4e547]: 
                      - text: 0:00 hs
                    - generic [ref=f4e548]:
                      - generic [ref=f4e549]: 
                      - text: 1 est.
                  - generic [ref=f4e550]: URGENTE
            - generic [ref=f4e554]:
              - generic [ref=f4e555]:
                - generic [ref=f4e556]: FINALIZADA
                - generic [ref=f4e559]:
                  - generic "94" [ref=f4e560]
                  - button "" [ref=f4e561] [cursor=pointer]
              - generic [ref=f4e563]:
                - generic [ref=f4e565]:
                  - generic [ref=f4e566]: "#D-6203"
                  - generic "Test PW sin compromiso 1792163233750" [ref=f4e569]
                  - generic [ref=f4e570]: Desarrollo
                  - generic [ref=f4e573]:
                    - generic [ref=f4e574]:
                      - generic [ref=f4e575]: 
                      - text: 95:32 hs
                    - generic [ref=f4e576]:
                      - generic [ref=f4e577]: 
                      - text: 1 est.
                  - generic [ref=f4e578]: MEDIA
                - generic [ref=f4e581]:
                  - generic [ref=f4e582]: "#D-6173"
                  - generic "Test PW sin compromiso 1790348127367" [ref=f4e585]
                  - generic [ref=f4e586]: Desarrollo
                  - generic [ref=f4e589]:
                    - generic [ref=f4e590]:
                      - generic [ref=f4e591]: 
                      - text: 0:00 hs
                    - generic [ref=f4e592]:
                      - generic [ref=f4e593]: 
                      - text: 1 est.
                  - generic [ref=f4e594]: MEDIA
                - generic [ref=f4e597]:
                  - generic [ref=f4e598]: "#D-6172"
                  - generic "Test PW sin compromiso 1790347241598" [ref=f4e601]
                  - generic [ref=f4e602]: Desarrollo
                  - generic [ref=f4e605]:
                    - generic [ref=f4e606]:
                      - generic [ref=f4e607]: 
                      - text: 0:01 hs
                    - generic [ref=f4e608]:
                      - generic [ref=f4e609]: 
                      - text: 1 est.
                  - generic [ref=f4e610]: MEDIA
                - generic [ref=f4e613]:
                  - generic [ref=f4e614]: "#D-6144"
                  - generic "Test PW sin compromiso 1790258092919" [ref=f4e617]
                  - generic [ref=f4e618]: Desarrollo
                  - generic [ref=f4e621]:
                    - generic [ref=f4e622]:
                      - generic [ref=f4e623]: 
                      - text: 0:04 hs
                    - generic [ref=f4e624]:
                      - generic [ref=f4e625]: 
                      - text: 1 est.
                  - generic [ref=f4e626]: MEDIA
                - generic [ref=f4e629]:
                  - generic [ref=f4e630]: "#D-6128"
                  - generic "Test PW editar fecha compromiso 1790173853018" [ref=f4e633]
                  - generic [ref=f4e634]: Desarrollo
                  - generic [ref=f4e637]:
                    - generic [ref=f4e638]:
                      - generic [ref=f4e639]: 
                      - text: 0:00 hs
                    - generic [ref=f4e640]:
                      - generic [ref=f4e641]: 
                      - text: 1 est.
                  - generic [ref=f4e642]: MEDIA
                - generic [ref=f4e645]:
                  - generic [ref=f4e646]: "#D-6126"
                  - generic "Test PW color compromiso 7 1790173331798" [ref=f4e649]
                  - generic [ref=f4e650]: Desarrollo
                  - generic [ref=f4e653]:
                    - generic [ref=f4e654]:
                      - generic [ref=f4e655]: 
                      - text: 0:00 hs
                    - generic [ref=f4e656]:
                      - generic [ref=f4e657]: 
                      - text: 1 est.
                  - generic [ref=f4e658]: MEDIA
                - generic [ref=f4e661]:
                  - generic [ref=f4e662]: "#D-6135"
                  - generic "Test PW sin compromiso 1790253578896" [ref=f4e665]
                  - generic [ref=f4e666]: Desarrollo
                  - generic [ref=f4e669]:
                    - generic [ref=f4e670]:
                      - generic [ref=f4e671]: 
                      - text: 0:00 hs
                    - generic [ref=f4e672]:
                      - generic [ref=f4e673]: 
                      - text: 1 est.
                  - generic [ref=f4e674]: MEDIA
                - generic [ref=f4e677]:
                  - generic [ref=f4e678]: "#D-6134"
                  - generic "Test PW fecha compromiso 1790253565541" [ref=f4e681]
                  - generic [ref=f4e682]: Desarrollo
                  - generic [ref=f4e685]:
                    - generic [ref=f4e686]:
                      - generic [ref=f4e687]: 
                      - text: 0:00 hs
                    - generic [ref=f4e688]:
                      - generic [ref=f4e689]: 
                      - text: 1 est.
                  - generic [ref=f4e690]: MEDIA
                - generic [ref=f4e693]:
                  - generic [ref=f4e694]: "#D-6136"
                  - generic "Test PW color compromiso 0 1790253643514" [ref=f4e697]
                  - generic [ref=f4e698]: Desarrollo
                  - generic [ref=f4e701]:
                    - generic [ref=f4e702]:
                      - generic [ref=f4e703]: 
                      - text: 0:02 hs
                    - generic [ref=f4e704]:
                      - generic [ref=f4e705]: 
                      - text: 1 est.
                  - generic [ref=f4e706]: MEDIA
                - generic [ref=f4e709]:
                  - generic [ref=f4e710]: "#D-6137"
                  - generic "Test PW color compromiso 1 1790253644722" [ref=f4e713]
                  - generic [ref=f4e714]: Desarrollo
                  - generic [ref=f4e717]:
                    - generic [ref=f4e718]:
                      - generic [ref=f4e719]: 
                      - text: 0:13 hs
                    - generic [ref=f4e720]:
                      - generic [ref=f4e721]: 
                      - text: 1 est.
                  - generic [ref=f4e722]: MEDIA
                - generic [ref=f4e725]:
                  - generic [ref=f4e726]: "#D-6140"
                  - generic "Test PW editar fecha compromiso 1790253658844" [ref=f4e729]
                  - generic [ref=f4e730]: Desarrollo
                  - generic [ref=f4e733]:
                    - generic [ref=f4e734]:
                      - generic [ref=f4e735]: 
                      - text: 0:00 hs
                    - generic [ref=f4e736]:
                      - generic [ref=f4e737]: 
                      - text: 1 est.
                  - generic [ref=f4e738]: MEDIA
                - generic [ref=f4e741]:
                  - generic [ref=f4e742]: "#D-6138"
                  - generic "Test PW color compromiso -1 1790253645722" [ref=f4e745]
                  - generic [ref=f4e746]: Desarrollo
                  - generic [ref=f4e749]:
                    - generic [ref=f4e750]:
                      - generic [ref=f4e751]: 
                      - text: 0:08 hs
                    - generic [ref=f4e752]:
                      - generic [ref=f4e753]: 
                      - text: 1 est.
                  - generic [ref=f4e754]: MEDIA
                - generic [ref=f4e757]:
                  - generic [ref=f4e758]: "#D-6141"
                  - generic "Test PW orden kanban 1790253727758" [ref=f4e761]
                  - generic [ref=f4e762]: Desarrollo
                  - generic [ref=f4e765]:
                    - generic [ref=f4e766]:
                      - generic [ref=f4e767]: 
                      - text: 1:56 hs
                    - generic [ref=f4e768]:
                      - generic [ref=f4e769]: 
                      - text: 1 est.
                  - generic [ref=f4e770]: MEDIA
                - generic [ref=f4e773]:
                  - generic [ref=f4e775]:
                    - generic [ref=f4e776]: "#D-6148"
                    - generic [ref=f4e777] [cursor=pointer]: "#T-74590"
                  - generic "Test 123" [ref=f4e778]
                  - generic [ref=f4e779]: Desarrollo
                  - generic [ref=f4e782]:
                    - generic [ref=f4e783]:
                      - generic [ref=f4e784]: 
                      - text: 0:02 hs
                    - generic [ref=f4e785]:
                      - generic [ref=f4e786]: 
                      - text: 1 est.
                  - generic [ref=f4e787]: MEDIA
                - generic [ref=f4e790]:
                  - generic [ref=f4e791]: "#D-6167"
                  - generic "Test PW sin compromiso 1790342298329" [ref=f4e794]
                  - generic [ref=f4e795]: Desarrollo
                  - generic [ref=f4e798]:
                    - generic [ref=f4e799]:
                      - generic [ref=f4e800]: 
                      - text: 0:14 hs
                    - generic [ref=f4e801]:
                      - generic [ref=f4e802]: 
                      - text: 1 est.
                  - generic [ref=f4e803]: MEDIA
                - generic [ref=f4e806]:
                  - generic [ref=f4e808]:
                    - generic [ref=f4e809]: "#D-6171"
                    - generic [ref=f4e810] [cursor=pointer]: "#T-74818"
                  - 'generic "Card de misTareas: reemplazar #D-ID por" [ref=f4e811]': "Card de misTareas: reemplazar #D-ID por \"Descanso\" en tareas de descanso"
                  - generic [ref=f4e812]: UX/UI
                  - generic [ref=f4e815]:
                    - generic [ref=f4e816]:
                      - generic [ref=f4e817]: 
                      - text: 0:00 hs
                    - generic [ref=f4e818]:
                      - generic [ref=f4e819]: 
                      - text: 1 est.
                  - generic [ref=f4e820]: SIN ASIGNAR
                - generic [ref=f4e823]:
                  - generic [ref=f4e824]: "#D-6190"
                  - generic "Test PW sin compromiso 1791210350520" [ref=f4e827]
                  - generic [ref=f4e828]: Desarrollo
                  - generic [ref=f4e831]:
                    - generic [ref=f4e832]:
                      - generic [ref=f4e833]: 
                      - text: 0:06 hs
                    - generic [ref=f4e834]:
                      - generic [ref=f4e835]: 
                      - text: 1 est.
                  - generic [ref=f4e836]: MEDIA
                - generic [ref=f4e839]:
                  - generic [ref=f4e841]:
                    - generic [ref=f4e842]: "#D-6175"
                    - generic [ref=f4e843] [cursor=pointer]: "#T-74818"
                  - 'generic "misTareas: sincronizar estado visual de badges Mis tareas/Todo el equipo con el filtro activo" [ref=f4e844]'
                  - generic [ref=f4e845]: Desarrollo
                  - generic [ref=f4e848]:
                    - generic [ref=f4e849]:
                      - generic [ref=f4e850]: 
                      - text: 0:00 hs
                    - generic [ref=f4e851]:
                      - generic [ref=f4e852]: 
                      - text: 0 est.
                  - generic [ref=f4e853]: BAJA
                - generic [ref=f4e856]:
                  - generic [ref=f4e857]: "#D-6179"
                  - generic "Panel de filtros flotante en misTicketsInterno (formato misTareas, anclado a la derecha)" [ref=f4e860]
                  - generic [ref=f4e861]: UX/UI
                  - generic [ref=f4e864]:
                    - generic [ref=f4e865]:
                      - generic [ref=f4e866]: 
                      - text: 0:00 hs
                    - generic [ref=f4e867]:
                      - generic [ref=f4e868]: 
                      - text: 1 est.
                  - generic [ref=f4e869]: BAJA
                - generic [ref=f4e872]:
                  - generic [ref=f4e873]: "#D-6192"
                  - generic "Test PW sin compromiso 1791294258727" [ref=f4e876]
                  - generic [ref=f4e877]: Desarrollo
                  - generic [ref=f4e880]:
                    - generic [ref=f4e881]:
                      - generic [ref=f4e882]: 
                      - text: 22:49 hs
                    - generic [ref=f4e883]:
                      - generic [ref=f4e884]: 
                      - text: 1 est.
                  - generic [ref=f4e885]: MEDIA
          - text:           Buscar por nro, asunto, estado... ↓ ↓ ↓ ↓                           ↓ ↓ ↓ ↓      
  - text: 
  - generic:  
  - text:     
```

# Test source

```ts
  1219 |   // prueba" (COD_DESARROLLADOR_VALIDO), no del admin logueado, así que el archivado se rechaza
  1220 |   // silenciosamente. Arreglarlo bien requiere también cambiar cómo ubicarTarjetaPorNombreComoAdmin
  1221 |   // localiza la tarjeta (hoy filtra por ese desarrollador puntual) -- pendiente como seguimiento
  1222 |   // aparte, fuera del alcance de este change.
  1223 | });
  1224 | 
  1225 | test('editar tarea existente con fecha de compromiso cargada: el input se precarga con el valor persistido', async ({ page }) => {
  1226 |   await abrirMisTareasComoAdmin(page);
  1227 |   await page.locator('#BTN_FILTROS').click();
  1228 |   await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  1229 |   // La tarea 5869 pertenece al desarrollador 170421, no al admin logueado - el filtro por
  1230 |   // "N° de tarea" por sí solo no alcanza porque el filtro de Desarrollador (precargado con el
  1231 |   // usuario admin) sigue aplicando junto con el código; hay que cambiar también el desarrollador.
  1232 |   await page.evaluate((cod) => {
  1233 |     JKSelectInstances['CONTROL_FORM_17042370'].selectItem(cod, 'Desarrollador de prueba');
  1234 |   }, Number(COD_DESARROLLADOR_VALIDO));
  1235 |   await page.locator('#INPUT_COD_TAREA_FILTRO').fill('5869');
  1236 |   await page.locator('#BTN_BUSCAR_FILTROS').click();
  1237 | 
  1238 |   // comentado 2026-09-25 IA (tarea JKmate #6163) - data-id es la clave compuesta
  1239 |   // "5869::<desarrollador>", no "5869" a secas (misTareas/tarjetas-descanso-compartido).
  1240 |   // const card = page.locator('.kanban-card[data-id="5869"]');
  1241 |   const card = page.locator('.kanban-card[data-id^="5869::"]');
  1242 |   await expect(card).toBeVisible();
  1243 |   await card.click();
  1244 |   await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  1245 | 
  1246 |   await page.locator('#btn-editar-informacion').click();
  1247 |   await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  1248 |   await expect(page.locator('#fechaCompromisoAEA')).toHaveValue('2026-09-16');
  1249 | });
  1250 | 
  1251 | // Change: ba-fix-zindex-modal-agregar-tarea (tarea JKmate #6587) y ba-fix-zindex-modales-detalle-
  1252 | // tarea (tarea JKmate #6594). Mecanismo ORIGINAL (reemplazado por ba-mistareas-modal-stacking-
  1253 | // refresh, ver design.md de ese change): #modal-agregar-tarea y el resto de los sub-modales que se
  1254 | // abren desde #modal-detalle-tarea (#modal-adjuntar-archivos-tarea, #modal-editar-desc,
  1255 | // #modal-derivar, #modal-agenda-tarea) quedaban tapados por no tener z-index propio -- se fijaron
  1256 | // todos en 1075 !important (CSS_AJUSTES_MISTAREAS, control 170772588), salvo #modal-elim-adjunto
  1257 | // (coexiste con #modal-todos-adjuntos-carousel-tarea, va en 1085, sin cambios en este change).
  1258 | //
  1259 | // ba-mistareas-modal-stacking-refresh eliminó esos z-index custom (incluido el de
  1260 | // #modal-detalle-tarea, 1065, y el de modal-tareas-columna, 1055): el stacking ahora surge del
  1261 | // orden real de inserción en el DOM, reubicando cada modal justo después de su "padre" visual con
  1262 | // `insertAfter` en su propio punto de apertura (ver FORM_SCRIPTS.js/FORM_ONLOAD.js). Los tests de
  1263 | // abajo ya no comparan z-index explícitos -- verifican el orden real en el DOM
  1264 | // (compareDocumentPosition) y que el click en el sub-modal no falle por estar obscurecido, que es
  1265 | // la propiedad de fondo que importa (y la que Playwright exige para poder clickear un elemento).
  1266 | 
  1267 | function compareDocumentPositionEsPosterior(selectorPosterior, selectorAnterior) {
  1268 |   return (sPost, sAnt) => {
  1269 |     const post = document.querySelector(sPost);
  1270 |     const ant = document.querySelector(sAnt);
  1271 |     // Node.DOCUMENT_POSITION_FOLLOWING (4): sPost aparece después de sAnt en el DOM.
  1272 |     return !!(post.compareDocumentPosition(ant) & Node.DOCUMENT_POSITION_PRECEDING);
  1273 |   };
  1274 | }
  1275 | 
  1276 | async function expectPosteriorEnElDOM(page, selectorPosterior, selectorAnterior) {
  1277 |   const esPosterior = await page.evaluate(
  1278 |     compareDocumentPositionEsPosterior(selectorPosterior, selectorAnterior),
  1279 |     [selectorPosterior, selectorAnterior]
  1280 |   );
  1281 |   expect(esPosterior, `${selectorPosterior} debería estar después de ${selectorAnterior} en el DOM`).toBe(true);
  1282 | }
  1283 | 
  1284 | test('abrir modal-agregar-tarea con modal-detalle-tarea activo lo muestra completo y por encima (fix tarea #6587, stacking: ba-mistareas-modal-stacking-refresh)', async ({ page }) => {
  1285 |   await abrirMisTareas(page);
  1286 | 
  1287 |   const tarjeta = page.locator('.kanban-card').first();
  1288 |   await expect(tarjeta).toBeVisible();
  1289 |   await tarjeta.click();
  1290 |   await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  1291 | 
  1292 |   await page.locator('#btn-editar-informacion').click();
  1293 |   await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  1294 | 
  1295 |   await expectPosteriorEnElDOM(page, '#modal-agregar-tarea', '#modal-detalle-tarea');
  1296 | 
  1297 |   // Playwright exige que el elemento no esté tapado para poder clickearlo - si modal-agregar-tarea
  1298 |   // quedara detrás de modal-detalle-tarea (bug original, y regresión real detectada en vivo durante
  1299 |   // ba-mistareas-modal-stacking-refresh), este click fallaría por estar obscurecido.
  1300 |   await page.locator('#modal-agregar-tarea > .modal-dialog > .modal-content > .modal-header > .close').click();
  1301 |   await expect(page.locator('#modal-agregar-tarea')).toBeHidden();
  1302 | });
  1303 | 
  1304 | test('abrir solo modal-detalle-tarea (sin modal-agregar-tarea) se muestra y cierra con normalidad (regresión tarea #6587)', async ({ page }) => {
  1305 |   await abrirMisTareas(page);
  1306 | 
  1307 |   const tarjeta = page.locator('.kanban-card').first();
  1308 |   await expect(tarjeta).toBeVisible();
  1309 |   await tarjeta.click();
  1310 |   await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  1311 | 
  1312 |   await page.locator('#modal-detalle-tarea .close').first().click();
  1313 |   await expect(page.locator('#modal-detalle-tarea')).toBeHidden();
  1314 | });
  1315 | 
  1316 | async function abrirDetalleDePrimeraTarea(page) {
  1317 |   const tarjeta = page.locator('.kanban-card').first();
  1318 |   await expect(tarjeta).toBeVisible();
> 1319 |   await tarjeta.click();
       |                 ^ Error: locator.click: Test timeout of 30000ms exceeded.
  1320 |   await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  1321 | }
  1322 | 
  1323 | const MODALES_HOJA_SOBRE_DETALLE = [
  1324 |   {
  1325 |     nombre: '#modal-adjuntar-archivos-tarea',
  1326 |     abrir: (page) => page.locator('#BUTTON_ADJ_ARCHIVOS').click(),
  1327 |   },
  1328 |   {
  1329 |     nombre: '#modal-editar-desc',
  1330 |     abrir: (page) => page.locator('button[onclick="abrirModalEdicion()"]').click(),
  1331 |   },
  1332 |   {
  1333 |     nombre: '#modal-derivar',
  1334 |     abrir: (page) => page.locator('#CONTROL_FORM_17042393').click(),
  1335 |   },
  1336 |   {
  1337 |     nombre: '#modal-agenda-tarea',
  1338 |     abrir: (page) => page.locator('#btn-ver-agenda').click(),
  1339 |   },
  1340 | ];
  1341 | 
  1342 | for (const { nombre, abrir } of MODALES_HOJA_SOBRE_DETALLE) {
  1343 |   test(`abrir ${nombre} con modal-detalle-tarea activo lo muestra completo y por encima (fix tarea #6594, stacking: ba-mistareas-modal-stacking-refresh)`, async ({ page }) => {
  1344 |     await abrirMisTareas(page);
  1345 |     await abrirDetalleDePrimeraTarea(page);
  1346 | 
  1347 |     await abrir(page);
  1348 |     const modalHijo = page.locator(nombre);
  1349 |     await expect(modalHijo).toBeVisible();
  1350 | 
  1351 |     await expectPosteriorEnElDOM(page, nombre, '#modal-detalle-tarea');
  1352 | 
  1353 |     // Igual que el test de modal-agregar-tarea: si quedara tapado detrás, este click fallaría por
  1354 |     // estar obscurecido, no solo el chequeo de orden en el DOM de arriba.
  1355 |     await modalHijo.locator('.modal-dialog .modal-header .close').click();
  1356 |     await expect(modalHijo).toBeHidden();
  1357 |   });
  1358 | }
  1359 | 
  1360 | // Change: ba-mistareas-modal-stacking-refresh (spec: misTareas/zindex-modales-detalle-tarea). Sexto
  1361 | // par descubierto en vivo durante la implementación, además de los cinco de design.md: la apertura
  1362 | // de #modal-detalle-tarea desde GRID_TAREAS_COLUMNA de #modal-tareas-columna debe dejarlo por
  1363 | // encima y, al cerrarlo, modal-tareas-columna debe quedar visible sin backdrops/restos.
  1364 | test('abrir el detalle desde GRID_TAREAS_COLUMNA lo muestra por encima de modal-tareas-columna, y cerrarlo deja la columna visible sin restos', async ({ page }) => {
  1365 |   await abrirMisTareas(page);
  1366 |   const columna = await columnaConAlgunaTarea(page);
  1367 |   test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  1368 |   const { estadoBD } = columna;
  1369 | 
  1370 |   await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  1371 |   await expect(page.locator('#modal-tareas-columna')).toBeVisible();
  1372 | 
  1373 |   const primeraFila = page.locator('#GRID_TAREAS_COLUMNA table tbody tr').first();
  1374 |   await primeraFila.locator('td:nth-child(10) .icon-ellipsis').click();
  1375 |   await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  1376 | 
  1377 |   await expectPosteriorEnElDOM(page, '#modal-detalle-tarea', '#modal-tareas-columna');
  1378 | 
  1379 |   // Si quedara detrás de modal-tareas-columna, este click fallaría por estar obscurecido.
  1380 |   await page.locator('#modal-detalle-tarea .close').first().click();
  1381 |   await expect(page.locator('#modal-detalle-tarea')).toBeHidden();
  1382 | 
  1383 |   // modal-tareas-columna sigue visible y operable (sin backdrop/resto del detalle encima).
  1384 |   await expect(page.locator('#modal-tareas-columna')).toBeVisible();
  1385 |   await expect(page.locator('#GRID_TAREAS_COLUMNA')).toBeVisible();
  1386 |   await page.locator('#modal-tareas-columna .close').click();
  1387 |   await expect(page.locator('#modal-tareas-columna')).toBeHidden();
  1388 | });
  1389 | 
  1390 | // Change: ba-fix-modal-derivar-mistareas (tarea JKmate #6618). El select "Desarrollador a
  1391 | // solicitar" (#selDesDerivar) invocaba PROC_GET_DESARROLLADORES(0) -- un procedure sin parámetros
  1392 | // de entrada -- y nunca cargaba opciones, rompiendo la derivación de tareas.
  1393 | test('abrir #modal-derivar carga opciones en el select de desarrollador y permite seleccionar una', async ({ page }) => {
  1394 |   await abrirMisTareas(page);
  1395 |   await abrirDetalleDePrimeraTarea(page);
  1396 | 
  1397 |   await page.locator('#CONTROL_FORM_17042393').click();
  1398 |   const modalDerivar = page.locator('#modal-derivar');
  1399 |   await expect(modalDerivar).toBeVisible();
  1400 | 
  1401 |   const selectDesarrollador = modalDerivar.locator('#selDesDerivar');
  1402 |   await expect.poll(
  1403 |     () => selectDesarrollador.locator('option').count(),
  1404 |     { message: 'esperando opciones cargadas en #selDesDerivar' }
  1405 |   ).toBeGreaterThan(1); // más de 1: la opción vacía + al menos un desarrollador real
  1406 | 
  1407 |   const primeraOpcionReal = selectDesarrollador.locator('option').nth(1);
  1408 |   const valorElegido = await primeraOpcionReal.getAttribute('value');
  1409 |   expect(valorElegido).toBeTruthy();
  1410 | 
  1411 |   await selectDesarrollador.selectOption(valorElegido);
  1412 |   await expect(selectDesarrollador).toHaveValue(valorElegido);
  1413 | });
  1414 | 
  1415 | // #modal-todos-adjuntos-carousel-tarea se abre al clickear cualquier adjunto ya persistido
  1416 | // (abrirCarouselTodosAdjuntosTarea en FORM_SCRIPTS.js, change ba-mistareas-carousel-adjuntos,
  1417 | // reemplaza a abrirModalAdjunto / #modal-adjunto-tarea) - depende de datos reales de la tarea
  1418 | // elegida, por eso el test se saltea si la primera tarea del tablero no tiene ningún adjunto
  1419 | // cargado.
```
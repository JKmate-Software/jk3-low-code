-- Convierte el CONTENIDO (JSON de bloques Editor.js) de las versiones NRO_VERSION=1 de los
-- articulos de HelpDesk migrados (tarea JKmate #5911) a Markdown, sin sobrescribir el original:
-- crea NRO_VERSION=2 (Markdown, Publicado) y pasa NRO_VERSION=1 a Borrador.
-- Tarea JKmate #5934. Excluye los articulos 6 y 7: NRO_VERSION=1 tiene CONTENIDO NULL en ambos
-- (no hay JSON que convertir), confirmado con el desarrollador -- quedan tal cual estan.
-- DML directo sobre ARTICULOS_HELPDESK_VERSIONES sin pasar por un SP: backfill de datos de una
-- sola vez, mismo precedente que db-scripts/helpDesk/aplicados/20260907-fixtures-testing-versionado.sql.

-- CONTENIDO original (JSON Editor.js) del articulo 1, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1776775837733,"blocks":[{"id":"pNNpFRcVK5","type":"header","data":{"text":"Creación de usuario","level":2}},{"id":"JHXaJ1fWKd","type":"paragraph","data":{"text":"Complete los datos básicos del nuevo usuario, incluyendo nombre, usuario y contraseña. Asigne los permisos o roles correspondientes según sus funciones dentro del sistema. Verifique que la información sea correcta antes de guardar para asegurar un acceso adecuado."}},{"id":"uF63RcRDMZ","type":"header","data":{"text":"Requisitos","level":2}},{"id":"QbCJl41Ii4","type":"paragraph","data":{"text":"Listado de requisitos para la creacion de usuarios"}},{"id":"2pCJZQ9F8_","type":"delimiter","data":{}},{"id":"EYYz0RGL7B","type":"header","data":{"text":"Resultados","level":2}},{"id":"uHyDPdttN3","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Listas","meta":{},"items":[]},{"content":"No ","meta":{},"items":[]},{"content":"ordenadas","meta":{},"items":[]}]}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (1, 2,
     '## Creación de usuario' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Complete los datos básicos del nuevo usuario, incluyendo nombre, usuario y contraseña. Asigne los permisos o roles correspondientes según sus funciones dentro del sistema. Verifique que la información sea correcta antes de guardar para asegurar un acceso adecuado.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Requisitos' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Listado de requisitos para la creacion de usuarios' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '---' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Resultados' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Listas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- ordenadas',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 2231, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 1 AND NRO_VERSION = 1;

-- CONTENIDO original (JSON Editor.js) del articulo 2, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1782750184326,"blocks":[{"id":"DKUUZH6BTQ","type":"header","data":{"text":"¿Para qué sirven estos formularios?","level":2}},{"id":"KESkR7UOEV","type":"paragraph","data":{"text":"Los formularios ABM (alta, baja y modificación) permiten administrar la información registrada en el sistema. Desde ellos es posible consultar registros existentes, crear nuevos, modificar datos y, según los permisos disponibles, eliminar registros."}},{"id":"seWQlKay1S","type":"header","data":{"text":"¿Cuándo usarlo?","level":2}},{"id":"CLx7XWfw0x","type":"paragraph","data":{"text":"Utilice un formulario ABM cuando necesite:"}},{"id":"Fb3AULBLYA","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Consultar información registrada.","meta":{},"items":[]},{"content":"Buscar registros específicos.","meta":{},"items":[]},{"content":"Aplicar filtros para localizar datos.","meta":{},"items":[]},{"content":"Crear nuevos registros.","meta":{},"items":[]},{"content":"Modificar información existente.","meta":{},"items":[]},{"content":"Eliminar registros.","meta":{},"items":[]}]}},{"id":"5BJ-KludM9","type":"header","data":{"text":"Configuraciones necesarias previas","level":2}},{"id":"USWOWAmlFe","type":"paragraph","data":{"text":"Antes de utilizar el formulario:"}},{"id":"Tj2C8qH_Zd","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Contar con permisos de acceso al módulo correspondiente.","meta":{},"items":[]},{"content":"Tener asignados los permisos necesarios para consultar, crear, modificar o eliminar registros.\n\n","meta":{},"items":[]}]}},{"id":"YDi_v_yhWq","type":"header","data":{"text":"¿Qué verá al ingresar?","level":2}},{"id":"6ofuMY1LhJ","type":"paragraph","data":{"text":"Al acceder a la mayoría de los formularios de gestión del sistema, lo primero que se mostrará será una grilla de registros."}},{"id":"XvvsxbkktD","type":"paragraph","data":{"text":"Esta grilla contiene todos los registros disponibles de la entidad que está administrando (por ejemplo: clientes, empresas, artículos, proveedores, usuarios, etc.)."}},{"id":"dmBeHP04cg","type":"paragraph","data":{"text":"La grilla está compuesta por filas y columnas, donde cada fila representa un registro y cada columna muestra información relacionada con dicho registro."}},{"id":"AxapN91afo","type":"paragraph","data":{"text":"<b>Área de filtros y búsqueda</b>"}},{"id":"VynLiUbYqI","type":"image","data":{"url":"http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/8E51C40B83C48646EC8A3D419BE30490.png"}},{"id":"oH2XnSknjv","type":"paragraph","data":{"text":"En la parte superior de la grilla encontrará la sección de filtros, que permite localizar registros de manera rápida."}},{"id":"oOadmMhl7f","type":"paragraph","data":{"text":"<b>Campo:&nbsp;</b>Permite seleccionar el dato sobre el cual desea realizar la búsqueda."}},{"id":"M8xdKVYWPp","type":"paragraph","data":{"text":"<b>Comienza:&nbsp;</b>Permite buscar registros cuyo valor comience con el texto ingresado."}},{"id":"6taFs3f4cX","type":"paragraph","data":{"text":"<b>Contiene:&nbsp;</b>Permite buscar registros que incluyan el texto ingresado en cualquier posición."}},{"id":"P2DyTY3dap","type":"paragraph","data":{"text":"<b>Aplicar filtros:&nbsp;</b>Ejecuta la búsqueda utilizando los criterios ingresados."}},{"id":"V1U4pTJUK1","type":"paragraph","data":{"text":"<b>Limpiar:&nbsp;</b>Elimina todos los filtros aplicados y vuelve a mostrar la lista completa de registros."}},{"id":"E-Revv5GoE","type":"paragraph","data":{"text":"<b>Botón Filtros:&nbsp;</b>Permite mostrar u ocultar el panel de filtros según el espacio disponible en pantalla o las necesidades del usuario."}},{"id":"fojst4HTQt","type":"delimiter","data":{}},{"id":"V-1t5TaibK","type":"header","data":{"text":"La grilla de registros:","level":2}},{"id":"p4JKoIBDo_","type":"paragraph","data":{"text":"La grilla es el componente principal del formulario y muestra todos los registros disponibles de la entidad que se está administrando."}},{"id":"j4UiXRbWq7","type":"paragraph","data":{"text":"Cada fila representa un registro y cada columna contiene información asociada a ese registro, como su código, nombre, descripción, estado u otros datos relevantes."}},{"id":"e82W0P7K2G","type":"image","data":{"url":"http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/929DA65987F8E8F28CE22D8AB9A6CFA3.png"}},{"id":"V2lwO82F04","type":"header","data":{"text":"Seleccionar un registro","level":2}},{"id":"tmSZp6zguE","type":"paragraph","data":{"text":"La primera columna de la grilla permite seleccionar un registro."}},{"id":"Kl_7GRy336","type":"paragraph","data":{"text":"Para ello, haga clic sobre el círculo ubicado al comienzo de la fila correspondiente."}},{"id":"uIa8eAyNPj","type":"image","data":{"url":"http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/924E24D9D1A4D062C85E9BA29F687ED8.png"}},{"id":"KCXmbXT94Q","type":"paragraph","data":{"text":"Una vez seleccionado, el registro quedará disponible para realizar acciones como visualizar, modificar o eliminar, según los permisos del usuario y las opciones disponibles en el formulario."}},{"id":"TiUurq_RKR","type":"header","data":{"text":"Barra de acciones","level":2}},{"id":"V2pIAKFjiJ","type":"image","data":{"url":"http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/7648D667E8248003DE74A6F7FA4C3508.png"}},{"id":"CHoYdArm_I","type":"paragraph","data":{"text":"<b>Buscar:&nbsp;</b>El botón Buscar permite volver al estado inicial del formulario. Mostrando la grilla de registros existentes.&nbsp; &nbsp;"}},{"id":"44FracazmZ","type":"paragraph","data":{"text":"<b>Crear:&nbsp;</b>El botón + Crear permite crear un nuevo registro."}},{"id":"_F_ePUVh6o","type":"paragraph","data":{"text":"<b>Editar:&nbsp;</b>Para modificar un registro existente, primero deberá seleccionarlo en la grilla. Luego, presione el botón Editar."}},{"id":"ZULU4618P_","type":"paragraph","data":{"text":"<b>Guardar:&nbsp;</b>Una vez completada la carga o modificación de un registro, el botón Guardar almacena los cambios realizados."}},{"id":"J_k21y4iMI","type":"paragraph","data":{"text":"<b>Cancelar:&nbsp;</b>Permite cancelar la operación que se está realizando y cerrar el formulario sin guardar los cambios efectuados."}},{"id":"fLAm5dEwpB","type":"paragraph","data":{"text":"<b>Eliminar un registro:&nbsp;</b>Permite eliminar el registro seleccionado."}},{"id":"_wmUlH2As8","type":"paragraph","data":{"text":"<br>"}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (2, 2,
     '## ¿Para qué sirven estos formularios?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Los formularios ABM (alta, baja y modificación) permiten administrar la información registrada en el sistema. Desde ellos es posible consultar registros existentes, crear nuevos, modificar datos y, según los permisos disponibles, eliminar registros.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## ¿Cuándo usarlo?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Utilice un formulario ABM cuando necesite:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Consultar información registrada.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Buscar registros específicos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Aplicar filtros para localizar datos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Crear nuevos registros.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Modificar información existente.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Eliminar registros.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Configuraciones necesarias previas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Antes de utilizar el formulario:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Contar con permisos de acceso al módulo correspondiente.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Tener asignados los permisos necesarios para consultar, crear, modificar o eliminar registros.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## ¿Qué verá al ingresar?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Al acceder a la mayoría de los formularios de gestión del sistema, lo primero que se mostrará será una grilla de registros.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Esta grilla contiene todos los registros disponibles de la entidad que está administrando (por ejemplo: clientes, empresas, artículos, proveedores, usuarios, etc.).' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'La grilla está compuesta por filas y columnas, donde cada fila representa un registro y cada columna muestra información relacionada con dicho registro.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Área de filtros y búsqueda</b>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '![](http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/8E51C40B83C48646EC8A3D419BE30490.png)' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'En la parte superior de la grilla encontrará la sección de filtros, que permite localizar registros de manera rápida.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Campo:&nbsp;</b>Permite seleccionar el dato sobre el cual desea realizar la búsqueda.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Comienza:&nbsp;</b>Permite buscar registros cuyo valor comience con el texto ingresado.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Contiene:&nbsp;</b>Permite buscar registros que incluyan el texto ingresado en cualquier posición.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Aplicar filtros:&nbsp;</b>Ejecuta la búsqueda utilizando los criterios ingresados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Limpiar:&nbsp;</b>Elimina todos los filtros aplicados y vuelve a mostrar la lista completa de registros.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Botón Filtros:&nbsp;</b>Permite mostrar u ocultar el panel de filtros según el espacio disponible en pantalla o las necesidades del usuario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '---' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## La grilla de registros:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'La grilla es el componente principal del formulario y muestra todos los registros disponibles de la entidad que se está administrando.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Cada fila representa un registro y cada columna contiene información asociada a ese registro, como su código, nombre, descripción, estado u otros datos relevantes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '![](http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/929DA65987F8E8F28CE22D8AB9A6CFA3.png)' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Seleccionar un registro' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'La primera columna de la grilla permite seleccionar un registro.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Para ello, haga clic sobre el círculo ubicado al comienzo de la fila correspondiente.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '![](http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/924E24D9D1A4D062C85E9BA29F687ED8.png)' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Una vez seleccionado, el registro quedará disponible para realizar acciones como visualizar, modificar o eliminar, según los permisos del usuario y las opciones disponibles en el formulario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Barra de acciones' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '![](http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/7648D667E8248003DE74A6F7FA4C3508.png)' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Buscar:&nbsp;</b>El botón Buscar permite volver al estado inicial del formulario. Mostrando la grilla de registros existentes.&nbsp; &nbsp;' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Crear:&nbsp;</b>El botón + Crear permite crear un nuevo registro.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Editar:&nbsp;</b>Para modificar un registro existente, primero deberá seleccionarlo en la grilla. Luego, presione el botón Editar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Guardar:&nbsp;</b>Una vez completada la carga o modificación de un registro, el botón Guardar almacena los cambios realizados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Cancelar:&nbsp;</b>Permite cancelar la operación que se está realizando y cerrar el formulario sin guardar los cambios efectuados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Eliminar un registro:&nbsp;</b>Permite eliminar el registro seleccionado.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<br>',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 2231, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 2 AND NRO_VERSION = 1;

-- CONTENIDO original (JSON Editor.js) del articulo 3, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1782750439865,"blocks":[{"id":"k0vgpPdaa2","type":"paragraph","data":{"text":"Los formularios disponibles en el sistema se muestran de acuerdo con el perfil de seguridad asignado a cada usuario. Si no puede visualizar un formulario, es posible que su usuario no cuente con los permisos necesarios para acceder al mismo."}},{"id":"_gkZiqxUDV","type":"paragraph","data":{"text":"Si considera que debería tener acceso a este formulario, comuníquese con el administrador del sistema para verificar o actualizar los permisos correspondientes."}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (3, 2,
     'Los formularios disponibles en el sistema se muestran de acuerdo con el perfil de seguridad asignado a cada usuario. Si no puede visualizar un formulario, es posible que su usuario no cuente con los permisos necesarios para acceder al mismo.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Si considera que debería tener acceso a este formulario, comuníquese con el administrador del sistema para verificar o actualizar los permisos correspondientes.',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 2231, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 3 AND NRO_VERSION = 1;

-- CONTENIDO original (JSON Editor.js) del articulo 4, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1776881166563,"blocks":[{"id":"EWGp3CYSKO","type":"header","data":{"text":"1. ¿Para qué sirve este formulario?","level":2}},{"id":"w3ZfC4nCaW","type":"paragraph","data":{"text":"&nbsp; Este formulario permite registrar la salida de artículos del stock de la funeraria, asociados a un egreso.\nSe utiliza para descontar del inventario los productos utilizados en distintos procesos operativos, como servicios de sepelio u otros movimientos internos.&nbsp;&nbsp;"}},{"id":"YMPfUgneLu","type":"header","data":{"text":"2. ¿Cuándo usarlo?","level":2}},{"id":"Nzdygbfsnr","type":"paragraph","data":{"text":"Este formulario debe utilizarse en los siguientes casos:"}},{"id":"3wlsstdvAT","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Cuando se necesita registrar la salida de artículos del depósito","meta":{},"items":[]}]}},{"id":"oCPSF8pYuo","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Cuando se utilizan productos en un servicio de sepelio","meta":{},"items":[]}]}},{"id":"w6fPwDWI01","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Cuando se realiza un egreso de stock por consumo interno o movimiento administrativo","meta":{},"items":[]}]}},{"id":"6wajCwZgwE","type":"header","data":{"text":"3. Configuraciones necesarias previas","level":2}},{"id":"nKAjkFhkG7","type":"paragraph","data":{"text":"Antes de operar este formulario, verificar:"}},{"id":"n7yOs5YUXO","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"El tipo de comprobante debe estar asociado al módulo de funeraria","meta":{},"items":[]},{"content":"El usuario debe tener asignado el tipo de comprobante a utilizar","meta":{},"items":[]},{"content":"Debe existir un talonario activo y asignado al usuario","meta":{},"items":[]},{"content":"Los artículos deben tener stock disponible (según configuración)","meta":{},"items":[]},{"content":"Los depósitos deben estar correctamente configurados","meta":{},"items":[]}]}},{"id":"LfGYFkcm1o","type":"header","data":{"text":"4. Flujo general del proceso","level":2}},{"id":"DVQK8_jmi1","type":"paragraph","data":{"text":"<b>Ayuda asistida disponible.&nbsp;</b>"}},{"id":"ncb3ePl1Mv","type":"header","data":{"text":"5. Campos y secciones del formulario","level":2}},{"id":"L-gcE943rd","type":"paragraph","data":{"text":"<b>Tipo de comprobante</b>"}},{"id":"B5zAt8R1-3","type":"paragraph","data":{"text":"Define el tipo de egreso que se realizará.\nDebe corresponder al módulo de funeraria y estar habilitado para el usuario."}},{"id":"p4qL11MAcQ","type":"paragraph","data":{"text":"<b>Talonario</b>"}},{"id":"xf2-HiL1O2","type":"paragraph","data":{"text":"&nbsp; Corresponde al talonario que se utilizará para registrar el comprobante.\nDebe estar activo y asignado al usuario."}},{"id":"pVDnFNm-fx","type":"paragraph","data":{"text":"<b>Depósito</b>"}},{"id":"Rbzyx1dq1k","type":"paragraph","data":{"text":"Indica el depósito desde donde se realizará el egreso."}},{"id":"ebJXBtN4tU","type":"paragraph","data":{"text":"Al seleccionar un depósito:"}},{"id":"mucpSQN2lt","type":"paragraph","data":{"text":"-&nbsp;El sistema buscará el stock disponible del artículo seleccionado"}},{"id":"0U7pTx2wjW","type":"paragraph","data":{"text":"-&nbsp;\n\nSi no encuentra coincidencias, se mostrará el mensaje:&nbsp; La búsqueda no trajo ningún registro\n\n"}},{"id":"3h6dhyyCXB","type":"paragraph","data":{"text":"- Si existen coincidencias, se mostrará una grilla con las existencias por lote"}},{"id":"lIlRrD5zqJ","type":"header","data":{"text":"6. Resultado esperado","level":2}},{"id":"oGEx_GkdVQ","type":"paragraph","data":{"text":"Al confirmar el egreso:"}},{"id":"ht69W8vZ8J","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Se registra el comprobante de egreso de stock","meta":{},"items":[]},{"content":"Se descuenta la cantidad correspondiente del depósito seleccionado","meta":{},"items":[]},{"content":"Se actualiza el inventario del sistema","meta":{},"items":[]}]}},{"id":"WyPvKqfy9I","type":"header","data":{"text":"7. Errores comunes y validaciones","level":2}},{"id":"8higzHv0bq","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"No se puede continuar sin seleccionar tipo de comprobante o talonario","meta":{},"items":[]}]}},{"id":"X87F3ko9P3","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"El usuario no tiene permisos sobre el tipo de comprobante","meta":{},"items":[]}]}},{"id":"Rddlm824Xs","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"El depósito no tiene stock disponible para el artículo","meta":{},"items":[]}]}},{"id":"6q9_70GXf7","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"El sistema rechaza el egreso si no se permite stock en cero","meta":{},"items":[]},{"content":"&nbsp;No se seleccionó lote cuando es requerido8. Recomendaciones / buenas prácticas","meta":{},"items":[]}]}},{"id":"PuMGWJDwJn","type":"warning","data":{"title":"<b>Atención</b>","message":"El usuario debe tener los permisos necesarios.&nbsp;"}},{"id":"VWx_iNy00Y","type":"header","data":{"text":"8. Recomendaciones / buenas prácticas","level":2}},{"id":"LbhQ_Xok9j","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Verificar el stock disponible antes de confirmar el egreso","meta":{},"items":[]},{"content":"Seleccionar correctamente el depósito para evitar inconsistencias","meta":{},"items":[]},{"content":"Revisar la configuración del tipo de comprobante","meta":{},"items":[]},{"content":"Controlar que los artículos seleccionados correspondan al movimiento real","meta":{},"items":[]},{"content":"Evitar registrar egresos con stock negativo salvo que esté justificado","meta":{},"items":[]}]}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (4, 2,
     '## 1. ¿Para qué sirve este formulario?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '&nbsp; Este formulario permite registrar la salida de artículos del stock de la funeraria, asociados a un egreso. Se utiliza para descontar del inventario los productos utilizados en distintos procesos operativos, como servicios de sepelio u otros movimientos internos.&nbsp;&nbsp;' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 2. ¿Cuándo usarlo?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este formulario debe utilizarse en los siguientes casos:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Cuando se necesita registrar la salida de artículos del depósito' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Cuando se utilizan productos en un servicio de sepelio' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Cuando se realiza un egreso de stock por consumo interno o movimiento administrativo' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 3. Configuraciones necesarias previas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Antes de operar este formulario, verificar:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- El tipo de comprobante debe estar asociado al módulo de funeraria' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- El usuario debe tener asignado el tipo de comprobante a utilizar' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Debe existir un talonario activo y asignado al usuario' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Los artículos deben tener stock disponible (según configuración)' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Los depósitos deben estar correctamente configurados' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 4. Flujo general del proceso' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Ayuda asistida disponible.&nbsp;</b>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 5. Campos y secciones del formulario' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Tipo de comprobante</b>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Define el tipo de egreso que se realizará. Debe corresponder al módulo de funeraria y estar habilitado para el usuario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Talonario</b>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '&nbsp; Corresponde al talonario que se utilizará para registrar el comprobante. Debe estar activo y asignado al usuario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Depósito</b>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Indica el depósito desde donde se realizará el egreso.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Al seleccionar un depósito:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '\-&nbsp;El sistema buscará el stock disponible del artículo seleccionado' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '\-&nbsp; Si no encuentra coincidencias, se mostrará el mensaje:&nbsp; La búsqueda no trajo ningún registro' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '\- Si existen coincidencias, se mostrará una grilla con las existencias por lote' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 6. Resultado esperado' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Al confirmar el egreso:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Se registra el comprobante de egreso de stock' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Se descuenta la cantidad correspondiente del depósito seleccionado' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Se actualiza el inventario del sistema' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 7. Errores comunes y validaciones' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No se puede continuar sin seleccionar tipo de comprobante o talonario' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- El usuario no tiene permisos sobre el tipo de comprobante' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- El depósito no tiene stock disponible para el artículo' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- El sistema rechaza el egreso si no se permite stock en cero' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- &nbsp;No se seleccionó lote cuando es requerido8. Recomendaciones / buenas prácticas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> [!WARNING]' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> **<b>Atención</b>**' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> El usuario debe tener los permisos necesarios.&nbsp;' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 8. Recomendaciones / buenas prácticas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Verificar el stock disponible antes de confirmar el egreso' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Seleccionar correctamente el depósito para evitar inconsistencias' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Revisar la configuración del tipo de comprobante' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Controlar que los artículos seleccionados correspondan al movimiento real' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Evitar registrar egresos con stock negativo salvo que esté justificado',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 2231, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 4 AND NRO_VERSION = 1;

-- CONTENIDO original (JSON Editor.js) del articulo 5, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1782762627478,"blocks":[{"id":"GFtvnimgd3","type":"header","data":{"text":"¿Para qué sirve este formulario?","level":2}},{"id":"tSEMCct1Qy","type":"paragraph","data":{"text":"Este formulario permite registrar una llamada recibida que representa una posible solicitud de servicio funerario."}},{"id":"JoJsKh2ygT","type":"paragraph","data":{"text":"Durante el registro se recopila la información inicial del servicio solicitado, los datos del difunto, del solicitante y del cliente asociado. Esta información constituye la base para continuar posteriormente con la confirmación y gestión del servicio."}},{"id":"BaZGvyDqX7","type":"header","data":{"text":"¿Cuándo usarlo?","level":2}},{"id":"8Zbi2dFu7C","type":"paragraph","data":{"text":"Utilice este formulario cada vez que la funeraria reciba una solicitud inicial de un servicio funerario."}},{"id":"uGn1ZHEw-i","type":"header","data":{"text":"Configuraciones necesarias previas","level":2}},{"id":"Ct7B9v7AL0","type":"paragraph","data":{"text":"Antes de utilizar este formulario, verifique que existan las siguientes configuraciones:"}},{"id":"lC2T86Eyga","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"El <b>Tipo de Servicio</b> Funerario debe estar creado en el sistema.","meta":{},"items":[]},{"content":"La <b>Sucursal </b>debe estar configurada para prestar servicios funerarios y asociada al usuario que realiza la carga.","meta":{},"items":[]},{"content":"El <b>Vendedor </b>debe estar configurado con la opción \"Es vendedor funeraria\".","meta":{},"items":[]},{"content":"El <b>Tipo de Deceso</b> debe existir en el sistema.","meta":{},"items":[]}]}},{"id":"7CBv4PsPVv","type":"paragraph","data":{"text":"En caso de faltar alguna configuración, puede administrarse desde los formularios correspondientes."}},{"id":"gU_rLun5wB","type":"header","data":{"text":"Flujo general del proceso","level":2}},{"id":"ijqACd6U2D","type":"list","data":{"style":"ordered","meta":{"counterType":"numeric"},"items":[{"content":"Registrar los datos generales de la llamada.","meta":{},"items":[]},{"content":"Ingresar la información del difunto.","meta":{},"items":[]},{"content":"Registrar los datos del solicitante.","meta":{},"items":[]},{"content":"Definir si el cliente es el mismo solicitante o cargar un cliente diferente posteriormente.","meta":{},"items":[]},{"content":"Agregar observaciones.","meta":{},"items":[]},{"content":"Revisar el resumen de la información ingresada.","meta":{},"items":[]},{"content":"Confirmar la creación de la llamada para continuar con el proceso de confirmación del servicio.","meta":{},"items":[]}]}},{"id":"YLYjjCsB2g","type":"header","data":{"text":"Campos y secciones del formulario","level":2}},{"id":"bjlRDcDZIU","type":"header","data":{"text":"Datos generales del preservicio","level":2}},{"id":"eh1CZRCTEq","type":"paragraph","data":{"text":"<b>Tipo de servicio:&nbsp;</b>Seleccione el tipo de servicio funerario solicitado (por ejemplo: sepelio, cremación, traslado, entre otros).&nbsp;<b>Obligatorio</b>."}},{"id":"VF6eM0HN8G","type":"paragraph","data":{"text":"<b>Sucursal:&nbsp;</b>Seleccione la sucursal responsable de atender la llamada o prestar el servicio.&nbsp;La sucursal debe estar habilitada para prestar servicios funerarios y encontrarse asociada al usuario que realiza la carga.&nbsp;<b>Obligatorio.</b>"}},{"id":"uFxDSUVU06","type":"paragraph","data":{"text":"<b>Vendedor:&nbsp;</b><b>Fecha de registro:&nbsp;</b>Corresponde a la fecha en que se registra la llamada.Seleccione la persona que recepciona la llamada o representa a la empresa durante la gestión.&nbsp;El vendedor debe estar configurado como \"Es vendedor funeraria\".&nbsp;<b>Obligatorio.</b>"}},{"id":"EzmuuVDmbD","type":"paragraph","data":{"text":"<b>Fecha de registro:&nbsp;</b>Corresponde a la fecha en que se registra la llamada.&nbsp;Se completa automáticamente, aunque puede modificarse si resulta necesario. <b>Obligatorio</b>."}},{"id":"M7Aj5oyDfT","type":"paragraph","data":{"text":"<b>Fecha de fallecimiento:&nbsp;</b>Ingrese la fecha de fallecimiento.&nbsp;<b>Obligatorio</b>."}},{"id":"dKC9Zk3mpH","type":"paragraph","data":{"text":"<b>Tipo de deceso:&nbsp;</b>Seleccione el tipo de deceso correspondiente.&nbsp;<b>Obligatorio.</b>"}},{"id":"dtb-friZPG","type":"header","data":{"text":"Datos del difunto","level":2}},{"id":"RvPAuQbvjZ","type":"paragraph","data":{"text":"<b>Tipo de documento:&nbsp;</b>Seleccione el tipo de documento.&nbsp;<b>Opcional</b>, salvo que se ingrese un número de documento."}},{"id":"TqSPjGzE7A","type":"paragraph","data":{"text":"<b>Número de documento:&nbsp;</b>Ingrese el número de documento del difunto. Si el documento ya existe en la base de datos, el sistema completará automáticamente los datos personales."}},{"id":"lxDmfjs6m1","type":"paragraph","data":{"text":"<i>Importante: si se informa un número de documento, el tipo de documento pasa a ser obligatorio.</i>"}},{"id":"g02U-6wRzW","type":"paragraph","data":{"text":"<b>Nombre:&nbsp;</b>Ingrese el nombre del difunto.&nbsp;<b>Obligatorio</b>."}},{"id":"Ho8XcTBFrw","type":"paragraph","data":{"text":"<b>Apellido paterno:&nbsp;</b>Ingrese el apellido paterno del difunto.<b>&nbsp;Obligatorio.</b>"}},{"id":"zK8elfVuPI","type":"paragraph","data":{"text":"<b>Búsqueda manual:&nbsp;</b>Si no dispone del documento del difunto, puede realizar la búsqueda utilizando el nombre y los apellidos."}},{"id":"9XYdHdEDq9","type":"paragraph","data":{"text":"Si selecciona un registro incorrecto, puede limpiar la información cargada y efectuar una nueva búsqueda."}},{"id":"OVmyRNN5Op","type":"header","data":{"text":"Datos del solicitante","level":2}},{"id":"VXP833R0Zu","type":"paragraph","data":{"text":"El solicitante es la persona que mantiene el contacto directo con la funeraria durante el desarrollo del servicio."}},{"id":"hmX5QNIdHd","type":"paragraph","data":{"text":"<b>Tipo de documento y número de documento: </b>Mismo funcionamiento que en datos del difunto.&nbsp;"}},{"id":"HVAWY6Gsdo","type":"paragraph","data":{"text":"<b>Cliente igual al solicitante:&nbsp;</b>Este campo permite indicar que el cliente responsable del servicio será la misma persona que el solicitante. "}},{"id":"lrfSuWZmVy","type":"paragraph","data":{"text":"El cliente será quien figure como responsable del servicio y a quien posteriormente se le realizará la facturación.&nbsp;"}},{"id":"yOD41jpzsv","type":"paragraph","data":{"text":"Si aún no dispone de la información del cliente, puede dejar esta opción seleccionada y modificarla más adelante."}},{"id":"_8YTuMIbGS","type":"header","data":{"text":"Observaciones y resumen","level":2}},{"id":"TYwKHDFc6z","type":"paragraph","data":{"text":"<b>Observaciones:&nbsp;</b>Permite registrar información adicional relacionada con la llamada, instrucciones especiales o comentarios relevantes."}},{"id":"NT9i-6p3hr","type":"paragraph","data":{"text":"<b>Resumen:&nbsp;</b>Antes de finalizar, el sistema muestra un resumen con todos los datos cargados para que puedan verificarse antes de confirmar."}},{"id":"a-Rydp86x9","type":"header","data":{"text":"Resultado esperado","level":2}},{"id":"hkV8rfrDDg","type":"paragraph","data":{"text":"Una vez confirmado el formulario:"}},{"id":"21ZepaBPRo","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"La llamada queda registrada en el sistema.","meta":{},"items":[]},{"content":"Se almacena toda la información inicial del servicio funerario.","meta":{},"items":[]},{"content":"El registro queda disponible para continuar posteriormente con la confirmación y gestión del servicio.","meta":{},"items":[]}]}},{"id":"dUNO3uTFJH","type":"header","data":{"text":"Errores comunes y validaciones\n\n","level":2}},{"id":"JdtCD_TYsA","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"No seleccionar un tipo de servicio.","meta":{},"items":[]},{"content":"No seleccionar una sucursal habilitada para servicios funerarios.","meta":{},"items":[]},{"content":"Seleccionar un vendedor que no esté configurado como vendedor funerario.","meta":{},"items":[]},{"content":"No ingresar la fecha de fallecimiento.","meta":{},"items":[]},{"content":"No seleccionar un tipo de deceso.","meta":{},"items":[]},{"content":"Informar un número de documento sin indicar previamente el tipo de documento.","meta":{},"items":[]},{"content":"Confirmar un cliente obtenido mediante búsqueda manual sin verificar previamente que corresponda a la persona correcta.","meta":{},"items":[]}]}},{"id":"70HlvY6gP5","type":"header","data":{"text":"Recomendaciones / buenas prácticas","level":2}},{"id":"3_84MZudbB","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Verifique siempre la información recuperada automáticamente mediante el documento.","meta":{},"items":[]}]}},{"id":"MA0o7_JO2h","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Si realiza búsquedas por nombre, confirme cuidadosamente la identidad antes de continuar.","meta":{},"items":[]}]}},{"id":"EhfbVmI4bH","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Complete la mayor cantidad de información posible del solicitante para facilitar futuras gestiones.","meta":{},"items":[]}]}},{"id":"8hvAdtWyEj","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Revise el resumen final antes de confirmar la creación de la llamada.","meta":{},"items":[]}]}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (5, 2,
     '## ¿Para qué sirve este formulario?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este formulario permite registrar una llamada recibida que representa una posible solicitud de servicio funerario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Durante el registro se recopila la información inicial del servicio solicitado, los datos del difunto, del solicitante y del cliente asociado. Esta información constituye la base para continuar posteriormente con la confirmación y gestión del servicio.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## ¿Cuándo usarlo?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Utilice este formulario cada vez que la funeraria reciba una solicitud inicial de un servicio funerario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Configuraciones necesarias previas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Antes de utilizar este formulario, verifique que existan las siguientes configuraciones:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- El <b>Tipo de Servicio</b> Funerario debe estar creado en el sistema.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- La <b>Sucursal </b>debe estar configurada para prestar servicios funerarios y asociada al usuario que realiza la carga.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- El <b>Vendedor </b>debe estar configurado con la opción "Es vendedor funeraria".' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- El <b>Tipo de Deceso</b> debe existir en el sistema.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'En caso de faltar alguna configuración, puede administrarse desde los formularios correspondientes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Flujo general del proceso' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '1. Registrar los datos generales de la llamada.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '2. Ingresar la información del difunto.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '3. Registrar los datos del solicitante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '4. Definir si el cliente es el mismo solicitante o cargar un cliente diferente posteriormente.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '5. Agregar observaciones.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '6. Revisar el resumen de la información ingresada.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '7. Confirmar la creación de la llamada para continuar con el proceso de confirmación del servicio.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Campos y secciones del formulario' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Datos generales del preservicio' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Tipo de servicio:&nbsp;</b>Seleccione el tipo de servicio funerario solicitado (por ejemplo: sepelio, cremación, traslado, entre otros).&nbsp;<b>Obligatorio</b>.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Sucursal:&nbsp;</b>Seleccione la sucursal responsable de atender la llamada o prestar el servicio.&nbsp;La sucursal debe estar habilitada para prestar servicios funerarios y encontrarse asociada al usuario que realiza la carga.&nbsp;<b>Obligatorio.</b>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Vendedor:&nbsp;</b><b>Fecha de registro:&nbsp;</b>Corresponde a la fecha en que se registra la llamada.Seleccione la persona que recepciona la llamada o representa a la empresa durante la gestión.&nbsp;El vendedor debe estar configurado como "Es vendedor funeraria".&nbsp;<b>Obligatorio.</b>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Fecha de registro:&nbsp;</b>Corresponde a la fecha en que se registra la llamada.&nbsp;Se completa automáticamente, aunque puede modificarse si resulta necesario. <b>Obligatorio</b>.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Fecha de fallecimiento:&nbsp;</b>Ingrese la fecha de fallecimiento.&nbsp;<b>Obligatorio</b>.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Tipo de deceso:&nbsp;</b>Seleccione el tipo de deceso correspondiente.&nbsp;<b>Obligatorio.</b>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Datos del difunto' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Tipo de documento:&nbsp;</b>Seleccione el tipo de documento.&nbsp;<b>Opcional</b>, salvo que se ingrese un número de documento.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Número de documento:&nbsp;</b>Ingrese el número de documento del difunto. Si el documento ya existe en la base de datos, el sistema completará automáticamente los datos personales.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<i>Importante: si se informa un número de documento, el tipo de documento pasa a ser obligatorio.</i>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Nombre:&nbsp;</b>Ingrese el nombre del difunto.&nbsp;<b>Obligatorio</b>.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Apellido paterno:&nbsp;</b>Ingrese el apellido paterno del difunto.<b>&nbsp;Obligatorio.</b>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Búsqueda manual:&nbsp;</b>Si no dispone del documento del difunto, puede realizar la búsqueda utilizando el nombre y los apellidos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Si selecciona un registro incorrecto, puede limpiar la información cargada y efectuar una nueva búsqueda.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Datos del solicitante' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'El solicitante es la persona que mantiene el contacto directo con la funeraria durante el desarrollo del servicio.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Tipo de documento y número de documento: </b>Mismo funcionamiento que en datos del difunto.&nbsp;' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Cliente igual al solicitante:&nbsp;</b>Este campo permite indicar que el cliente responsable del servicio será la misma persona que el solicitante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'El cliente será quien figure como responsable del servicio y a quien posteriormente se le realizará la facturación.&nbsp;' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Si aún no dispone de la información del cliente, puede dejar esta opción seleccionada y modificarla más adelante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Observaciones y resumen' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Observaciones:&nbsp;</b>Permite registrar información adicional relacionada con la llamada, instrucciones especiales o comentarios relevantes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Resumen:&nbsp;</b>Antes de finalizar, el sistema muestra un resumen con todos los datos cargados para que puedan verificarse antes de confirmar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Resultado esperado' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Una vez confirmado el formulario:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- La llamada queda registrada en el sistema.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Se almacena toda la información inicial del servicio funerario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- El registro queda disponible para continuar posteriormente con la confirmación y gestión del servicio.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Errores comunes y validaciones' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No seleccionar un tipo de servicio.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No seleccionar una sucursal habilitada para servicios funerarios.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Seleccionar un vendedor que no esté configurado como vendedor funerario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No ingresar la fecha de fallecimiento.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No seleccionar un tipo de deceso.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Informar un número de documento sin indicar previamente el tipo de documento.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Confirmar un cliente obtenido mediante búsqueda manual sin verificar previamente que corresponda a la persona correcta.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Recomendaciones / buenas prácticas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Verifique siempre la información recuperada automáticamente mediante el documento.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Si realiza búsquedas por nombre, confirme cuidadosamente la identidad antes de continuar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Complete la mayor cantidad de información posible del solicitante para facilitar futuras gestiones.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Revise el resumen final antes de confirmar la creación de la llamada.',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 2231, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 5 AND NRO_VERSION = 1;

-- CONTENIDO original (JSON Editor.js) del articulo 8, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1779225252533,"blocks":[{"id":"s2B8slQpwL","type":"header","data":{"text":"1. ¿Para qué sirve este formulario?","level":2}},{"id":"X03BChXbrH","type":"paragraph","data":{"text":"Este ABM permite crear y administrar los diferentes tipos de comprobantes que se utilizan en el sistema."}},{"id":"qihZGxJe2x","type":"paragraph","data":{"text":"Los tipos de comprobantes definen el comportamiento de los comprobantes que luego se generan en distintos procesos, por ejemplo: facturas, notas de crédito, notas de débito, pagos a proveedores o cobros a clientes."}},{"id":"bgQcsF7TyV","type":"header","data":{"text":"2. ¿Cuándo usarlo?","level":2}},{"id":"5UoW8uCNA0","type":"paragraph","data":{"text":"Usá este formulario cuando necesites crear, modificar o configurar un tipo de comprobante para que pueda ser utilizado en los procesos del sistema que generan comprobantes."}},{"id":"WdsN3sL4xl","type":"paragraph","data":{"text":"Por ejemplo:"}},{"id":"2oy7nK1kl1","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Emisión de facturas.\n","meta":{},"items":[]}]}},{"id":"_WFcX3gmjn","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Facturas de proveedores.\n","meta":{},"items":[]},{"content":"Pagos a proveedores.\n","meta":{},"items":[]},{"content":"Cobros a clientes.\n","meta":{},"items":[]},{"content":"Notas de crédito.\n","meta":{},"items":[]},{"content":"Notas de débito.\n","meta":{},"items":[]}]}},{"id":"-97wqy71H3","type":"paragraph","data":{"text":"Cada tipo de comprobante podrá utilizarse según su tipificación. Por ejemplo, un comprobante de tipo pago solo podrá utilizarse en pagos a proveedores, mientras que uno de tipo cobro solo podrá utilizarse en cobros a clientes."}},{"id":"Een8lERgvB","type":"header","data":{"text":"3. Configuraciones necesarias previas","level":2}},{"id":"7Ad89nEJxm","type":"paragraph","data":{"text":"Antes de crear un tipo de comprobante, es recomendable tener configurados previamente:"}},{"id":"fq3Gc4rynN","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Empresa a la que se vinculará el comprobante.\n","meta":{},"items":[]},{"content":"Modelo de asiento contable, si corresponde.\n","meta":{},"items":[]},{"content":"Cuentas contables de debe y haber.\n","meta":{},"items":[]},{"content":"Talonarios habilitados para la emisión.\n","meta":{},"items":[]},{"content":"Módulos del sistema donde estará disponible el comprobante.\n","meta":{},"items":[]}]}},{"id":"cHKp4aFynK","type":"header","data":{"text":"4. Flujo general del proceso","level":2}},{"id":"EhbclIqNFB","type":"list","data":{"style":"ordered","meta":{"counterType":"numeric"},"items":[{"content":"Ingresar al ABM de tipos de comprobantes.\n","meta":{},"items":[]},{"content":"Crear un nuevo registro.\n","meta":{},"items":[]},{"content":"Completar la descripción del tipo de comprobante.\n","meta":{},"items":[]},{"content":"Asociar la empresa correspondiente.\n","meta":{},"items":[]},{"content":"Ingresar una abreviatura o código corto.\n","meta":{},"items":[]},{"content":"Configurar el modelo de asiento contable, si aplica.\n","meta":{},"items":[]},{"content":"Definir las cuentas contables de debe y haber.\n","meta":{},"items":[]},{"content":"Asociar los talonarios habilitados.\n","meta":{},"items":[]},{"content":"Seleccionar los módulos donde estará disponible.\n","meta":{},"items":[]},{"content":"Guardar la configuración.\n","meta":{},"items":[]}]}},{"id":"AZ9REvPgJ5","type":"header","data":{"text":"5. Campos y secciones del formulario","level":2}},{"id":"ohmswlxbSl","type":"header","data":{"text":"Descripción","level":3}},{"id":"BPPfVuw1CE","type":"paragraph","data":{"text":"Permite indicar el nombre del tipo de comprobante."}},{"id":"VA-jlM77oH","type":"paragraph","data":{"text":"Campo obligatorio."}},{"id":"IIH9PQwNPJ","type":"header","data":{"text":"Empresa","level":3}},{"id":"vBCSknjKIA","type":"paragraph","data":{"text":"Permite seleccionar la empresa a la que se vincula el tipo de comprobante."}},{"id":"OU1P2c8Pej","type":"header","data":{"text":"Abreviatura","level":3}},{"id":"8va7m_TKx5","type":"paragraph","data":{"text":"Permite ingresar una abreviatura o código corto que identifique el tipo de comprobante en listados o reportes."}},{"id":"9Q60S0aRfU","type":"paragraph","data":{"text":"Campo obligatorio."}},{"id":"b6I5_IY-KY","type":"header","data":{"text":"Modelo de asiento contable","level":3}},{"id":"zsUFqiOYtA","type":"paragraph","data":{"text":"Permite seleccionar el modelo de asiento contable que se aplicará automáticamente al generar el comprobante."}},{"id":"8Gog-FSwKy","type":"header","data":{"text":"Cuenta contable debe","level":3}},{"id":"w9uXnTiBcE","type":"paragraph","data":{"text":"Permite seleccionar la cuenta contable que se utilizará en el debe al registrar el comprobante."}},{"id":"UGciKniC6G","type":"header","data":{"text":"Cuenta contable haber","level":3}},{"id":"4QLTXBSs5Q","type":"paragraph","data":{"text":"Permite seleccionar la cuenta contable que se utilizará en el haber al registrar el comprobante."}},{"id":"NTnO5yHIws","type":"header","data":{"text":"Talonarios","level":3}},{"id":"ZQpO3F9NMu","type":"paragraph","data":{"text":"Permite asociar los talonarios habilitados para emitir este tipo de comprobante."}},{"id":"qbt_Zqrgld","type":"paragraph","data":{"text":"Cada talonario puede tener su propia numeración y configuración."}},{"id":"YSlCtAMUtn","type":"header","data":{"text":"Módulos","level":3}},{"id":"FxP9nr6KF5","type":"paragraph","data":{"text":"Permite seleccionar los módulos del sistema en los que estará disponible el comprobante."}},{"id":"2hOyxluErc","type":"paragraph","data":{"text":"Ejemplos: ventas, compras, stock, funeraria."}},{"id":"z4INIzq__O","type":"header","data":{"text":"6. Resultado esperado","level":2}},{"id":"unJys-rce6","type":"paragraph","data":{"text":"Al finalizar la carga, el tipo de comprobante queda disponible para ser utilizado en los procesos del sistema correspondientes, de acuerdo con su configuración y tipificación."}},{"id":"PEHWPSKNLa","type":"header","data":{"text":"7. Errores comunes y validaciones","level":2}},{"id":"0r3ZfgC8bo","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"No completar la descripción del tipo de comprobante.\n","meta":{},"items":[]},{"content":"No ingresar una abreviatura.\n","meta":{},"items":[]},{"content":"Asociar el comprobante a un módulo incorrecto.\n","meta":{},"items":[]},{"content":"No configurar talonarios cuando el comprobante requiere emisión.\n","meta":{},"items":[]},{"content":"Seleccionar cuentas contables incorrectas o incompletas.\n","meta":{},"items":[]},{"content":"Intentar utilizar un tipo de comprobante en un proceso que no corresponde a su tipificación.\n","meta":{},"items":[]}]}},{"id":"g5P66lr_m7","type":"header","data":{"text":"8. Recomendaciones / buenas prácticas","level":2}},{"id":"grVqEm6iwp","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Usar descripciones claras y fáciles de identificar.\n","meta":{},"items":[]},{"content":"Definir abreviaturas cortas y consistentes.\n","meta":{},"items":[]},{"content":"Verificar que los talonarios asociados tengan la numeración correcta.\n","meta":{},"items":[]},{"content":"Revisar las cuentas contables antes de habilitar el comprobante.\n","meta":{},"items":[]},{"content":"Asociar el tipo de comprobante solo a los módulos donde realmente debe utilizarse.\n","meta":{},"items":[]},{"content":"Mantener una nomenclatura uniforme para facilitar la búsqueda en listados y reportes.\n","meta":{},"items":[]}]}},{"id":"m8pPpCT-qS","type":"header","data":{"text":"9. Palabras clave","level":2}},{"id":"_JagnrwSBG","type":"paragraph","data":{"text":"Tipos de comprobantes, ABM comprobantes, facturas, notas de crédito, notas de débito, pago a proveedores, cobro a clientes, talonarios, cuentas contables, modelo de asiento, módulos del sistema."}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (8, 2,
     '## 1. ¿Para qué sirve este formulario?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este ABM permite crear y administrar los diferentes tipos de comprobantes que se utilizan en el sistema.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Los tipos de comprobantes definen el comportamiento de los comprobantes que luego se generan en distintos procesos, por ejemplo: facturas, notas de crédito, notas de débito, pagos a proveedores o cobros a clientes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 2. ¿Cuándo usarlo?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Usá este formulario cuando necesites crear, modificar o configurar un tipo de comprobante para que pueda ser utilizado en los procesos del sistema que generan comprobantes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Por ejemplo:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Emisión de facturas.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Facturas de proveedores.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Pagos a proveedores.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Cobros a clientes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Notas de crédito.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Notas de débito.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Cada tipo de comprobante podrá utilizarse según su tipificación. Por ejemplo, un comprobante de tipo pago solo podrá utilizarse en pagos a proveedores, mientras que uno de tipo cobro solo podrá utilizarse en cobros a clientes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 3. Configuraciones necesarias previas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Antes de crear un tipo de comprobante, es recomendable tener configurados previamente:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Empresa a la que se vinculará el comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Modelo de asiento contable, si corresponde.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Cuentas contables de debe y haber.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Talonarios habilitados para la emisión.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Módulos del sistema donde estará disponible el comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 4. Flujo general del proceso' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '1. Ingresar al ABM de tipos de comprobantes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '2. Crear un nuevo registro.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '3. Completar la descripción del tipo de comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '4. Asociar la empresa correspondiente.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '5. Ingresar una abreviatura o código corto.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '6. Configurar el modelo de asiento contable, si aplica.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '7. Definir las cuentas contables de debe y haber.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '8. Asociar los talonarios habilitados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '9. Seleccionar los módulos donde estará disponible.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '10. Guardar la configuración.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 5. Campos y secciones del formulario' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Descripción' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite indicar el nombre del tipo de comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Campo obligatorio.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Empresa' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar la empresa a la que se vincula el tipo de comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Abreviatura' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite ingresar una abreviatura o código corto que identifique el tipo de comprobante en listados o reportes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Campo obligatorio.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Modelo de asiento contable' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar el modelo de asiento contable que se aplicará automáticamente al generar el comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Cuenta contable debe' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar la cuenta contable que se utilizará en el debe al registrar el comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Cuenta contable haber' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar la cuenta contable que se utilizará en el haber al registrar el comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Talonarios' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite asociar los talonarios habilitados para emitir este tipo de comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Cada talonario puede tener su propia numeración y configuración.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Módulos' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar los módulos del sistema en los que estará disponible el comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Ejemplos: ventas, compras, stock, funeraria.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 6. Resultado esperado' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Al finalizar la carga, el tipo de comprobante queda disponible para ser utilizado en los procesos del sistema correspondientes, de acuerdo con su configuración y tipificación.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 7. Errores comunes y validaciones' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No completar la descripción del tipo de comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No ingresar una abreviatura.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Asociar el comprobante a un módulo incorrecto.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No configurar talonarios cuando el comprobante requiere emisión.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Seleccionar cuentas contables incorrectas o incompletas.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Intentar utilizar un tipo de comprobante en un proceso que no corresponde a su tipificación.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 8. Recomendaciones / buenas prácticas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Usar descripciones claras y fáciles de identificar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Definir abreviaturas cortas y consistentes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Verificar que los talonarios asociados tengan la numeración correcta.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Revisar las cuentas contables antes de habilitar el comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Asociar el tipo de comprobante solo a los módulos donde realmente debe utilizarse.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Mantener una nomenclatura uniforme para facilitar la búsqueda en listados y reportes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 9. Palabras clave' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Tipos de comprobantes, ABM comprobantes, facturas, notas de crédito, notas de débito, pago a proveedores, cobro a clientes, talonarios, cuentas contables, modelo de asiento, módulos del sistema.',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 246, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 8 AND NRO_VERSION = 1;

-- CONTENIDO original (JSON Editor.js) del articulo 9, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1779225591765,"blocks":[{"id":"R0oAgnwrnQ","type":"header","data":{"text":"1. ¿Para qué sirve este formulario?","level":2}},{"id":"_ai0qI1wLl","type":"paragraph","data":{"text":"Este formulario permite configurar y consultar qué usuarios pueden realizar determinadas etapas del circuito de compras en cada sucursal de la empresa."}},{"id":"5C57CSdxbK","type":"paragraph","data":{"text":"Los procesos contemplados pueden incluir:"}},{"id":"z0xgDM0jZ1","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Nota de pedido\n","meta":{},"items":[]},{"content":"Orden de compra\n","meta":{},"items":[]},{"content":"Remisión de orden de compra\n","meta":{},"items":[]},{"content":"Recepción de mercadería\n","meta":{},"items":[]},{"content":"Factura de proveedores\n","meta":{},"items":[]}]}},{"id":"iawLidVlZP","type":"paragraph","data":{"text":"También permite definir rangos de importes para limitar qué comprobantes puede autorizar cada usuario."}},{"id":"IKJxVMBlGt","type":"header","data":{"text":"2. ¿Cuándo usarlo?","level":2}},{"id":"LzTrmzOoVH","type":"paragraph","data":{"text":"Usá este formulario cuando necesites:"}},{"id":"SqnZ8cKm9h","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Asignar permisos de compra a usuarios por sucursal.\n","meta":{},"items":[]},{"content":"Consultar qué usuarios pueden realizar ciertos procesos.\n","meta":{},"items":[]},{"content":"Definir autorizadores según el monto del comprobante.\n","meta":{},"items":[]},{"content":"Revisar permisos existentes por usuario, sucursal o proceso.\n","meta":{},"items":[]}]}},{"id":"GVx2FYbfZ6","type":"header","data":{"text":"3. Configuraciones necesarias previas","level":2}},{"id":"Oz1HIlsDH-","type":"paragraph","data":{"text":"Antes de utilizar este formulario, deben existir previamente:"}},{"id":"OS8QvInfuC","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Usuarios cargados en el sistema.\n","meta":{},"items":[]},{"content":"Sucursales registradas.\n","meta":{},"items":[]},{"content":"Procesos configurados.\n","meta":{},"items":[]}]}},{"id":"cPGrsXYxmy","type":"paragraph","data":{"text":"Desde el formulario se puede acceder a las pantallas correspondientes para consultar o crear estos datos:"}},{"id":"J69WFMhMKi","type":"header","data":{"text":"4. Flujo general del proceso","level":2}},{"id":"4DfuiqUxKk","type":"list","data":{"style":"ordered","meta":{},"items":[{"content":"Seleccionar un usuario.\n","meta":{},"items":[]},{"content":"Seleccionar una o más sucursales.\n","meta":{},"items":[]},{"content":"Seleccionar uno o más procesos.\n","meta":{},"items":[]},{"content":"Indicar, si corresponde, los importes desde y hasta para limitar la autorización.\n","meta":{},"items":[]},{"content":"Presionar Guardar para confirmar los cambios.\n","meta":{},"items":[]}]}},{"id":"XCKhZ1ojI2","type":"paragraph","data":{"text":"Para consultar permisos existentes, se pueden usar los filtros de Usuario, Sucursal y Proceso, y luego presionar el botón Aplicar."}},{"id":"_A36rMUO1I","type":"header","data":{"text":"5. Campos y secciones del formulario","level":2}},{"id":"bS6CJt8O1H","type":"header","data":{"text":"Filtro Usuario","level":3}},{"id":"CKbVmK9GEw","type":"paragraph","data":{"text":"Permite seleccionar un usuario y consultar los permisos asociados."}},{"id":"CKgGbs8ZL0","type":"paragraph","data":{"text":"Luego de seleccionar el usuario, se debe presionar el botón Aplicar para que el sistema muestre en las grillas inferiores los permisos correspondientes."}},{"id":"SAu5QJLLeQ","type":"paragraph","data":{"text":"Este filtro puede combinarse con los filtros de Sucursal y Proceso."}},{"id":"LYsogEFKdm","type":"header","data":{"text":"Filtro Sucursal","level":3}},{"id":"MHKNGb2AA9","type":"paragraph","data":{"text":"Permite seleccionar una sucursal y consultar qué usuarios tienen permisos sobre procesos asociados a esa sucursal."}},{"id":"bkVyeEx64S","type":"paragraph","data":{"text":"Luego de seleccionar la sucursal, se debe presionar Aplicar."}},{"id":"CuEqhxMHvd","type":"paragraph","data":{"text":"Este filtro puede combinarse con los filtros de Usuario y Proceso."}},{"id":"zOJKcISjWK","type":"header","data":{"text":"Filtro Proceso","level":3}},{"id":"Znv6_lNPPy","type":"paragraph","data":{"text":"Permite seleccionar un proceso y consultar qué usuarios tienen permisos sobre ese proceso."}},{"id":"0d4IZZkdt0","type":"paragraph","data":{"text":"Luego de seleccionar el proceso, se debe presionar Aplicar."}},{"id":"wrVlzmEJQg","type":"paragraph","data":{"text":"Este filtro puede combinarse con los filtros de Usuario y Sucursal."}},{"id":"bqB9yHv8ns","type":"header","data":{"text":"Búsqueda en grilla de usuarios","level":3}},{"id":"bMz5g9FZCO","type":"paragraph","data":{"text":"Permite ingresar texto para filtrar la grilla de usuarios según los datos ingresados."}},{"id":"MDzAKfWPni","type":"header","data":{"text":"Búsqueda en grilla de sucursales","level":3}},{"id":"b6fS9HlYfg","type":"paragraph","data":{"text":"Permite ingresar texto para filtrar la grilla de sucursales según los datos ingresados."}},{"id":"SVOXPmWDYR","type":"header","data":{"text":"Búsqueda en grilla de procesos","level":3}},{"id":"Udz_UKbqI0","type":"paragraph","data":{"text":"Permite ingresar texto para filtrar la grilla de procesos según los datos ingresados."}},{"id":"S5wf8_aQHU","type":"header","data":{"text":"Grilla de usuarios","level":3}},{"id":"2yvfhPPqxD","type":"paragraph","data":{"text":"Permite seleccionar el usuario al que se le configurarán los permisos."}},{"id":"5jMx8-zZpN","type":"paragraph","data":{"text":"El usuario seleccionado podrá ser asociado a determinadas sucursales y procesos."}},{"id":"nv75qQEt8T","type":"header","data":{"text":"Grilla de sucursales","level":3}},{"id":"7a8_M1br4w","type":"paragraph","data":{"text":"Permite seleccionar una o más sucursales sobre las cuales el usuario tendrá permisos para realizar los procesos seleccionados."}},{"id":"zMQo8Szmp0","type":"header","data":{"text":"Grilla de procesos","level":3}},{"id":"Vy1zu39uBI","type":"paragraph","data":{"text":"Permite seleccionar los procesos que el usuario podrá realizar."}},{"id":"88PLC0w_A5","type":"paragraph","data":{"text":"En esta sección también se deben informar los montos Desde y Hasta, cuando corresponda, para limitar los importes de los comprobantes que el usuario puede autorizar."}},{"id":"ubgcR9pqsi","type":"paragraph","data":{"text":"Esto permite que un mismo proceso tenga distintos autorizadores según el monto del comprobante."}},{"id":"AxF00BalQO","type":"header","data":{"text":"Botón Aplicar","level":3}},{"id":"_lTVuy8xf-","type":"paragraph","data":{"text":"Ejecuta la consulta según los filtros seleccionados y actualiza la información mostrada en las grillas inferiores."}},{"id":"-vDP0I9FyR","type":"header","data":{"text":"Botón Guardar","level":3}},{"id":"VXRhYmvjAE","type":"paragraph","data":{"text":"Confirma y guarda los cambios realizados en la configuración de permisos."}},{"id":"kefPRPqgAm","type":"header","data":{"text":"6. Resultado esperado","level":2}},{"id":"GF9cNKBk4H","type":"paragraph","data":{"text":"Al guardar la configuración, el usuario seleccionado queda habilitado para realizar los procesos elegidos en las sucursales indicadas, respetando los rangos de importes definidos."}},{"id":"bb5JyiwPru","type":"header","data":{"text":"7. Errores comunes y validaciones","level":2}},{"id":"MI82NUr7Zd","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"No seleccionar un usuario antes de configurar permisos.\n","meta":{},"items":[]},{"content":"No seleccionar sucursales.\n","meta":{},"items":[]},{"content":"No seleccionar procesos.\n","meta":{},"items":[]},{"content":"No presionar Aplicar luego de elegir filtros de consulta.\n","meta":{},"items":[]},{"content":"Cargar rangos de importes incorrectos o incompletos. Pendiente de confirmar.\n","meta":{},"items":[]},{"content":"Intentar asignar permisos sobre usuarios, sucursales o procesos no existentes.\n","meta":{},"items":[]}]}},{"id":"pjM5Nm5Nm6","type":"header","data":{"text":"8. Recomendaciones / buenas prácticas","level":2}},{"id":"JfCz6in4pG","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Verificar previamente que el usuario, la sucursal y el proceso existan.\n","meta":{},"items":[]},{"content":"Usar los filtros para consultar permisos antes de realizar modificaciones.\n","meta":{},"items":[]},{"content":"Definir rangos de importes claros cuando existan distintos niveles de autorización.\n","meta":{},"items":[]},{"content":"Revisar periódicamente los permisos asignados para mantener actualizado el circuito de compras.\n","meta":{},"items":[]},{"content":"Evitar asignar permisos innecesarios a usuarios que no participen del proceso.\n","meta":{},"items":[]}]}},{"id":"Ww8tqdkJA-","type":"header","data":{"text":"9. Ayuda en video","level":2}},{"id":"3C5d3NvTSa","type":"paragraph","data":{"text":"Video pendiente de disponibilidad."}},{"id":"_W3dkXMU39","type":"header","data":{"text":"10. Palabras clave","level":2}},{"id":"eSfSuSnKVX","type":"paragraph","data":{"text":"permisos de compras, usuarios por sucursal, circuito de compras, autorización de compras, nota de pedido, orden de compra, recepción de mercadería, factura de proveedores, procesos, sucursales, montos de autorización."}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (9, 2,
     '## 1. ¿Para qué sirve este formulario?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este formulario permite configurar y consultar qué usuarios pueden realizar determinadas etapas del circuito de compras en cada sucursal de la empresa.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Los procesos contemplados pueden incluir:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Nota de pedido' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Orden de compra' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Remisión de orden de compra' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Recepción de mercadería' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Factura de proveedores' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'También permite definir rangos de importes para limitar qué comprobantes puede autorizar cada usuario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 2. ¿Cuándo usarlo?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Usá este formulario cuando necesites:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Asignar permisos de compra a usuarios por sucursal.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Consultar qué usuarios pueden realizar ciertos procesos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Definir autorizadores según el monto del comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Revisar permisos existentes por usuario, sucursal o proceso.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 3. Configuraciones necesarias previas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Antes de utilizar este formulario, deben existir previamente:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Usuarios cargados en el sistema.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Sucursales registradas.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Procesos configurados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Desde el formulario se puede acceder a las pantallas correspondientes para consultar o crear estos datos:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 4. Flujo general del proceso' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '1. Seleccionar un usuario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '2. Seleccionar una o más sucursales.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '3. Seleccionar uno o más procesos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '4. Indicar, si corresponde, los importes desde y hasta para limitar la autorización.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '5. Presionar Guardar para confirmar los cambios.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Para consultar permisos existentes, se pueden usar los filtros de Usuario, Sucursal y Proceso, y luego presionar el botón Aplicar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 5. Campos y secciones del formulario' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Filtro Usuario' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar un usuario y consultar los permisos asociados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Luego de seleccionar el usuario, se debe presionar el botón Aplicar para que el sistema muestre en las grillas inferiores los permisos correspondientes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este filtro puede combinarse con los filtros de Sucursal y Proceso.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Filtro Sucursal' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar una sucursal y consultar qué usuarios tienen permisos sobre procesos asociados a esa sucursal.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Luego de seleccionar la sucursal, se debe presionar Aplicar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este filtro puede combinarse con los filtros de Usuario y Proceso.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Filtro Proceso' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar un proceso y consultar qué usuarios tienen permisos sobre ese proceso.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Luego de seleccionar el proceso, se debe presionar Aplicar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este filtro puede combinarse con los filtros de Usuario y Sucursal.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Búsqueda en grilla de usuarios' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite ingresar texto para filtrar la grilla de usuarios según los datos ingresados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Búsqueda en grilla de sucursales' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite ingresar texto para filtrar la grilla de sucursales según los datos ingresados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Búsqueda en grilla de procesos' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite ingresar texto para filtrar la grilla de procesos según los datos ingresados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Grilla de usuarios' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar el usuario al que se le configurarán los permisos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'El usuario seleccionado podrá ser asociado a determinadas sucursales y procesos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Grilla de sucursales' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar una o más sucursales sobre las cuales el usuario tendrá permisos para realizar los procesos seleccionados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Grilla de procesos' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar los procesos que el usuario podrá realizar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'En esta sección también se deben informar los montos Desde y Hasta, cuando corresponda, para limitar los importes de los comprobantes que el usuario puede autorizar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Esto permite que un mismo proceso tenga distintos autorizadores según el monto del comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Botón Aplicar' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Ejecuta la consulta según los filtros seleccionados y actualiza la información mostrada en las grillas inferiores.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Botón Guardar' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Confirma y guarda los cambios realizados en la configuración de permisos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 6. Resultado esperado' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Al guardar la configuración, el usuario seleccionado queda habilitado para realizar los procesos elegidos en las sucursales indicadas, respetando los rangos de importes definidos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 7. Errores comunes y validaciones' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No seleccionar un usuario antes de configurar permisos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No seleccionar sucursales.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No seleccionar procesos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No presionar Aplicar luego de elegir filtros de consulta.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Cargar rangos de importes incorrectos o incompletos. Pendiente de confirmar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Intentar asignar permisos sobre usuarios, sucursales o procesos no existentes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 8. Recomendaciones / buenas prácticas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Verificar previamente que el usuario, la sucursal y el proceso existan.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Usar los filtros para consultar permisos antes de realizar modificaciones.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Definir rangos de importes claros cuando existan distintos niveles de autorización.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Revisar periódicamente los permisos asignados para mantener actualizado el circuito de compras.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Evitar asignar permisos innecesarios a usuarios que no participen del proceso.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 9. Ayuda en video' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Video pendiente de disponibilidad.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 10. Palabras clave' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'permisos de compras, usuarios por sucursal, circuito de compras, autorización de compras, nota de pedido, orden de compra, recepción de mercadería, factura de proveedores, procesos, sucursales, montos de autorización.',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 246, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 9 AND NRO_VERSION = 1;

-- CONTENIDO original (JSON Editor.js) del articulo 10, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1779225752742,"blocks":[{"id":"Y7-XauYoTl","type":"header","data":{"text":"1. ¿Para qué sirve este formulario?","level":2}},{"id":"Y7Te4KYvrx","type":"paragraph","data":{"text":"Este formulario permite configurar y consultar qué usuarios pueden realizar las etapas de autorización del circuito de compras en cada sucursal de la empresa."}},{"id":"imP3sgFsSG","type":"paragraph","data":{"text":"Los procesos de autorización contemplados pueden incluir:"}},{"id":"kKO_uDXRdP","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Autorización de notas de pedido\n","meta":{},"items":[]},{"content":"Autorización de órdenes de compra\n","meta":{},"items":[]},{"content":"Autorización gerencial de órdenes de compra\n","meta":{},"items":[]}]}},{"id":"6VC4zYmEVQ","type":"paragraph","data":{"text":"También permite definir límites de importes para controlar qué comprobantes puede autorizar cada usuario."}},{"id":"dgyEfqZcgB","type":"header","data":{"text":"2. ¿Cuándo usarlo?","level":2}},{"id":"cdYZchcZ2b","type":"paragraph","data":{"text":"Usá este formulario cuando necesites:"}},{"id":"rhpkRg2Slo","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Asignar autorizadores para el circuito de compras.\n","meta":{},"items":[]},{"content":"Configurar permisos de autorización por sucursal.\n","meta":{},"items":[]},{"content":"Definir distintos niveles de autorización según el importe del comprobante.\n","meta":{},"items":[]},{"content":"Consultar qué usuarios pueden autorizar determinados procesos.\n","meta":{},"items":[]},{"content":"Revisar permisos de autorización existentes.\n","meta":{},"items":[]}]}},{"id":"4oQH-FS1wd","type":"header","data":{"text":"3. Configuraciones necesarias previas","level":2}},{"id":"C3x1iDqaPo","type":"paragraph","data":{"text":"Antes de utilizar este formulario, deben existir previamente:"}},{"id":"Lk_LWv5eeL","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Usuarios cargados en el sistema.\n","meta":{},"items":[]},{"content":"Sucursales registradas.\n","meta":{},"items":[]},{"content":"Procesos de autorización configurados.\n","meta":{},"items":[]}]}},{"id":"4Wqd9fd4gC","type":"paragraph","data":{"text":"Desde este formulario se puede acceder a las pantallas relacionadas para consultar o crear información:"}},{"id":"-TnMmlwd_A","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Usuarios: /abm/usuarios?MODULO=MOD_CENTRA\n","meta":{},"items":[]},{"content":"Sucursales: /abm/sucursales\n","meta":{},"items":[]},{"content":"Procesos: /abm/procesos_modelos\n","meta":{},"items":[]}]}},{"id":"87xh_J9_iC","type":"header","data":{"text":"4. Flujo general del proceso","level":2}},{"id":"DugpOtsvx7","type":"list","data":{"style":"ordered","meta":{},"items":[{"content":"Seleccionar un usuario.\n","meta":{},"items":[]},{"content":"Seleccionar una o más sucursales.\n","meta":{},"items":[]},{"content":"Seleccionar uno o más procesos de autorización.\n","meta":{},"items":[]},{"content":"Definir, si corresponde, los montos desde y hasta para limitar autorizaciones.\n","meta":{},"items":[]},{"content":"Presionar el botón Guardar para confirmar los cambios.\n","meta":{},"items":[]}]}},{"id":"wCq5c5OfAN","type":"paragraph","data":{"text":"Para consultar configuraciones existentes, se pueden utilizar los filtros de Usuario, Sucursal y Proceso y luego presionar el botón Aplicar."}},{"id":"3ktW2JyLBY","type":"header","data":{"text":"5. Campos y secciones del formulario","level":2}},{"id":"Z7pdzbzIPb","type":"header","data":{"text":"Filtro Usuario","level":3}},{"id":"6En_ls8xId","type":"paragraph","data":{"text":"Permite seleccionar un usuario y consultar los permisos de autorización asociados."}},{"id":"i3uCLzQORn","type":"paragraph","data":{"text":"Luego de seleccionar el usuario, se debe presionar el botón Aplicar para visualizar los permisos en las grillas inferiores."}},{"id":"x9TMpleWTT","type":"paragraph","data":{"text":"Este filtro puede combinarse con los filtros de Sucursal y Proceso."}},{"id":"1IpQahw7_v","type":"header","data":{"text":"Filtro Sucursal","level":3}},{"id":"HjAPYw7R30","type":"paragraph","data":{"text":"Permite seleccionar una sucursal y consultar qué usuarios tienen permisos sobre procesos de autorización asociados a esa sucursal."}},{"id":"GTu0ONOcte","type":"paragraph","data":{"text":"Luego de seleccionar la sucursal, se debe presionar Aplicar."}},{"id":"Xb8FvV8uWB","type":"paragraph","data":{"text":"Este filtro puede combinarse con los filtros de Usuario y Proceso."}},{"id":"RoTxRbCSy4","type":"header","data":{"text":"Filtro Proceso","level":3}},{"id":"DiIE6rE_BS","type":"paragraph","data":{"text":"Permite seleccionar un proceso de autorización y consultar qué usuarios tienen permisos asociados."}},{"id":"k5y9aVAZX9","type":"paragraph","data":{"text":"Luego de seleccionar el proceso, se debe presionar Aplicar."}},{"id":"D9SdRn6-Z8","type":"paragraph","data":{"text":"Este filtro puede combinarse con los filtros de Usuario y Sucursal."}},{"id":"7AxgzOr-sB","type":"header","data":{"text":"Búsqueda en grilla de usuarios","level":3}},{"id":"EuTu9ZG8Nw","type":"paragraph","data":{"text":"Permite ingresar texto para filtrar la grilla de usuarios según los datos ingresados."}},{"id":"GpCadJU5wd","type":"header","data":{"text":"Búsqueda en grilla de sucursales","level":3}},{"id":"wpjh3JK7nD","type":"paragraph","data":{"text":"Permite ingresar texto para filtrar la grilla de sucursales según los datos ingresados."}},{"id":"D5Twl8ueiB","type":"header","data":{"text":"Búsqueda en grilla de procesos","level":3}},{"id":"AlLUwgE50U","type":"paragraph","data":{"text":"Permite ingresar texto para filtrar la grilla de procesos según los datos ingresados."}},{"id":"LlxvUfPXJT","type":"header","data":{"text":"Grilla de usuarios","level":3}},{"id":"EQjk1Ok0b8","type":"paragraph","data":{"text":"Permite seleccionar el usuario al que se le configurarán permisos de autorización."}},{"id":"SdvqXW1HC5","type":"paragraph","data":{"text":"El usuario seleccionado podrá asociarse a determinadas sucursales y procesos."}},{"id":"6K5mzpjj0v","type":"header","data":{"text":"Grilla de sucursales","level":3}},{"id":"WPfFaTmckH","type":"paragraph","data":{"text":"Permite seleccionar una o más sucursales sobre las cuales el usuario tendrá permisos para realizar autorizaciones."}},{"id":"bZLyT2n6T6","type":"header","data":{"text":"Grilla de procesos","level":3}},{"id":"upgW-ABXDJ","type":"paragraph","data":{"text":"Permite seleccionar los procesos de autorización que el usuario podrá realizar."}},{"id":"feFMlP-nBK","type":"paragraph","data":{"text":"En esta sección también se deben indicar los montos Desde y Hasta para limitar los importes de los comprobantes autorizables."}},{"id":"ohRGvAwBvz","type":"paragraph","data":{"text":"Esto permite definir distintos autorizadores para un mismo proceso dependiendo del monto del comprobante."}},{"id":"OYCXzUkDw2","type":"header","data":{"text":"Botón Aplicar","level":3}},{"id":"0RlJ9A5wpe","type":"paragraph","data":{"text":"Ejecuta la consulta según los filtros seleccionados y actualiza la información mostrada en las grillas inferiores."}},{"id":"_mKiSydXNh","type":"header","data":{"text":"Botón Guardar","level":3}},{"id":"rRIvBjEYPY","type":"paragraph","data":{"text":"Confirma y guarda los cambios realizados en la configuración de permisos."}},{"id":"8YGV_AIliQ","type":"header","data":{"text":"6. Resultado esperado","level":2}},{"id":"hTKLSphp2j","type":"paragraph","data":{"text":"Al guardar la configuración, el usuario seleccionado quedará habilitado para realizar las autorizaciones definidas sobre las sucursales y procesos seleccionados, respetando los límites de importes configurados."}},{"id":"keoIpL1UYP","type":"header","data":{"text":"7. Errores comunes y validaciones","level":2}},{"id":"ZcTVLtIUhl","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"No seleccionar un usuario antes de configurar permisos.\n","meta":{},"items":[]},{"content":"No seleccionar sucursales.\n","meta":{},"items":[]},{"content":"No seleccionar procesos de autorización.\n","meta":{},"items":[]},{"content":"No presionar Aplicar luego de utilizar filtros.\n","meta":{},"items":[]},{"content":"Definir rangos de importes incorrectos o inconsistentes.\n","meta":{},"items":[]},{"content":"Intentar configurar permisos sobre registros inexistentes.\n","meta":{},"items":[]}]}},{"id":"AjKPGFShSF","type":"header","data":{"text":"8. Recomendaciones / buenas prácticas","level":2}},{"id":"81xcv87EaA","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Verificar previamente que existan los usuarios, sucursales y procesos necesarios.\n","meta":{},"items":[]},{"content":"Utilizar filtros para revisar configuraciones existentes antes de realizar cambios.\n","meta":{},"items":[]},{"content":"Definir límites de importes claros para mantener un esquema de autorizaciones ordenado.\n","meta":{},"items":[]},{"content":"Revisar periódicamente los permisos asignados.\n","meta":{},"items":[]},{"content":"Evitar otorgar autorizaciones innecesarias o excesivas.\n","meta":{},"items":[]}]}},{"id":"WOkLmr9qcR","type":"header","data":{"text":"9. Ayuda en video","level":2}},{"id":"slC3zwPOI4","type":"paragraph","data":{"text":"Video pendiente de disponibilidad."}},{"id":"LYGRZQqJ_6","type":"header","data":{"text":"10. Palabras clave","level":2}},{"id":"xQm3pajNz0","type":"paragraph","data":{"text":"autorización de compras, autorizadores, permisos de autorización, circuito de compras, autorización de notas de pedido, autorización de órdenes de compra, autorización gerencial, usuarios por sucursal, límites de autorización, procesos de autorización."}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (10, 2,
     '## 1. ¿Para qué sirve este formulario?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este formulario permite configurar y consultar qué usuarios pueden realizar las etapas de autorización del circuito de compras en cada sucursal de la empresa.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Los procesos de autorización contemplados pueden incluir:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Autorización de notas de pedido' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Autorización de órdenes de compra' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Autorización gerencial de órdenes de compra' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'También permite definir límites de importes para controlar qué comprobantes puede autorizar cada usuario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 2. ¿Cuándo usarlo?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Usá este formulario cuando necesites:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Asignar autorizadores para el circuito de compras.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Configurar permisos de autorización por sucursal.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Definir distintos niveles de autorización según el importe del comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Consultar qué usuarios pueden autorizar determinados procesos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Revisar permisos de autorización existentes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 3. Configuraciones necesarias previas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Antes de utilizar este formulario, deben existir previamente:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Usuarios cargados en el sistema.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Sucursales registradas.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Procesos de autorización configurados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Desde este formulario se puede acceder a las pantallas relacionadas para consultar o crear información:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Usuarios: /abm/usuarios?MODULO=MOD\_CENTRA' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Sucursales: /abm/sucursales' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Procesos: /abm/procesos\_modelos' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 4. Flujo general del proceso' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '1. Seleccionar un usuario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '2. Seleccionar una o más sucursales.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '3. Seleccionar uno o más procesos de autorización.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '4. Definir, si corresponde, los montos desde y hasta para limitar autorizaciones.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '5. Presionar el botón Guardar para confirmar los cambios.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Para consultar configuraciones existentes, se pueden utilizar los filtros de Usuario, Sucursal y Proceso y luego presionar el botón Aplicar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 5. Campos y secciones del formulario' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Filtro Usuario' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar un usuario y consultar los permisos de autorización asociados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Luego de seleccionar el usuario, se debe presionar el botón Aplicar para visualizar los permisos en las grillas inferiores.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este filtro puede combinarse con los filtros de Sucursal y Proceso.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Filtro Sucursal' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar una sucursal y consultar qué usuarios tienen permisos sobre procesos de autorización asociados a esa sucursal.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Luego de seleccionar la sucursal, se debe presionar Aplicar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este filtro puede combinarse con los filtros de Usuario y Proceso.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Filtro Proceso' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar un proceso de autorización y consultar qué usuarios tienen permisos asociados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Luego de seleccionar el proceso, se debe presionar Aplicar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este filtro puede combinarse con los filtros de Usuario y Sucursal.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Búsqueda en grilla de usuarios' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite ingresar texto para filtrar la grilla de usuarios según los datos ingresados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Búsqueda en grilla de sucursales' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite ingresar texto para filtrar la grilla de sucursales según los datos ingresados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Búsqueda en grilla de procesos' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite ingresar texto para filtrar la grilla de procesos según los datos ingresados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Grilla de usuarios' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar el usuario al que se le configurarán permisos de autorización.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'El usuario seleccionado podrá asociarse a determinadas sucursales y procesos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Grilla de sucursales' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar una o más sucursales sobre las cuales el usuario tendrá permisos para realizar autorizaciones.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Grilla de procesos' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar los procesos de autorización que el usuario podrá realizar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'En esta sección también se deben indicar los montos Desde y Hasta para limitar los importes de los comprobantes autorizables.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Esto permite definir distintos autorizadores para un mismo proceso dependiendo del monto del comprobante.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Botón Aplicar' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Ejecuta la consulta según los filtros seleccionados y actualiza la información mostrada en las grillas inferiores.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Botón Guardar' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Confirma y guarda los cambios realizados en la configuración de permisos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 6. Resultado esperado' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Al guardar la configuración, el usuario seleccionado quedará habilitado para realizar las autorizaciones definidas sobre las sucursales y procesos seleccionados, respetando los límites de importes configurados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 7. Errores comunes y validaciones' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No seleccionar un usuario antes de configurar permisos.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No seleccionar sucursales.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No seleccionar procesos de autorización.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No presionar Aplicar luego de utilizar filtros.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Definir rangos de importes incorrectos o inconsistentes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Intentar configurar permisos sobre registros inexistentes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 8. Recomendaciones / buenas prácticas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Verificar previamente que existan los usuarios, sucursales y procesos necesarios.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Utilizar filtros para revisar configuraciones existentes antes de realizar cambios.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Definir límites de importes claros para mantener un esquema de autorizaciones ordenado.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Revisar periódicamente los permisos asignados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Evitar otorgar autorizaciones innecesarias o excesivas.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 9. Ayuda en video' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Video pendiente de disponibilidad.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 10. Palabras clave' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'autorización de compras, autorizadores, permisos de autorización, circuito de compras, autorización de notas de pedido, autorización de órdenes de compra, autorización gerencial, usuarios por sucursal, límites de autorización, procesos de autorización.',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 246, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 10 AND NRO_VERSION = 1;

-- CONTENIDO original (JSON Editor.js) del articulo 11, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1779225987362,"blocks":[{"id":"W_5Xz9Uiwg","type":"header","data":{"text":"1. ¿Para qué sirve este formulario?","level":2}},{"id":"PDoqbuhorb","type":"paragraph","data":{"text":"Este formulario permite crear y configurar perfiles de facturación de compras."}},{"id":"r--GuqoHWq","type":"paragraph","data":{"text":"Los perfiles se utilizan en los distintos formularios del circuito de compras desde donde se generan comprobantes, por ejemplo:"}},{"id":"9vLgUMyvZP","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Notas de pedido\n","meta":{},"items":[]},{"content":"Órdenes de compra\n","meta":{},"items":[]},{"content":"Facturas de proveedores\n","meta":{},"items":[]}]}},{"id":"VR7dQVfg-z","type":"paragraph","data":{"text":"La función principal del perfil es limitar y controlar cuáles son los datos disponibles para seleccionar en el encabezado de los comprobantes al momento de su generación."}},{"id":"gqn92aa4uG","type":"paragraph","data":{"text":"Los datos habilitados serán únicamente aquellos asociados al perfil configurado."}},{"id":"o_FIV_5WE3","type":"paragraph","data":{"text":"Además, el perfil define qué usuarios podrán utilizarlo."}},{"id":"1v-Z3HUEQ6","type":"header","data":{"text":"2. ¿Cuándo usarlo?","level":2}},{"id":"yrTqU48iAn","type":"paragraph","data":{"text":"Usá este formulario cuando necesites:"}},{"id":"ZIe1rFE7Km","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Restringir opciones disponibles en comprobantes de compras.\n","meta":{},"items":[]},{"content":"Configurar perfiles específicos según áreas, sucursales o usuarios.\n","meta":{},"items":[]},{"content":"Estandarizar parámetros de carga de comprobantes.\n","meta":{},"items":[]},{"content":"Definir qué usuarios pueden operar con determinados perfiles de facturación.\n","meta":{},"items":[]},{"content":"Controlar qué datos pueden utilizarse en procesos de compras.\n","meta":{},"items":[]}]}},{"id":"1FEsIvQUnH","type":"header","data":{"text":"3. Configuraciones necesarias previas","level":2}},{"id":"KchR-ViKgi","type":"paragraph","data":{"text":"Antes de configurar un perfil, deben existir previamente los elementos que se asociarán al mismo:"}},{"id":"xS-0T4Sv_1","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Asientos modelo\n","meta":{},"items":[]},{"content":"Centros de costo\n","meta":{},"items":[]},{"content":"Condiciones de compra\n","meta":{},"items":[]},{"content":"Depósitos\n","meta":{},"items":[]},{"content":"Monedas\n","meta":{},"items":[]},{"content":"Reglas de apropiación\n","meta":{},"items":[]},{"content":"Sucursales\n","meta":{},"items":[]},{"content":"Tipos de comprobantes\n","meta":{},"items":[]},{"content":"Usuarios\n","meta":{},"items":[]}]}},{"id":"mES3yESR0J","type":"warning","data":{"title":"Importante","message":"Para poder asignar tipos de comprobantes al perfil, el usuario que realiza la configuración debe tener previamente asignados esos tipos de comprobantes."}},{"id":"6ZvwiIdFss","type":"header","data":{"text":"4. Flujo general del proceso","level":2}},{"id":"aQv-XTHQWo","type":"list","data":{"style":"ordered","meta":{},"items":[{"content":"Ingresar el nombre o descripción del perfil.\n","meta":{},"items":[]},{"content":"Asociar los datos que estarán habilitados para el perfil:\nAsientos modelo\nCentros de costo\nCondiciones de compra\nDepósitos\nMonedas\nReglas de apropiación\nSucursales\nTipos de comprobantes\n\n","meta":{},"items":[]},{"content":"Asociar los usuarios que podrán utilizar el perfil.\n","meta":{},"items":[]},{"content":"Guardar la configuración.\n","meta":{},"items":[]}]}},{"id":"FMYKtSbcmg","type":"paragraph","data":{"text":"Una vez creado, el perfil podrá utilizarse en los formularios del circuito de compras."}},{"id":"yYbHQhDWyP","type":"header","data":{"text":"5. Campos y secciones del formulario","level":2}},{"id":"pIxmw1O8mk","type":"header","data":{"text":"Nombre / Descripción del perfil","level":3}},{"id":"-FvPNeJ6iS","type":"paragraph","data":{"text":"Permite ingresar el nombre identificatorio del Perfil de Facturación de Compras."}},{"id":"nNJ3mOYp_r","type":"paragraph","data":{"text":"Se recomienda utilizar nombres descriptivos y fáciles de identificar."}},{"id":"1VwtW-8oNK","type":"header","data":{"text":"Asientos modelo","level":3}},{"id":"G6FvPy0DRG","type":"paragraph","data":{"text":"Permite agregar uno o más asientos modelo que estarán habilitados para utilizar con este perfil."}},{"id":"x8QLXWn58_","type":"paragraph","data":{"text":"Solo podrán seleccionarse estos asientos desde los comprobantes que utilicen el perfil configurado."}},{"id":"5abSKQrOsM","type":"header","data":{"text":"Centros de costo","level":3}},{"id":"g3H7thhTl4","type":"paragraph","data":{"text":"Permite asociar los centros de costo habilitados para el perfil."}},{"id":"_TVixhLnvj","type":"header","data":{"text":"Condiciones de compra","level":3}},{"id":"d7Yu7SoneE","type":"paragraph","data":{"text":"Permite definir qué condiciones de compra estarán disponibles al utilizar este perfil."}},{"id":"ucpkHQs0JD","type":"header","data":{"text":"Depósitos","level":3}},{"id":"GXhY6CiSR_","type":"paragraph","data":{"text":"Permite asociar los depósitos habilitados para el perfil."}},{"id":"vOXRPoOy94","type":"header","data":{"text":"Monedas","level":3}},{"id":"s-3Y4OtRMH","type":"paragraph","data":{"text":"Permite configurar las monedas disponibles para operar con el perfil."}},{"id":"4gpo3hiMNI","type":"header","data":{"text":"Reglas de apropiación","level":3}},{"id":"n6Y36HRzH8","type":"paragraph","data":{"text":"Permite definir las reglas de apropiación habilitadas para este perfil."}},{"id":"49LCuVleod","type":"header","data":{"text":"Sucursales","level":3}},{"id":"CtiFPiIU4l","type":"paragraph","data":{"text":"Permite seleccionar las sucursales habilitadas para operar con el perfil."}},{"id":"41c2GnWlO4","type":"header","data":{"text":"Tipos de comprobantes","level":3}},{"id":"Fu9qzr1Cr3","type":"paragraph","data":{"text":"Permite asociar los tipos de comprobantes disponibles para el perfil."}},{"id":"qwW95mCo9r","type":"paragraph","data":{"text":"Importante:"}},{"id":"7owIhTO_j_","type":"paragraph","data":{"text":"El usuario que realiza la configuración debe tener asignados previamente esos tipos de comprobantes para poder agregarlos al perfil."}},{"id":"9eCdUqEAjn","type":"header","data":{"text":"Usuarios habilitados","level":3}},{"id":"Jipx3sxRcU","type":"paragraph","data":{"text":"Permite seleccionar los usuarios que podrán utilizar este perfil de facturación de compras."}},{"id":"Fzw7fX2xOE","type":"paragraph","data":{"text":"Solo los usuarios asociados podrán operar utilizando este perfil."}},{"id":"cOqR0Wrx0O","type":"header","data":{"text":"6. Resultado esperado","level":2}},{"id":"gKvAuz3v9X","type":"paragraph","data":{"text":"Al guardar la configuración:"}},{"id":"yscCIbaM-Z","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"El perfil quedará disponible para utilizarse en formularios del circuito de compras.\n","meta":{},"items":[]},{"content":"Los usuarios habilitados podrán operar únicamente con los datos asociados al perfil.\n","meta":{},"items":[]},{"content":"El sistema limitará las opciones visibles según la configuración realizada.\n","meta":{},"items":[]}]}},{"id":"D1TbLCJBQx","type":"header","data":{"text":"7. Errores comunes y validaciones","level":2}},{"id":"Q2YPDl_PYg","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"No ingresar un nombre para el perfil.\n","meta":{},"items":[]},{"content":"Intentar asociar elementos no existentes.\n","meta":{},"items":[]},{"content":"No asignar usuarios al perfil.\n","meta":{},"items":[]},{"content":"Intentar agregar tipos de comprobantes no asignados al usuario configurador.\n","meta":{},"items":[]},{"content":"Configurar perfiles con información incompleta.\n","meta":{},"items":[]},{"content":"Asociar datos incorrectos o no compatibles con el circuito operativo.\n","meta":{},"items":[]}]}},{"id":"Ti7WnDYDWD","type":"header","data":{"text":"8. Recomendaciones / buenas prácticas","level":2}},{"id":"rSiGnXMcgX","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Utilizar nombres claros y representativos para los perfiles.\n","meta":{},"items":[]},{"content":"Crear perfiles diferenciados según sector, sucursal o tipo de operación.\n","meta":{},"items":[]},{"content":"Mantener actualizados los usuarios habilitados.\n","meta":{},"items":[]},{"content":"Revisar periódicamente los tipos de comprobantes asociados.\n","meta":{},"items":[]},{"content":"Configurar únicamente los datos realmente necesarios para cada perfil.\n","meta":{},"items":[]},{"content":"Evitar otorgar acceso excesivo a opciones no utilizadas.\n","meta":{},"items":[]}]}},{"id":"ScyjdzimLK","type":"header","data":{"text":"9. Ayuda en video","level":2}},{"id":"PEOkqCLAQQ","type":"paragraph","data":{"text":"Video pendiente de disponibilidad."}},{"id":"vexiKEXzQZ","type":"header","data":{"text":"10. Palabras clave","level":2}},{"id":"gj1aivdAuc","type":"paragraph","data":{"text":"perfil de facturación, compras, perfiles de compras, comprobantes de compras, tipos de comprobantes, centros de costo, depósitos, monedas, reglas de apropiación, usuarios habilitados, configuración de perfiles, órdenes de compra, facturas de proveedores."}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (11, 2,
     '## 1. ¿Para qué sirve este formulario?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este formulario permite crear y configurar perfiles de facturación de compras.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Los perfiles se utilizan en los distintos formularios del circuito de compras desde donde se generan comprobantes, por ejemplo:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Notas de pedido' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Órdenes de compra' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Facturas de proveedores' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'La función principal del perfil es limitar y controlar cuáles son los datos disponibles para seleccionar en el encabezado de los comprobantes al momento de su generación.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Los datos habilitados serán únicamente aquellos asociados al perfil configurado.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Además, el perfil define qué usuarios podrán utilizarlo.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 2. ¿Cuándo usarlo?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Usá este formulario cuando necesites:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Restringir opciones disponibles en comprobantes de compras.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Configurar perfiles específicos según áreas, sucursales o usuarios.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Estandarizar parámetros de carga de comprobantes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Definir qué usuarios pueden operar con determinados perfiles de facturación.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Controlar qué datos pueden utilizarse en procesos de compras.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 3. Configuraciones necesarias previas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Antes de configurar un perfil, deben existir previamente los elementos que se asociarán al mismo:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Asientos modelo' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Centros de costo' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Condiciones de compra' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Depósitos' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Monedas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Reglas de apropiación' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Sucursales' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Tipos de comprobantes' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Usuarios' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> [!WARNING]' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> **Importante**' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> Para poder asignar tipos de comprobantes al perfil, el usuario que realiza la configuración debe tener previamente asignados esos tipos de comprobantes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 4. Flujo general del proceso' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '1. Ingresar el nombre o descripción del perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '2. Asociar los datos que estarán habilitados para el perfil: Asientos modelo Centros de costo Condiciones de compra Depósitos Monedas Reglas de apropiación Sucursales Tipos de comprobantes' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '3. Asociar los usuarios que podrán utilizar el perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '4. Guardar la configuración.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Una vez creado, el perfil podrá utilizarse en los formularios del circuito de compras.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 5. Campos y secciones del formulario' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Nombre / Descripción del perfil' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite ingresar el nombre identificatorio del Perfil de Facturación de Compras.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Se recomienda utilizar nombres descriptivos y fáciles de identificar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Asientos modelo' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite agregar uno o más asientos modelo que estarán habilitados para utilizar con este perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Solo podrán seleccionarse estos asientos desde los comprobantes que utilicen el perfil configurado.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Centros de costo' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite asociar los centros de costo habilitados para el perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Condiciones de compra' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite definir qué condiciones de compra estarán disponibles al utilizar este perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Depósitos' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite asociar los depósitos habilitados para el perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Monedas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite configurar las monedas disponibles para operar con el perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Reglas de apropiación' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite definir las reglas de apropiación habilitadas para este perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Sucursales' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar las sucursales habilitadas para operar con el perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Tipos de comprobantes' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite asociar los tipos de comprobantes disponibles para el perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Importante:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'El usuario que realiza la configuración debe tener asignados previamente esos tipos de comprobantes para poder agregarlos al perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Usuarios habilitados' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Permite seleccionar los usuarios que podrán utilizar este perfil de facturación de compras.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Solo los usuarios asociados podrán operar utilizando este perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 6. Resultado esperado' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Al guardar la configuración:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- El perfil quedará disponible para utilizarse en formularios del circuito de compras.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Los usuarios habilitados podrán operar únicamente con los datos asociados al perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- El sistema limitará las opciones visibles según la configuración realizada.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 7. Errores comunes y validaciones' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No ingresar un nombre para el perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Intentar asociar elementos no existentes.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- No asignar usuarios al perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Intentar agregar tipos de comprobantes no asignados al usuario configurador.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Configurar perfiles con información incompleta.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Asociar datos incorrectos o no compatibles con el circuito operativo.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 8. Recomendaciones / buenas prácticas' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Utilizar nombres claros y representativos para los perfiles.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Crear perfiles diferenciados según sector, sucursal o tipo de operación.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Mantener actualizados los usuarios habilitados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Revisar periódicamente los tipos de comprobantes asociados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Configurar únicamente los datos realmente necesarios para cada perfil.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Evitar otorgar acceso excesivo a opciones no utilizadas.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 9. Ayuda en video' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Video pendiente de disponibilidad.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## 10. Palabras clave' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'perfil de facturación, compras, perfiles de compras, comprobantes de compras, tipos de comprobantes, centros de costo, depósitos, monedas, reglas de apropiación, usuarios habilitados, configuración de perfiles, órdenes de compra, facturas de proveedores.',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 246, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 11 AND NRO_VERSION = 1;

-- CONTENIDO original (JSON Editor.js) del articulo 12, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1782490723463,"blocks":[{"id":"UFhbe5V-qy","type":"header","data":{"text":"Resumen ejecutivo","level":2}},{"id":"bHe3J0s6LF","type":"warning","data":{"title":"Paginacion de grillas","message":"&nbsp;En grillas paginadas, los elementos HTML de filas no visibles no existen en el DOM. Leer valores con $(\"#control_N\").val() al guardar devuelve undefined para esas filas. Nunca leer valores de negocio desde el DOM en grillas paginadas. Usar siempre el modelo de datos (dataGrilla)."}},{"id":"IjOTYmiW6C","type":"header","data":{"text":"¿Qué pasaba?","level":2}},{"id":"mlZ-8tdE0h","type":"paragraph","data":{"text":"El código leía el depósito seleccionado directamente del DOM con&nbsp;$(\"#ddlDep_\" + orden).val(). La grilla paginada&nbsp;no renderiza en el DOM las filas que no están en la página visible, por lo que para esas filas el selector jQuery devuelve un objeto vacío y&nbsp;.val()&nbsp;retorna&nbsp;undefined, que el webservice interpreta como&nbsp;null."}},{"id":"fAILFsIREA","type":"header","data":{"text":"¿Por qué pasaba?","level":2}},{"id":"RkNIdce2KF","type":"paragraph","data":{"text":"Al guardar, el código leía el depósito directamente del DOM: $(\"#ddlDep_\" + orden).val(). La grilla paginada no renderiza las filas fuera de la página visible, así que para esas filas jQuery devuelve un objeto vacío y .val() retorna undefined ? el webservice recibe null."}},{"id":"MttGAJAt6x","type":"header","data":{"text":"¿Cómo se corrige? - Regla general","level":2}},{"id":"TckH9WeAD5","type":"warning","data":{"title":"El DOM es una vista, no una fuente de datos.","message":"El patrón correcto en cualquier formulario con grilla paginada es:Al cargar: inicializar el valor en el objeto de datos (dataGrilla), no solo en el HTML del control.Al cambiar: cuando el usuario interactúa con un control, actualizar el modelo además del HTML visual.Al guardar: leer siempre desde el modelo, nunca desde el DOM.Validar: verificar que el valor no sea null/vacío antes de cualquier llamada al servidor."}},{"id":"E34b9Qh7a_","type":"header","data":{"text":"Alerta para otros formularios&nbsp;IMPORTANTE\n\n\n\n","level":2}},{"id":"U89zmNEENW","type":"paragraph","data":{"text":"\n\nEste patrón riesgoso puede estar replicado en cualquier formulario que:"}},{"id":"B0wVgQYA0n","type":"list","data":{"style":"unordered","meta":{},"items":[{"content":"Use una&nbsp;grilla paginada&nbsp;con selects o inputs generados dinámicamente como HTML string.","meta":{},"items":[]},{"content":"Lea valores de esos controles con&nbsp;$(\"#id\").val()&nbsp;o&nbsp;$(\"#id\").text()&nbsp;al momento de guardar.","meta":{},"items":[]},{"content":"Use esos valores para insertar registros en tablas de stock, movimientos, o cualquier tabla con campos NOT NULL o con FK.","meta":{},"items":[]}]}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (12, 2,
     '## Resumen ejecutivo' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> [!WARNING]' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> **Paginacion de grillas**' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> &nbsp;En grillas paginadas, los elementos HTML de filas no visibles no existen en el DOM. Leer valores con $("\#control\_N").val() al guardar devuelve undefined para esas filas. Nunca leer valores de negocio desde el DOM en grillas paginadas. Usar siempre el modelo de datos (dataGrilla).' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## ¿Qué pasaba?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'El código leía el depósito seleccionado directamente del DOM con&nbsp;$("\#ddlDep\_" + orden).val(). La grilla paginada&nbsp;no renderiza en el DOM las filas que no están en la página visible, por lo que para esas filas el selector jQuery devuelve un objeto vacío y&nbsp;.val()&nbsp;retorna&nbsp;undefined, que el webservice interpreta como&nbsp;null.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## ¿Por qué pasaba?' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Al guardar, el código leía el depósito directamente del DOM: $("\#ddlDep\_" + orden).val(). La grilla paginada no renderiza las filas fuera de la página visible, así que para esas filas jQuery devuelve un objeto vacío y .val() retorna undefined ? el webservice recibe null.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## ¿Cómo se corrige? \- Regla general' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> [!WARNING]' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> **El DOM es una vista, no una fuente de datos.**' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> El patrón correcto en cualquier formulario con grilla paginada es:Al cargar: inicializar el valor en el objeto de datos (dataGrilla), no solo en el HTML del control.Al cambiar: cuando el usuario interactúa con un control, actualizar el modelo además del HTML visual.Al guardar: leer siempre desde el modelo, nunca desde el DOM.Validar: verificar que el valor no sea null/vacío antes de cualquier llamada al servidor.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Alerta para otros formularios&nbsp;IMPORTANTE' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este patrón riesgoso puede estar replicado en cualquier formulario que:' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Use una&nbsp;grilla paginada&nbsp;con selects o inputs generados dinámicamente como HTML string.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Lea valores de esos controles con&nbsp;$("\#id").val()&nbsp;o&nbsp;$("\#id").text()&nbsp;al momento de guardar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Use esos valores para insertar registros en tablas de stock, movimientos, o cualquier tabla con campos NOT NULL o con FK.',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 246, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 12 AND NRO_VERSION = 1;

-- CONTENIDO original (JSON Editor.js) del articulo 13, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1782759414851,"blocks":[{"id":"sCydqoDYwH","type":"image","data":{"url":"http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/EAEBA03583D2A809863DDA0C77000FDC.png"}},{"id":"cGdMqPiZTW","type":"paragraph","data":{"text":"Las grillas son uno de los componentes más utilizados dentro de JK3. Su función es mostrar información organizada en filas y columnas, permitiendo consultar, buscar y seleccionar registros de forma rápida."}},{"id":"2PSMWIWo4W","type":"paragraph","data":{"text":"Aunque el contenido de cada grilla puede variar según el formulario, su funcionamiento es el mismo en todo el sistema."}},{"id":"D-YUsyjgAC","type":"paragraph","data":{"text":"<b>Cantidad de registros:&nbsp;</b>En la parte superior izquierda encontrará un selector que permite definir la cantidad de registros que se mostrarán por página."}},{"id":"U0d5_Gs31o","type":"paragraph","data":{"text":"Puede elegir entre diferentes cantidades según sus necesidades. Si la consulta contiene más registros que los visibles, podrá navegar entre las distintas páginas utilizando los controles ubicados en la parte inferior de la grilla."}},{"id":"DXaMmGczNy","type":"paragraph","data":{"text":"<b>Búsqueda rápida *:&nbsp;</b>En la esquina superior derecha se encuentra el cuadro Buscar."}},{"id":"1YdDcPEUhr","type":"paragraph","data":{"text":"A medida que escriba, la grilla filtrará automáticamente los registros visibles, mostrando únicamente aquellos que contengan el texto ingresado en cualquiera de sus columnas."}},{"id":"IAUuAEYYNm","type":"paragraph","data":{"text":"<b><i>* función no disponible en todas las grillas</i></b>"}},{"id":"LZVKzGl-99","type":"delimiter","data":{}},{"id":"3ODjGc6NHh","type":"header","data":{"text":"Agregar un registro","level":2}},{"id":"tFINHRNGqV","type":"paragraph","data":{"text":"Para incorporar un nuevo registro a la grilla, presione el botón Agregar ubicado debajo de la misma."}},{"id":"rziE1ZkbAT","type":"paragraph","data":{"text":"Al hacerlo, se insertará una nueva fila en modo edición, donde podrá completar la información solicitada."}},{"id":"PXmZKmXxya","type":"image","data":{"url":"http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/72A1A2E586805749B5C78A4DE55833A2.png"}},{"id":"t7TdaiHW1g","type":"paragraph","data":{"text":"Una vez finalizada la carga, presione el botón ? Guardar para confirmar el nuevo registro o ? Cancelar para descartar los cambios realizados."}},{"id":"3vvpnikDOu","type":"paragraph","data":{"text":"Nota: El registro no se agregará a la grilla hasta que sea guardado correctamente. Si cancela la operación, la fila será eliminada y no se conservarán los datos ingresados."}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (13, 2,
     '![](http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/EAEBA03583D2A809863DDA0C77000FDC.png)' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Las grillas son uno de los componentes más utilizados dentro de JK3. Su función es mostrar información organizada en filas y columnas, permitiendo consultar, buscar y seleccionar registros de forma rápida.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Aunque el contenido de cada grilla puede variar según el formulario, su funcionamiento es el mismo en todo el sistema.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Cantidad de registros:&nbsp;</b>En la parte superior izquierda encontrará un selector que permite definir la cantidad de registros que se mostrarán por página.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Puede elegir entre diferentes cantidades según sus necesidades. Si la consulta contiene más registros que los visibles, podrá navegar entre las distintas páginas utilizando los controles ubicados en la parte inferior de la grilla.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b>Búsqueda rápida \*:&nbsp;</b>En la esquina superior derecha se encuentra el cuadro Buscar.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'A medida que escriba, la grilla filtrará automáticamente los registros visibles, mostrando únicamente aquellos que contengan el texto ingresado en cualquiera de sus columnas.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<b><i>\* función no disponible en todas las grillas</i></b>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '---' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '## Agregar un registro' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Para incorporar un nuevo registro a la grilla, presione el botón Agregar ubicado debajo de la misma.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Al hacerlo, se insertará una nueva fila en modo edición, donde podrá completar la información solicitada.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '![](http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/72A1A2E586805749B5C78A4DE55833A2.png)' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Una vez finalizada la carga, presione el botón ? Guardar para confirmar el nuevo registro o ? Cancelar para descartar los cambios realizados.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Nota: El registro no se agregará a la grilla hasta que sea guardado correctamente. Si cancela la operación, la fila será eliminada y no se conservarán los datos ingresados.',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 246, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 13 AND NRO_VERSION = 1;

-- CONTENIDO original (JSON Editor.js) del articulo 14, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1782759906056,"blocks":[{"id":"u48UcCSns7","type":"paragraph","data":{"text":"Si utiliza un formulario con frecuencia, puede agregarlo a su lista de Favoritos para acceder más rápidamente desde la página de inicio de JK3."}},{"id":"7DvzHfKh42","type":"paragraph","data":{"text":"Para hacerlo, presione el ícono de corazón (?) ubicado en la barra de acciones del formulario."}},{"id":"0TufGwzFm2","type":"image","data":{"url":"http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/A3BF6369BE50517ECC79975AA8C45741.png"}},{"id":"3fFUrDxjea","type":"paragraph","data":{"text":"Al marcar un formulario como favorito, el sistema creará automáticamente un acceso directo en la sección Favoritos de la página de inicio, permitiéndole ingresar al formulario con un solo clic, sin necesidad de navegar por el menú."}},{"id":"Sf-EvhSBAL","type":"paragraph","data":{"text":"Si desea quitar un formulario de sus favoritos, simplemente vuelva a presionar el ícono de corazón. El acceso directo será eliminado de la página de inicio."}},{"id":"plqhIzPTgr","type":"paragraph","data":{"text":"<i>Nota: Los favoritos son personales y están asociados a su usuario. Los cambios que realice no afectan a otros usuarios del sistema.</i>"}},{"id":"_MasWgjgIS","type":"image","data":{"url":"http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/7E38D1D1FE578A0B0B3A8C877D5C561F.png"}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (14, 2,
     'Si utiliza un formulario con frecuencia, puede agregarlo a su lista de Favoritos para acceder más rápidamente desde la página de inicio de JK3.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Para hacerlo, presione el ícono de corazón (?) ubicado en la barra de acciones del formulario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '![](http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/A3BF6369BE50517ECC79975AA8C45741.png)' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Al marcar un formulario como favorito, el sistema creará automáticamente un acceso directo en la sección Favoritos de la página de inicio, permitiéndole ingresar al formulario con un solo clic, sin necesidad de navegar por el menú.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Si desea quitar un formulario de sus favoritos, simplemente vuelva a presionar el ícono de corazón. El acceso directo será eliminado de la página de inicio.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<i>Nota: Los favoritos son personales y están asociados a su usuario. Los cambios que realice no afectan a otros usuarios del sistema.</i>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '![](http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/7E38D1D1FE578A0B0B3A8C877D5C561F.png)',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 246, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 14 AND NRO_VERSION = 1;

-- CONTENIDO original (JSON Editor.js) del articulo 15, NRO_VERSION = 1, sin modificar en la base:
/*
{"time":1782760553177,"blocks":[{"id":"yIPNMrmyUA","type":"paragraph","data":{"text":"JK3 dispone de un buscador global que le permite localizar rápidamente cualquier proceso o formulario al que tenga acceso, sin necesidad de recorrer los distintos menús del sistema."}},{"id":"1yAX8fcocj","type":"paragraph","data":{"text":"Para utilizarlo, haga clic en el cuadro Buscar... ubicado en la parte superior de la pantalla y comience a escribir el nombre del proceso que desea abrir."}},{"id":"2WBoObOdP6","type":"paragraph","data":{"text":"A medida que ingrese texto, el sistema mostrará los procesos que coincidan con la búsqueda. Simplemente seleccione el resultado deseado para acceder al formulario."}},{"id":"VLWDBG7qu7","type":"image","data":{"url":"http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/39751361D8555CF178B85EC48B9800DA.png"}},{"id":"td8JUh_fRy","type":"header","data":{"text":"Selección del módulo de apertura","level":3}},{"id":"1uLAqbwOm-","type":"paragraph","data":{"text":"En la parte inferior derecha del buscador se muestra el módulo desde el cual se abrirá el formulario seleccionado."}},{"id":"K9t1sS6ua3","type":"image","data":{"url":"http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/087B9E51703863187461710D39B83B60.png"}},{"id":"WT5LOg8fxG","type":"paragraph","data":{"text":"En la mayoría de los casos, cada formulario pertenece a un único módulo y no requiere ninguna acción adicional. Sin embargo, algunos formularios pueden estar asociados a más de un módulo. Cuando esto ocurre, el sistema mostrará un selector para que pueda elegir desde qué módulo desea abrir el formulario."}},{"id":"vUTrt8eGDj","type":"paragraph","data":{"text":"La elección del módulo puede influir en el comportamiento del formulario, especialmente en lo relacionado con permisos de acceso, configuraciones específicas y opciones disponibles para el usuario."}},{"id":"cc4lKvYzmG","type":"paragraph","data":{"text":"<i><b>Importante</b>: El buscador únicamente mostrará los procesos para los cuales su usuario posee permisos. Si no encuentra un formulario, verifique que el nombre ingresado sea correcto o consulte con el administrador del sistema para confirmar que dispone de los permisos necesarios.</i>"}},{"id":"dvw5wbV0ax","type":"paragraph","data":{"text":"<i><b>Importante</b>: El buscador distingue entre caracteres con y sin tilde. Por ejemplo, una búsqueda de facturacion no encontrará Facturación. Si no obtiene los resultados esperados, verifique que el texto ingresado incluya los acentos correspondientes.</i>"}}],"version":"2.31.6"}
*/

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (15, 2,
     'JK3 dispone de un buscador global que le permite localizar rápidamente cualquier proceso o formulario al que tenga acceso, sin necesidad de recorrer los distintos menús del sistema.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Para utilizarlo, haga clic en el cuadro Buscar... ubicado en la parte superior de la pantalla y comience a escribir el nombre del proceso que desea abrir.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'A medida que ingrese texto, el sistema mostrará los procesos que coincidan con la búsqueda. Simplemente seleccione el resultado deseado para acceder al formulario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '![](http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/39751361D8555CF178B85EC48B9800DA.png)' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Selección del módulo de apertura' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'En la parte inferior derecha del buscador se muestra el módulo desde el cual se abrirá el formulario seleccionado.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '![](http://telemedicina.jakemate.net:15201/api/Files/attachments/jkmtweb3/087B9E51703863187461710D39B83B60.png)' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'En la mayoría de los casos, cada formulario pertenece a un único módulo y no requiere ninguna acción adicional. Sin embargo, algunos formularios pueden estar asociados a más de un módulo. Cuando esto ocurre, el sistema mostrará un selector para que pueda elegir desde qué módulo desea abrir el formulario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'La elección del módulo puede influir en el comportamiento del formulario, especialmente en lo relacionado con permisos de acceso, configuraciones específicas y opciones disponibles para el usuario.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<i><b>Importante</b>: El buscador únicamente mostrará los procesos para los cuales su usuario posee permisos. Si no encuentra un formulario, verifique que el nombre ingresado sea correcto o consulte con el administrador del sistema para confirmar que dispone de los permisos necesarios.</i>' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '<i><b>Importante</b>: El buscador distingue entre caracteres con y sin tilde. Por ejemplo, una búsqueda de facturacion no encontrará Facturación. Si no obtiene los resultados esperados, verifique que el texto ingresado incluya los acentos correspondientes.</i>',
   'Publicado', 'Manual', 'Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)', 246, CURRENT_DATE, CURRENT_DATE);

UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador'
WHERE COD_ARTICULO_HELPDESK = 15 AND NRO_VERSION = 1;

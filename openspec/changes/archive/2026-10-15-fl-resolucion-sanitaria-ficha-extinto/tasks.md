## 1. Base de datos

- [x] 1.1 Verificar que los webservices `Get_Dat_Fin` (`COD_METODO_WEBSERVICE` 1003837) e
  `Insertar_Ext_Ficha` (`COD_METODO_WEBSERVICE` 1003836) estén tomados (checkout) en la instancia
  de trabajo; si no lo están, tomarlos antes de continuar.
- [x] 1.2 Escribir el script SQL en `db-scripts/funeraria_dat_fin/pendientes/` con el
  `ALTER TABLE EXTINTOS ADD RESOLUCION_SANITARIA VARCHAR(200)` (nullable, sin default) — no
  aplicarlo directo, esperar confirmación explícita del desarrollador (regla de seguridad de datos
  del repo).
- [x] 1.3 Escribir el script SQL en `db-scripts/funeraria_dat_fin/pendientes/` con el
  `ALTER PROCEDURE PROC_GET_DETALLE_EXT` que agrega `RESOLUCION_SANITARIA VARCHAR(200)` al final de
  `RETURNS`, al final del `SELECT` (`E.RESOLUCION_SANITARIA`) y al final del `INTO`
  (`:RESOLUCION_SANITARIA`) — no aplicarlo directo, esperar confirmación explícita del
  desarrollador.
- [x] 1.4 Escribir el script SQL en `db-scripts/funeraria_dat_fin/pendientes/` con el
  `ALTER PROCEDURE PROC_AM_EXTINTOS_FICHA` que agrega `RESOLUCION_SANITARIA VARCHAR(200)` como
  parámetro de entrada al final de la firma, y lo persiste tanto en el `INSERT` (alta) como en el
  `UPDATE` (modificación) — no aplicarlo directo, esperar confirmación explícita del desarrollador.
- [x] 1.5 Una vez confirmada y aplicada la ejecución por el desarrollador, mover los scripts de
  `db-scripts/funeraria_dat_fin/pendientes/` a `db-scripts/funeraria_dat_fin/aplicados/` con
  prefijo de fecha (`AAAAMMDD-nombre.sql`).

## 2. Webservices Get_Dat_Fin e Insertar_Ext_Ficha

- [x] 2.1 Una vez aplicado el script de la tarea 1.3 (el SP ya devuelve `RESOLUCION_SANITARIA`),
  verificar que el webservice `Get_Dat_Fin` (`COD_METODO_WEBSERVICE` 1003837) propaga el campo
  nuevo automáticamente por usar `select * from PROC_GET_DETALLE_EXT(...)` — no requiere tocar su
  SSQL ni sus parámetros (el campo nuevo sale como columna adicional del dataset).
- [x] 2.2 Una vez aplicado el script de la tarea 1.4 (el SP ya acepta `RESOLUCION_SANITARIA`),
  actualizar el SSQL del webservice `Insertar_Ext_Ficha` (`COD_METODO_WEBSERVICE` 1003836) con
  `modificar_webservice`, agregando `@RESOLUCION_SANITARIA` a la lista de parámetros de la llamada
  a `PROC_AM_EXTINTOS_FICHA` (mismo orden que el usado en la tarea 1.4 al alterar el SP).
- [x] 2.3 Registrar el parámetro nuevo en el webservice con `agregar_parametro_webservice`
  (`codMetodoWebservice` 1003836, `nombre` `RESOLUCION_SANITARIA`, `tipo` `VarChar`, `longitud`
  200 — mismo tipo/longitud ya usado para el parámetro `OTROS_ESTADOS_PATOLOGICOS` existente en
  este mismo webservice).
- [x] 2.4 Verificar con `consultar_parametros_webservice` (`codMetodoWebservice` 1003836) que
  `RESOLUCION_SANITARIA` quedó listado junto al resto de los parámetros existentes, sin haber
  afectado ninguno de los otros 53 parámetros ya registrados.

## 3. Estructura del formulario

- [x] 3.1 Crear el control "Resolución Sanitaria" en el panel "Datos de certificado y acta de
  defunción" (`CONTROL_FORM_1123454`, dentro del DIV `CONTROL_FORM_111747241`) con la tool MCP
  `crear_control` — `COD_TIPO_CONTROL` 1 (texto), `LONGITUD` 200, `RESPONSIVE: col-md-12`, `ORDEN`
  13 (después de `txtEntregado`=12). Si `crear_control` devuelve `exitoso: false`, verificar con
  `obtener_estado_formulario` antes de reintentar (puede haberse creado igual).
- [x] 3.2 Compilar con `compilar_y_previsualizar` y, tras confirmar `exitoso: true`, releer
  `form.json`/`form.html` en frío (buscar el ID del control nuevo, no listar el árbol completo) y
  la vista previa (`capturar_vista_previa_formulario`/`abrir_vista_previa_formulario`) para
  confirmar que el control quedó como fila completa dentro del panel. Si no quedó bien posicionado,
  ajustar con `mover_control` y recompilar.

## 4. Eventos JS

- [x] 4.1 En `eventos/100384966-FORM_SCRIPTS.js`, función `cargarDatosFin()` (junto al pintado de
  campos de certificado/acta ya existente, ej. `$("#txtEntregado").val(...)`), agregar el pintado
  del nuevo control con el valor recibido de `Get_Dat_Fin`
  (`resultados[0].RESOLUCION_SANITARIA`).
- [x] 4.2 En el mismo archivo, en el bloque que arma `parametros` antes de invocar
  `Insertar_Ext_Ficha` (siguiendo el patrón condicional usado para campos de texto opcionales de
  este mismo bloque), agregar el envío de `parametros.RESOLUCION_SANITARIA` solo si el control
  nuevo tiene un valor cargado (nunca `null` explícito).
- [x] 4.3 Recompilar con `compilar_y_previsualizar` después de este cambio de evento.

## 5. Verificación funcional

- [x] 5.1 Verificación manual: alta de un extinto nuevo desde `abm/funeraria_dat_fin` cargando un
  valor en Resolución Sanitaria, confirmar que `EXTINTOS.RESOLUCION_SANITARIA` quedó persistido
  (captura o consulta directa de confirmación por parte del desarrollador).
- [x] 5.2 Verificación manual: modificación de un extinto existente cambiando el valor de
  Resolución Sanitaria, confirmar que se actualiza correctamente sin afectar el resto de los campos
  de la ficha.
- [x] 5.3 Verificación manual: apertura de la ficha de un extinto con `RESOLUCION_SANITARIA` ya
  cargado en base (por ejemplo, cargado directo por SQL antes de este change) y confirmar que el
  control lo muestra; y de un extinto con el campo `NULL`, confirmar que se muestra vacío.
- [x] 5.4 Verificación manual: confirmar que `abm/funeraria_parcelas`, `abm/pedido_placas` y
  `abm/funeraria_reg_civ` (consumidores de `PROC_GET_DETALLE_EXT` vía `Get_Dat_Fin`/
  `Get_Detalle_Ext`, ver proposal.md - Impact) siguen funcionando sin errores tras el cambio.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Actualizar `playwright/specs/funeraria_dat_fin.spec.js` (crearlo si no existe todavía)
  para cubrir: alta de un extinto con Resolución Sanitaria cargada y verificación de persistencia,
  modificación de Resolución Sanitaria en un extinto existente, apertura de una ficha con
  `RESOLUCION_SANITARIA` preexistente verificando que el control lo muestra, y el límite de 200
  caracteres en el control.

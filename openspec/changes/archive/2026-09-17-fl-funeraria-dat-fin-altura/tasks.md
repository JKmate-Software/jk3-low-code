## 1. Base de datos

- [x] 1.1 Verificar que los webservices `Get_Dat_Fin` (`COD_METODO_WEBSERVICE` 1003837) e
  `Insertar_Ext_Ficha` (`COD_METODO_WEBSERVICE` 1003836) estén tomados (checkout) en la instancia
  de trabajo; si no lo están, tomarlos antes de continuar.
- [x] 1.2 Escribir el script SQL en `db-scripts/funeraria_dat_fin/pendientes/` con el
  `ALTER PROCEDURE PROC_GET_DETALLE_EXT` que agrega `ALTURA_CM INTEGER` al final de `RETURNS`, al
  final del `SELECT` (`E.ALTURA_CM`) y al final del `INTO` (`:ALTURA_CM`) — no aplicarlo directo,
  esperar confirmación explícita del desarrollador (regla de seguridad de datos del repo).
- [x] 1.3 Escribir el script SQL en `db-scripts/funeraria_dat_fin/pendientes/` con el
  `ALTER PROCEDURE PROC_AM_EXTINTOS_FICHA` que agrega `ALTURA_CM INTEGER` como parámetro de
  entrada al final de la firma, y lo persiste tanto en el `INSERT` (alta) como en el `UPDATE`
  (modificación) — no aplicarlo directo, esperar confirmación explícita del desarrollador.
- [x] 1.4 Una vez confirmada y aplicada la ejecución por el desarrollador, mover ambos scripts de
  `db-scripts/funeraria_dat_fin/pendientes/` a `db-scripts/funeraria_dat_fin/aplicados/` con
  prefijo de fecha (`AAAAMMDD-nombre.sql`).

## 2. Webservice Insertar_Ext_Ficha

- [x] 2.1 Una vez aplicado el script de la tarea 1.3 (el SP ya acepta `ALTURA_CM`), actualizar el
  SSQL del webservice `Insertar_Ext_Ficha` (`COD_METODO_WEBSERVICE` 1003836) con
  `modificar_webservice`, agregando `@ALTURA_CM` a la lista de parámetros de la llamada a
  `PROC_AM_EXTINTOS_FICHA` (mismo orden que el usado en la tarea 1.3 al alterar el SP).
- [x] 2.2 Registrar el parámetro nuevo en el webservice con `agregar_parametro_webservice`
  (`codMetodoWebservice` 1003836, `nombre` `ALTURA_CM`, `tipo` `Integer`, `longitud` 0 — mismo tipo
  ya usado para el parámetro `TALLA` existente en este mismo webservice).
- [x] 2.3 Verificar con `consultar_parametros_webservice` (`codMetodoWebservice` 1003836) que
  `ALTURA_CM` quedó listado junto al resto de los parámetros existentes (`PESO`, `TALLA`, etc.),
  sin haber afectado ninguno de los otros 50 parámetros ya registrados.

## 3. Estructura del formulario

- [x] 3.1 Crear el control Altura en el panel "Condiciones físicas y sociales"
  (`CONTROL_FORM_1123459`) con la tool MCP `crear_control` — mismo `COD_TIPO_CONTROL` (1, texto) y
  `RESPONSIVE` (`col-md-1`) que `txtPes` (Peso), posicionado para quedar entre `txtPes` y `ddlCom`
  (Complexión). Si `crear_control` devuelve `exitoso: false`, verificar con
  `obtener_estado_formulario` antes de reintentar (puede haberse creado igual).
- [x] 3.2 Compilar con `compilar_y_previsualizar` y, tras confirmar `exitoso: true`, releer
  `form.json`/`form.html` en frío (buscar el ID del control nuevo, no listar el árbol completo) y
  la vista previa (`capturar_vista_previa_formulario`/`abrir_vista_previa_formulario`) para
  confirmar que el control quedó visualmente al lado de Peso. Si no quedó bien posicionado, ajustar
  con `mover_control` y recompilar.

## 4. Eventos JS

- [x] 4.1 En `eventos/100384966-FORM_SCRIPTS.js`, función `cargarDatosFin()` (junto al
  `$("#txtPes").val(resultados[0].PESO)` actual), agregar el pintado del nuevo control con el
  valor recibido de `Get_Dat_Fin` (`resultados[0].ALTURA_CM`).
- [x] 4.2 En el mismo archivo, en el bloque que arma `parametros` antes de invocar
  `Insertar_Ext_Ficha` (junto al `if ($("#txtPes").val()) { parametros.PESO = ... }` actual),
  agregar el mismo patrón condicional para enviar `parametros.ALTURA_CM` solo si el control tiene
  un valor cargado (nunca `null` explícito, siguiendo la convención del resto de los campos
  opcionales de este mismo bloque).
- [x] 4.3 Recompilar con `compilar_y_previsualizar` después de este cambio de evento.

## 5. Verificación funcional

- [x] 5.1 Verificación manual: alta de un extinto nuevo desde `abm/funeraria_dat_fin` cargando un
  valor en Altura, confirmar que `EXTINTOS.ALTURA_CM` quedó persistido (captura o consulta directa
  de confirmación por parte del desarrollador).
- [x] 5.2 Verificación manual: modificación de un extinto existente cambiando el valor de Altura,
  confirmar que se actualiza correctamente sin afectar el resto de los campos de la ficha.
- [x] 5.3 Verificación manual: apertura de la ficha de un extinto con `ALTURA_CM` ya cargado en
  base (por ejemplo, cargado directo por SQL antes de este change) y confirmar que el control lo
  muestra.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Actualizar `playwright/specs/funeraria_dat_fin.spec.js` (crearlo si no existe todavía)
  para cubrir: alta de un extinto con Altura cargada y verificación de persistencia, modificación
  de Altura en un extinto existente, y apertura de una ficha con `ALTURA_CM` preexistente
  verificando que el control lo muestra.

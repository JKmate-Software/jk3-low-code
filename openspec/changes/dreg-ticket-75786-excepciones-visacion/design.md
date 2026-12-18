# Design

## Context

Ver `proposal.md` (Why / What Changes) y `specs/FichaVisaciones/excepcion-visacion-orden-incompleta/spec.md`.

Estado actual relevante:

- El formulario `1120810233-FichaVisaciones` guarda la visación por dos caminos de
  `eventos/1120810233-FORM_SCRIPTS.js`: `PROC_INSERTAR_VISACIONES_JK3` (línea ~3527, vía
  `CallWebServiceLocal`; es el que crea el comprobante y el detalle desde `SEMI_DET_VISACIONES_JK3`) . Existe un segundo camino, `guardarVisacionFinal_bk` → `PROC_INSERTAR_VISACIONES` (línea ~4008), que nadie
  invoca (código muerto) y queda fuera del change, igual que ese SP. `parametroVisa` (línea ~3413) solo trata `RESULTADO = "-1"` como error.
- `txtObservaciones` (ORDEN 13) y `txtObsInterna` (ORDEN 14) viven en el contenedor `112081175`, ambos
  `col-md-6`: ocupan una fila completa. Los controles siguientes del contenedor empiezan una fila nueva.
- El beneficiario se carga en `cargarPaciente(codPaciente, codConfig)` (línea ~907), que primero llama a
  `limpiarPaciente()` y deja el código en el hidden `#_CodCliente`. `limpiarProveedores()` (línea ~1082)
  limpia las observaciones, y `limpiarPaciente()` (línea ~1098) los datos del beneficiario.
- La base de DESARROLLO está desfasada respecto de PROMED: no existe `PROC_INSERTAR_VISACIONES_JK3` y
  `VISACIONES` no tiene `COBRA_COSEGURO_PRESTADOR_EXT`. La versión vigente está en **promed-test**.

## Goals / Non-Goals

**Goals:**
- Que ninguna visación existente ni ningún consumidor actual de los SP de inserción cambie de
  comportamiento.
- Que la regla "excepción => observación interna obligatoria" no se pueda saltear llamando al SP directo.

**Non-Goals:**
- No se toca el portal de prestadores ni los otros formularios que llaman a los SP de inserción.
- No se migran visaciones viejas (quedan con `ES_EXCEPCION` nulo/0).

## Decisions

**D1. `VISACIONES.ES_EXCEPCION SMALLINT DEFAULT 0`, sin `NOT NULL`.** Agregar `NOT NULL` obliga a
rellenar la tabla entera. Las filas viejas quedan en NULL y todo se lee con `COALESCE(ES_EXCEPCION, 0)`.
Alternativa descartada: tabla aparte de excepciones; el pedido es un atributo de la visación completa, no
un evento con historia.

**D2. Parámetro `ES_EXCEPCION SMALLINT DEFAULT 0` al final de ambos SP de inserción.** Los webservices
de los otros formularios llaman por posición y no lo envían: con el parámetro al final y `DEFAULT 0` esas
llamadas siguen siendo válidas, y si lo reciben nulo, `COALESCE(:ES_EXCEPCION, 0)` lo normaliza. Agregar
un parámetro de entrada es riesgo ALTO en la tabla de `donde-se-usa.md`; esta forma lo reduce a "nadie
tiene que cambiar". Alternativa descartada: un SP nuevo `..._EXC` (duplica 100 líneas de lógica de
comprobante y divergen).

**D3. Validación en dos capas, y el SP devuelve `RESULTADO = -1`.** El JS valida antes de guardar y avisa
con `BSAlert`; el SP vuelve a validar (`ES_EXCEPCION = 1` y `OBS_INTERNA` vacía) antes de crear el
comprobante y sin insertar nada. Usa `-1` y no `0` (que sugiere `firebird-conventions` para validaciones)
porque el JS actual de la ficha solo detecta `"-1"` al guardar (líneas ~3528 y ~4009): con `0` el error
pasaría en silencio. En el `_JK3` la validación va **antes** de `PROC_CREAR_COMP_VISACION`, para no dejar
un comprobante huérfano. La comprobación usa `CHAR_LENGTH(TRIM(...))`: solo recorta espacios; el JS
recorta además tabulaciones y saltos de línea (`.trim()`), que es la barrera real para el usuario.

**D4. Dos SP de lectura, no uno.** `PROC_GET_CANT_EXCEPC_VISACION(P_COD_CLIENTE)` devuelve
`CANTIDAD` y `ULTIMA_FECHA` (se llama cada vez que se carga un beneficiario: liviano, una fila).
`PROC_LIST_EXCEPCIONES_VISACION(P_COD_CLIENTE)` devuelve el detalle (solo cuando se pulsa el botón). Ambos
cuentan por `VISACIONES.COD_CLIENTE`, con `JOIN COMPROBANTES` por talonario y número y
`COALESCE(CC.ANULADO, 0) <> 1`. De la consulta de ejemplo del desarrollador se toma únicamente la
exclusión de anuladas; los demás filtros (`COD_ATENCION IS NULL`, `COD_MOVIMIENTO_FONDO IS NULL`,
`MONTO_ASEGURADO > 0`, reembolso) no se aplican porque contarían menos excepciones de las pedidas.
Los nombres respetan el límite de 31 caracteres (29 y 30).

**D5. El detalle es una fila por visación y artículo.** `DET_COMPROBANTES` puede tener varios artículos
por visación; el pedido pide "artículo" en el detalle, así que se lista cada uno (con `LEFT JOIN`, una
visación sin detalle igual aparece). La **cantidad** del resumen cuenta visaciones, no filas del detalle.
`OBS_INTERNA` (BLOB) se devuelve como `VARCHAR(1000)` (`CAST(SUBSTRING(... FOR 1000))`) para que un texto
largo no llegue nulo al webservice (BD-02 de `preferencias-formularios.md`); el detalle trunca a 1000
caracteres.

**D6. Interfaz.** Dentro del contenedor `112081175`, después de `txtObsInterna` (ORDEN 15 en adelante), una
sola fila de `RESPONSIVE` que suma 12 columnas: `chkExcepcionOrdenIncompleta` (INPUT CHECK, `col-md-4`),
`lblExcepcionesInfo` (STATIC, `col-md-5`, "Excepciones: <n> | Última: <fecha>") y `btnExcepcionesDetalle`
(BUTTON, `col-md-3`). El detalle se muestra en un control MODAL nuevo `MODAL_EXCEPCIONES`, que sigue la
convención de los modales que el formulario ya tiene (`MODAL_COBERTURA`, `MODAL_AMBULANCIA`, `MODAL_CC`), con
una SELGRID `GRILLAEXCEPCIONES` (GRID-01: nunca DATAGRID fuera de un ABM) llenada con
`FuncionesGrillas.llenarGrilla`. Las fechas se muestran en `ONPINTARCELDA` con `moment(valor).format("DD/MM/YYYY")`
controlando el vacío (EVT-03); la cantidad lleva la clase `jk_Numero` si va en un control propio (CTRL-02). Al
estar en una sola fila bajo las observaciones, la sección "Datos de Artículo" (DIV 1, ORDEN 3 del formulario)
no cambia de lugar respecto de hoy más que por esa fila.

**D7. Dónde se engancha el JS.** Una función `actualizarResumenExcepciones()` en `FORM_SCRIPTS.js`:
- se llama al final de `cargarPaciente` (después de fijar `#_CodCliente`);
- `limpiarPaciente()` deja el resumen en "0 / vacía" y `limpiarProveedores()` destilda el check junto con
  `txtObsInterna`;
- `parametroVisa.ES_EXCEPCION = $("#chkExcepcionOrdenIncompleta").is(":checked") ? 1 : 0` en el
  armado de `parametroVisa` de `guardarVisacionFinal` (~3413), y la validación de observación interna antes
  de cualquier llamada.
Cada llamada recibe su propio objeto de parámetros (EVT-02) y los fallos de red/SP se avisan con `BSAlert`
(`jk3-javascript-conventions`).

**D8. Webservices.** `PROC_GET_CANT_EXCEPC_VISACION` y `PROC_LIST_EXCEPCIONES_VISACION` se dan de alta con
`crear_webservice_desde_procedure` (se linkean al formulario en la misma llamada). El webservice
`PROC_INSERTAR_VISACIONES_JK3` suma el parámetro `@ES_EXCEPCION` en su `SSQL`
(`agregar_parametro_webservice` / `modificar_webservice`); como son objetos compartidos con los otros
formularios (ver Impact), el parámetro nuevo queda opcional y los demás no lo envían. Ese webservice no
figura hoy en `dependencias/dependencias.json`: se proponen para linkear, con confirmación del desarrollador.

## Risks / Trade-offs

- **DESARROLLO desfasado de PROMED** → los SP se reescriben desde el código vigente de promed-test y el
  desarrollador los aplica a mano ahí; en DESARROLLO `PROC_INSERTAR_VISACIONES_JK3` no existe, así que la
  parte de guardado del `_JK3` solo se puede probar contra promed-test. El `CREATE OR ALTER` de
  `PROC_INSERTAR_VISACIONES` en DESARROLLO partiría de una versión vieja (sin `OBS_INTERNA` en la firma):
  **no** se aplica allí desde estos scripts.
- **Reescritura completa de dos SP críticos** → el cuerpo se copia tal cual de promed-test y solo se
  agregan tres cosas (parámetro, validación, columna); el respaldo exacto queda en `rollback/` y la
  tarea de verificación compara cuerpo nuevo y viejo.
- **El webservice compartido recibe un parámetro nuevo** → opcional y al final; verificar a mano que
  `FichaDePresupuestoDeCoberturaInt/Ext` sigan guardando visaciones.
- **Texto solo con tabulaciones/saltos de línea en `OBS_INTERNA`** → pasa la validación del SP (solo recorta
  espacios) pero no la del JS; aceptado, el JS es la barrera para el usuario.
- **`COD_CLIENTE`: ¿titular o beneficiario?** Sin confirmar con Blas (ver Open Questions); el criterio se
  cambia en una sola línea de cada SP de lectura.

## Migration Plan

1. El desarrollador corre en promed-test, en orden: `01` (columna), `02` (SP de inserción), `04` y
   `05` (SP de lectura). Cada script es `CREATE OR ALTER` salvo `01`.
2. Alta de los dos webservices nuevos y parámetro `ES_EXCEPCION` en los dos existentes (tools MCP).
3. Cambios del formulario (tools MCP + JS) y `compilar_y_previsualizar`.
4. Rollback: scripts de `rollback/` en orden inverso (`02` y recién después `01`, porque el `DROP` de
   la columna invalida los SP nuevos); revertir el formulario con el VCS (no se envía hasta validarlo).

## Open Questions

- ¿`VISACIONES.COD_CLIENTE` es el titular o el beneficiario? Pendiente de confirmar con Blas Garay
  (PROMED). No cambia specs ni tareas: solo qué código se manda como `P_COD_CLIENTE`.

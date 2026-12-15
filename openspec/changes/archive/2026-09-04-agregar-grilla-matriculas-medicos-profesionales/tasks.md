## 1. Base de datos (scripts pendientes, sin ejecutar hasta confirmación)

- [x] 1.1 Redactar en `db-scripts/1000010203-profesionales/pendientes/` el script del generador
      `GEN_MATRICULAS_MEDICOS` + trigger `BEFORE INSERT` `MATRICULAS_MEDICOS_BI` para
      `COD_MATRICULA_MEDICO`, y verificar que el `ddl` de `MATRICULAS_MEDICOS` no tenga ya uno
      (releer con `extract_ddl`/`get_dependencies` antes de escribirlo).
- [x] 1.2 Redactar los SPs `PROC_GET_MATRICULAS_MEDICO` (por `COD_MEDICO`), `PROC_INS_MATRICULA_MEDICO`,
      `PROC_UPD_MATRICULA_MEDICO`, `PROC_DEL_MATRICULA_MEDICO` (contrato `RESULTADO`/`MENSAJE_ERROR`) y
      `PROC_GET_TIPOS_MATRICULAS_MED` (lectura simple de `TIPOS_MATRICULAS_MEDICOS`, sin
      parámetros) en scripts dentro de la misma carpeta `pendientes/`.
- [x] 1.3 Mostrarle los scripts al desarrollador, pedir confirmación explícita, aplicarlos (vía
      `query_database` si el agente puede) y mover cada archivo a `aplicados/` con prefijo
      `AAAAMMDD-`. Verificar aplicando `extract_ddl` sobre cada objeto nuevo y confirmando que
      existe.

## 2. Webservices

- [x] 2.1 `crear_webservice_desde_procedure` para cada uno de los 5 SPs de la sección 1, y verificar
      con `consultar_webservice_por_nombre` que los parámetros de entrada/salida quedaron
      correctos.
- [x] 2.2 `linkear_webservice_formulario` de los 5 webservices a `1000010203`, y declarar los 5 en
      `JK3-ADA/Forms/1000010203-profesionales/dependencias/dependencias.json` — verificar releyendo
      el archivo.

## 3. Controles del formulario

- [x] 3.1 `crear_control` para la grilla `grillaMatriculasMedicas` + `agregar_columna_grilla` para
      Matrícula, Tipo, Provincia y Especialidad (más una columna oculta `COD_MATRICULA_MEDICO`
      como clave de fila, no prevista originalmente pero necesaria para identificar la fila en
      modificación/baja).
- [x] 3.2 `crear_control` para los combos de Tipo, Provincia y Especialidad dentro del modal de
      alta/edición — el de Provincia con dataset `PROC_GET_PROVINCIAS`, el de Tipo con
      `PROC_GET_TIPOS_MATRICULAS_MED`, y el de Especialidad replicando el mismo dataset que ya
      usa el control `especialidad` (`COD_PROCESO_SISTEMA_CONTROL` 10001859,
      `PROC_GET_ESPECIALIDADES(13)`).
- [x] 3.3 `crear_control` para el modal `modalMatriculaProfesional` y los botones
      `btnAgregarMatricula`, `btnModificarMatricula`, `btnEliminarMatricula`.
- [x] 3.4 `compilar_y_previsualizar` y verificar en frío releyendo `form.json` que los
      `COD_PROCESO_SISTEMA_CONTROL` nuevos (grilla, combos, modal, botones) están presentes con los
      `ID` esperados.
- [x] 3.5 Corregir el `DATASET` del control `especialidadMatriculaModal`: quedó apuntando a
      `PROC_GET_ESPECIALIDADES(13)` (copiado sin cuestionar del control `especialidad` existente,
      `COD_PROCESO_SISTEMA_CONTROL` 10001859) — debe ser `PROC_GET_ESPECIALIDADES(1)`.
      `modificar_control` + `compilar_y_previsualizar` + verificar en frío que el `DATASET`
      decodificado quedó con el parámetro correcto. Confirmado: `SELECT * FROM
      PROC_GET_ESPECIALIDADES(1)`.

      Nota de entorno: al arrancar esta task la conexión al MCP `jk3-DESARROLLO` estaba caída
      (`compilar_y_previsualizar`/`query_database` fallaban con "Unable to complete network
      request to host"), lo que también hizo que `modificar_control` reportara el `controlId`
      correcto como inexistente. Se pausó y esperó confirmación del desarrollador antes de
      reintentar — no fue un problema del `controlId` ni de la task en sí.

## 4. Eventos

- [x] 4.1 Agregar la función `obtenermatriculasmedicas(CODPROFESIONAL)` en
      `eventos/1000010203-FORM_SCRIPTS.js` (llama a `PROC_GET_MATRICULAS_MEDICO` vía
      `WebserviceJKMT.Ejecutar` y pinta `grillaMatriculasMedicas`) e invocarla desde
      `PROFESIONALES_ONSELECTITEM` junto a `obtenerfechasatencion` (y agregar el `limpiarGrilla`
      correspondiente en `limpiardatos()`, que ya limpiaba `FECHADEATENCION_N` en el mismo lugar).
      De paso, se corrigió un bug preexistente en `FORM_SCRIPTS.js`: `modificarGrilla()` quedaba sin
      cerrar (la función seguiente se auto-anidaba dentro de ella al no haber `}` de cierre) —
      se cerró correctamente sin tocar su lógica.
- [x] 4.2 `crear_evento_control` para `btnAgregarMatricula`, `btnModificarMatricula` y
      `btnEliminarMatricula`, cada uno invocando el webservice correspondiente
      (`PROC_INS_MATRICULA_MEDICO`/`PROC_UPD_MATRICULA_MEDICO`/`PROC_DEL_MATRICULA_MEDICO`) y refrescando la
      grilla con `obtenermatriculasmedicas(CODPROFESIONAL)` al terminar, siguiendo el mismo patrón
      que `BTN_AGREGARFECHAS_CLICK`/`BTN_MODIFICAR_CLICK`/`BTN_ELIMINAR_CLICK`. Implementación real:
      `btnAgregarMatricula`/`btnModificarMatricula` abren el modal único `modalMatriculaProfesional`
      (poblado o vacío según corresponda, usando `FuncionesGrillas.seleccionado`/`obtenerFila` sobre
      `grillaMatriculasMedicas` para la fila a modificar); el propio modal tiene su botón interno
      `btnAceptarMatricula` que decide alta vs. modificación según si hay `COD_MATRICULA_MEDICO`
      cargado en el hidden `codMatriculaMedicoModal`, y es el que efectivamente llama a
      `PROC_INS_MATRICULA_MEDICO`/`PROC_UPD_MATRICULA_MEDICO`; `btnEliminarMatricula` sí llama
      directo a `PROC_DEL_MATRICULA_MEDICO` sin modal, igual que `BTN_ELIMINAR_CLICK`.
- [x] 4.3 `compilar_y_previsualizar` y verificar en frío releyendo `form.html`/`form.json` que los
      eventos nuevos quedaron asociados a los controles correctos.
- [x] 4.4 Modificar el evento `click` de `btnEliminarMatricula` (`crear_evento_control` sobre el
      evento ya existente) para envolver la llamada a `PROC_DEL_MATRICULA_MEDICO` en un
      `BSConfirm` previo — solo proceder con la baja si el usuario confirma.
      `compilar_y_previsualizar` + verificar en frío, y actualizar
      `playwright/specs/profesionales.spec.js` para aceptar el diálogo de confirmación en el paso
      de baja del test existente. Firma real de `BSConfirm(mensaje, onconfirm, oncancel)`
      confirmada leyendo su fuente en vivo (`BSConfirm.toString()`) antes de usarla. Se agregó
      además un test nuevo ("cancelar la confirmacion de baja no elimina la matricula") cubriendo
      el escenario "Baja cancelada" de specs.md — 3/3 tests en verde, corrido dos veces para
      descartar flakiness, sin data huérfana al terminar.

      **Bug de test encontrado en el camino** (no del código de producción): tras cancelar el
      confirm, la fila queda seleccionada (correcto), pero un segundo click sobre el checkbox de
      selección la deselecciona (toggle) en vez de mantenerla — el test de limpieza no debe
      re-clickear el checkbox antes de reintentar la baja.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): agregar casos en
      `playwright/specs/profesionales.spec.js` (crearlo si no existe) cubriendo alta, modificación
      y baja de una matrícula para un profesional de prueba, y que la grilla se recarga al cambiar
      de profesional seleccionado. **Corrido contra DESARROLLO real y en verde** (2/2, corrido dos
      veces seguidas para descartar flakiness) una vez que el desarrollador cargó un tipo de prueba
      en `TIPOS_MATRICULAS_MEDICOS` (`COD_TIPO_MATRICULA_MEDICO` 1, "MP"). El flujo completo
      alta→modificación→baja quedó cubierto en un solo test, más un test de render de la sección.
      Profesional de prueba: `COD_PROVEEDOR` 1073741826 (registro genérico ya existente en
      DESARROLLO, no se creó data nueva de profesional). Cada corrida limpia su propia fila al
      terminar (confirmado `MATRICULAS_MEDICOS` en 0 filas post-test).

      **Dos bugs reales encontrados y corregidos gracias a correr contra la instancia real** (no se
      habrían detectado con revisión de código sola):
      - `btnAceptarMatricula`: mandaba `null` explícito para `P_COD_PROVINCIA`/`P_COD_ESPECIALIDAD`
        cuando quedaban vacíos, y el webservice fallaba ("Input string was not in a correct
        format") — se corrigió a omitir la clave del parámetro cuando está vacío, siguiendo el
        mismo patrón ya usado en otro punto de este form (`actDatosProveedor`/`COD_SUCURSAL_*`).
      - La columna oculta `COD_MATRICULA_MEDICO` de la grilla tenía `CLAVE_PRIMARIA: 1` — pero
        `FuncionesGrillas.seleccionado()` devuelve ese valor como el índice que después
        `FuncionesGrillas.obtenerFila()` usa para indexar el array interno de DataTables (no como
        clave de negocio). Con `CLAVE_PRIMARIA` seteada, `seleccionado()` devolvía el valor real de
        `COD_MATRICULA_MEDICO` (ej. 8) en vez de la posición de fila, y `obtenerFila(id, 8)` quedaba
        fuera de rango en una grilla con pocas filas — modificar/eliminar fallaban en silencio
        apenas el generador superaba la cantidad de filas visibles. Se corrigió sacando
        `CLAVE_PRIMARIA`/`CLAVE_PRIMARIA_ABM` de esa columna (mismo patrón que ya usa
        `FECHADEATENCION_N`, que no marca ninguna columna como clave primaria).
- [x] 5.2 Testing con Claude in Chrome: **no disponible en esta sesión** (la tool no está en el
      entorno) — sustituido por correr y depurar el spec de Playwright directo contra la instancia
      real (mismo objetivo: validar el flujo contra datos reales antes de darlo por cerrado; de
      hecho fue ese proceso el que encontró los dos bugs de la task 5.1 y el de selección de la
      task 4.4). Queda sin ejercitar puntualmente "alta con Tipo repetido para el mismo
      profesional" — de bajo riesgo dado que `PROC_INS_MATRICULA_MEDICO` no tiene ningún chequeo
      de unicidad en su código. El desarrollador confirmó (2026-09-04) que la cobertura vía
      Playwright alcanza y que no hace falta Claude in Chrome para cerrar esta task.
- [x] 5.3 Verificación manual: el desarrollador confirmó (2026-09-04) que la grilla se ve
      correctamente alineada dentro de la ficha del profesional.

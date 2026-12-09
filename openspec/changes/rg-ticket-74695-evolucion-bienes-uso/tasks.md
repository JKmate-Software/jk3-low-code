# Tasks

## 1. Base de datos

- [ ] 1.1 Aplicar en DESARROLLO `db-scripts/evolucion_bienes_uso/pendientes/proc-list-evolucion-bienes-uso.sql`
  (`CREATE OR ALTER PROCEDURE PROC_LIST_EVOLUCION_BIENES_USO`, objeto nuevo, sin rollback). Verificar con
  `SELECT COUNT(*) FROM PROC_LIST_EVOLUCION_BIENES_USO('2025-12-31')` (devuelve filas, la última con
  `TIPO_FILA` 'T') y con `SELECT * FROM PROC_LIST_EVOLUCION_BIENES_USO(NULL)` (una fila con `RESULTADO` 0 y
  "Falta la fecha de corte.").
- [ ] 1.2 Pedir al desarrollador que aplique el mismo script a mano en `honduras-nueva-test` (base de testing,
  fuera del flujo de `db-scripts/`). Confirmado, verificar con `firebird-clientes` (solo `SELECT`) con corte
  `2026-09-30`:
  - Cuadrar los totales: la fila 'T' es igual a la suma de las filas 'S', y cada 'S' es igual a la suma de sus
    filas 'D'. `ORIGEN_CORTE` del total es igual a la suma de `PRECIO_COMPRA` de los bienes del cuadro no
    retirados.
  - Sección 2: unos 50 bienes con motivo "Baja sin fecha de baja con depreciación en el año", unos 92 "Activo
    con fecha de baja cargada" y los de "Sin valor de compra" (cantidades de la validación; pueden variar por
    el corte).
  - Elegir un bien de cada escenario de la spec (vigente anterior al año, alta en el año, retirado en el año,
    baja posterior al corte) y comparar sus importes con un `SELECT` directo sobre
    `BIENES_USO_DEPRECIACIONES`.
  - Medir el tiempo de respuesta (design.md, Risks). Si pasa de unos 10 s, revisar el plan antes de seguir.

## 2. Formulario y webservice

- [ ] 2.1 Crear el formulario `evolucion_bienes_uso` ("Evolución de bienes de uso"), no ABM, con
  `jkmate-form-catalogo` (`crear_formulario`). Módulo y categoría según design.md D1 (`listar_modulos_disponibles`,
  `listar_categorias_proceso`; si no es evidente, preguntar). Verificar que queda montado en
  `JK3-ADA/Forms/<codProceso>-evolucion_bienes_uso/` y anotar acá el `codProceso`.
- [ ] 2.2 Leer el `AGENTS.md` del formulario nuevo (skills, esquema de controles y eventos) antes de tocarlo.
- [ ] 2.3 `crear_webservice_desde_procedure` con `PROC_LIST_EVOLUCION_BIENES_USO`, linkeado al formulario.
  Verificar `reutilizado: false`, que figura en `dependencias/dependencias.json` y el nombre y tipo del
  parámetro en `PARAMS_METODOS_WEBSERV` (`P_FECHA_CORTE`, `Date`). Si difiere, anotarlo en design.md D6.

## 3. Controles y columnas (tools MCP)

- [ ] 3.1 `crear_control` `txtFechaCorte`: INPUT DATE2 (código según `listar_tipos_control`), título "Fecha de
  corte", `RESPONSIVE: col-md-3`.
- [ ] 3.2 `crear_control` `btnConsultar` (BUTTON, `<i class="fas fa-search"></i> Consultar`, `col-md-2`) y
  `btnExcel` (BUTTON, `<i class="fas fa-file-excel"></i> Descargar Excel`, `col-md-2`).
- [ ] 3.3 `crear_control` `GRILLA_EVOLUCION` y `GRILLA_REVISAR`: SELGRID (20), `RESPONSIVE: col-md-12`,
  títulos "Evolución de bienes de uso" y "Bienes a revisar".
- [ ] 3.4 `agregar_columna_grilla` en `GRILLA_EVOLUCION`, en este orden: `SUBGRUPO`, `COD_BIEN_USO`,
  `DESCRIPCION`, `ESTADO`, `FECHA_ALTA`, `FECHA_BAJA`, `VIDA_UTIL` (INPUT INT), `ORIGEN_INICIAL`,
  `ORIGEN_ALTAS`, `ORIGEN_RETIROS`, `ORIGEN_CORTE`, `DEP_INICIAL`, `DEP_ANIO`, `DEP_RETIROS`, `DEP_CORTE`,
  `VALOR_NETO`, con los títulos de design.md D6. Las nueve de importe como INPUT TEXT con `CLASE: jk_Numero`.
- [ ] 3.5 `agregar_columna_grilla` en `GRILLA_REVISAR`: `MOTIVO_REVISION` ("Motivo") y las mismas columnas de
  3.4, con los mismos tipos y clases.
- [ ] 3.6 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html`: los
  cinco controles con tipo y `RESPONSIVE`, las columnas de las dos grillas en orden, `jk_Numero` en las de
  importe y ninguna con `jk_Moneda`. Si `crear_control` dio "No se obtuvo ID", completar con `modificar_control`.

## 4. Eventos

- [ ] 4.1 `crear_evento_formulario` `SCRIPT` con: `obtenerFechaCorte()` (valida y devuelve `YYYY-MM-DD` o avisa
  "Ingrese la fecha de corte."), `consultarEvolucion(onDatos)` (llama a `PROC_LIST_EVOLUCION_BIENES_USO` con un
  objeto de parámetros propio, `BSAlert` en `callbackError`, en `RESULTADO` distinto de 1 y con respuesta vacía
  "No hay bienes de uso para la fecha de corte."), `mostrarEvolucion(resultados)` (filtra por `SECCION` y llena
  las dos grillas sin reordenar) y `exportarEvolucionExcel(resultados, fechaCorte)` (design.md D7). Releer en
  frío el `.js` generado.
- [ ] 4.2 `crear_evento_formulario` `onLoad`: `txtFechaCorte` = 31/12 del año anterior
  (`moment().subtract(1, 'year').endOf('year')`) e inicializar `GRILLA_EVOLUCION` y `GRILLA_REVISAR` vacías con
  `FuncionesGrillas.llenarGrillaConPost(id, [], ...)`.
- [ ] 4.3 `crear_evento_control` `click` de `btnConsultar` (llama `consultarEvolucion(mostrarEvolucion)`) y de
  `btnExcel` (llama `consultarEvolucion` con `exportarEvolucionExcel`). Antes, verificar que `click` figura en
  `relaciones_controles` del tipo BUTTON en `skills/esquema-eventos.json`.
- [ ] 4.4 `crear_evento_columna_grilla` `ONPINTARCELDA` en `FECHA_ALTA` y `FECHA_BAJA` de las dos grillas:
  `if (valor) return moment(valor).format("DD/MM/YYYY");` y `return valor;` (EVT-03). Antes, verificar el
  evento en `relaciones_controles` de la columna.
- [ ] 4.5 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en `form.html` que `SCRIPT`, `onLoad`,
  los dos `click` y los `ONPINTARCELDA` quedaron compilados.

## 5. Verificación funcional (DESARROLLO)

- [ ] 5.1 Al abrir: `txtFechaCorte` = 31/12 del año anterior y las dos grillas vacías, con encabezado y scroll
  horizontal.
- [ ] 5.2 Sin fecha: `btnConsultar` y `btnExcel` muestran "Ingrese la fecha de corte." y no llaman al webservice.
- [ ] 5.3 Corte 31/12/2025: `GRILLA_EVOLUCION` muestra bienes, subtotales y total en el orden del SP, con la
  misma cantidad de filas que `SELECT COUNT(*) FROM PROC_LIST_EVOLUCION_BIENES_USO('2025-12-31') WHERE SECCION = 1`;
  `GRILLA_REVISAR`, las de `SECCION = 2`. Fechas en DD/MM/YYYY y vacías donde no hay.
- [ ] 5.4 `btnExcel` con corte 31/12/2025: se descarga `evolucion_bienes_uso_20251231.xlsx` con las hojas
  "Evolucion" y "A revisar" y la misma cantidad de filas que 5.3.
- [ ] 5.5 Corte anterior a todas las altas (p. ej. 01/01/1990): aparece "No hay bienes de uso para la fecha de
  corte." y no se descarga nada.

## Testing automatizado (Playwright)

- [ ] T.1 Agregar `evolucion_bienes_uso` (con su `codProcesoSistema` y módulo) a `playwright/formularios.json`:
  lo cubre el smoke genérico (`playwright/specs/_smoke.spec.js`), sin spec puntual. Correr
  `npm test -- -g "evolucion_bienes_uso"` y registrar el resultado.

## Testing con Claude in Chrome

- Si la extensión está conectada: ejercitar el grupo 5 (consulta, descarga, `typeof XLSX`, consola sin errores
  propios). Si no, usar un script Playwright descartable con los helpers del proyecto, y borrarlo al terminar.

## Verificación manual

- Abrir el `.xlsx` en Excel: encabezados legibles y columnas de importe que suman (no son texto). Requiere
  confirmación del desarrollador, con captura o descripción de lo visto.

## Workflow follow-up

- Antes de publicar en Honduras: confirmar en la base del cliente (`firebird-clientes`, solo lectura) que
  `ESTADOS_BIENES_USO` sigue con 4 = GASTO, y llevar el SP con la migración del archive.
- Enviar el formulario al VCS con `jkmate-form-checkout` y archivar con `jkmate-archive`.

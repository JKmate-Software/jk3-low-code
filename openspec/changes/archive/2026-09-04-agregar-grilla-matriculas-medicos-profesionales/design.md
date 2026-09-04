## Context

`abm/profesionales` (`COD_PROCESO_SISTEMA` 1000010203) ya resuelve un problema estructuralmente
idéntico para los horarios de atención: una grilla hija (`FECHASDEATENCION`) atada al profesional
seleccionado (`CODPROFESIONAL`, cargado en `PROFESIONALES_ONSELECTITEM`), con botones de
alta/modificación/baja que abren un modal y webservices dedicados (`Get_Horarios_Medicos`,
`insHorariosProveedores`, `Det_Horarios_Medicos`, `PROC_DEL_HORARIO_PROV`) que refrescan la grilla
al terminar. Ver proposal.md - Why para el motivo del change.

`MATRICULAS_MEDICOS` ya existe (creada por el desarrollador) con `COD_MEDICO` → `PROVEEDORES.COD_PROVEEDOR`,
`COD_TIPO_MATRICULA_MEDICO` → `TIPOS_MATRICULAS_MEDICOS` (vacía, sin ABM propio todavía),
`COD_PROVINCIA` → `PROVINCIAS` (nullable) y `COD_ESPECIALIDAD` → `SUBCATEGORIAS_PROVEEDORES`
(nullable). No tiene generador/trigger de autonumeración para su PK `COD_MATRICULA_MEDICO`.

## Goals / Non-Goals

**Goals:**
- Calcar el patrón ya probado de `FECHASDEATENCION` para minimizar sorpresas: mismo tipo de evento
  disparador, mismo estilo de botones+modal, mismo criterio de refresco post-CRUD.
- Reusar catálogos ya expuestos en el sistema (`PROC_GET_PROVINCIAS`) y `PROC_GET_ESPECIALIDADES`
  del propio formulario en vez de duplicar SPs. El control `especialidad` ya existente
  (`COD_PROCESO_SISTEMA_CONTROL` 10001859) llama a `PROC_GET_ESPECIALIDADES(13)`, pero ese `13` es
  específico de ese control (filtra una subcategoría puntual) — el combo de este change
  (`especialidadMatriculaModal`) necesita `PROC_GET_ESPECIALIDADES(1)`, no el mismo parámetro.

**Non-Goals:**
- ABM de `TIPOS_MATRICULAS_MEDICOS` (alta/baja/modificación de los tipos) — change aparte.
- Cargar datos de prueba en `TIPOS_MATRICULAS_MEDICOS` — lo hace el desarrollador manualmente
  después de este change.
- Cualquier validación o constraint de unicidad sobre tipo+provincia — decisión explícita de
  permitir duplicados.
- Agregar confirmación (`BSConfirm`) a `BTN_ELIMINAR_CLICK` de `FECHADEATENCION_N` (horarios) —
  aunque ese botón tampoco la pide, retrofitear ese patrón existente queda fuera de este change.

## Decisions

**Nombres concretos** (para que la implementación y los specs no diverjan):

| Elemento | Nombre |
|---|---|
| Grilla | `grillaMatriculasMedicas` |
| Botones | `btnAgregarMatricula`, `btnModificarMatricula`, `btnEliminarMatricula` |
| Modal alta/edición | `modalMatriculaProfesional` |
| SP lectura por profesional | `PROC_GET_MATRICULAS_MEDICO` (param `COD_MEDICO`) |
| SP alta | `PROC_INS_MATRICULA_MEDICO` |
| SP modificación | `PROC_UPD_MATRICULA_MEDICO` |
| SP baja | `PROC_DEL_MATRICULA_MEDICO` |
| SP lectura catálogo tipos | `PROC_GET_TIPOS_MATRICULAS_MED` (29 car., sin parámetros — `PROC_GET_TIPOS_MATRICULAS_MEDICOS` pasa el límite de 31 caracteres de Firebird 3) |
| Generador PK | `GEN_MATRICULAS_MEDICOS` |
| Trigger autonumeración | `MATRICULAS_MEDICOS_BI` (`BEFORE INSERT`) |

Los SPs de alta/modificación/baja siguen el contrato `RESULTADO`/`MENSAJE_ERROR` de
`firebird-conventions`. Los webservices se crean con `crear_webservice_desde_procedure` a partir de
cada SP (mismo nombre) y se linkean al formulario.

**Combo de Tipo de matrícula con SP propio, aunque el ABM no exista todavía**: el combo necesita
leer `TIPOS_MATRICULAS_MEDICOS` independientemente de quién administre esos datos, así que
`PROC_GET_TIPOS_MATRICULAS_MEDICOS` es de solo lectura y se crea en este change. El ABM de
administración (altas/bajas de tipos) es un problema aparte y no bloquea esto — el combo
simplemente aparece sin opciones hasta que se cargue la semilla.

**Carga on-select en vez de un evento propio de la grilla**: igual que `obtenerfechasatencion`, la
carga de `grillaMatriculasMedicas` se agrega dentro de `PROFESIONALES_ONSELECTITEM` (nueva función
`obtenermatriculasmedicas(CODPROFESIONAL)` en `FORM_SCRIPTS`), no en un evento propio de la grilla —
consistente con cómo ya se resuelve el resto de la ficha del profesional.

**Ubicación en la ficha**: el bloque nuevo (`HTMLBOX` header "Matrículas:" + `grillaMatriculasMedicas`)
va con `COD_PROCESO_SIST_CONTROL_PADRE: 0` y `ORDEN` entre 13 y 14 — es decir, entre el último campo
de "Datos del Profesional" (`cedula`, `ORDEN` 13) y el header "Días de Atención:" (`ORDEN` 14).
Se agrupa así con el resto de datos de identidad/credencial del profesional (especialidad, tipo de
médico, N° de documento) en vez de con las secciones de agenda ("Días de Atención"/"Licencias
/Vacaciones") que están más abajo.

**Columna oculta de PK sin `CLAVE_PRIMARIA` marcada**: la columna oculta `COD_MATRICULA_MEDICO` de
`grillaMatriculasMedicas` se crea con `CLAVE_PRIMARIA: 0`/`CLAVE_PRIMARIA_ABM: 0`, aunque contenga
la PK real de la fila. Contraintuitivo pero necesario: `FuncionesGrillas.seleccionado(id)` devuelve
el valor `_valores` de la fila, que después `FuncionesGrillas.obtenerFila(id, valor)` usa como
**índice posicional** dentro del array interno de DataTables (no como clave de negocio) — si se
marca `CLAVE_PRIMARIA`, `_valores` pasa a ser el valor real de la PK (ej. `COD_MATRICULA_MEDICO=8`),
que como índice de array queda fuera de rango en cuanto el generador supera la cantidad de filas
visibles, y `obtenerFila` devuelve `undefined` en silencio. `FECHADEATENCION_N` (el grid de
referencia de este mismo formulario) tampoco marca ninguna columna como `CLAVE_PRIMARIA` — se
sigue ese mismo patrón acá. Encontrado corriendo el spec de Playwright de la sección 5 contra la
instancia real (ver tasks.md 5.1), no por revisión de código.

**Sin constraint de unicidad**: alternativa considerada fue agregar `UNIQUE (COD_MEDICO,
COD_TIPO_MATRICULA_MEDICO, COD_PROVINCIA)` para evitar cargas duplicadas por error. Se descarta
porque el desarrollador confirmó que repetir tipo+provincia es un caso válido (ej. renovaciones o
múltiples matrículas por especialidad dentro de la misma provincia).

**Confirmación antes de eliminar**: `btnEliminarMatricula` pide confirmación explícita
(`BSConfirm`) antes de invocar `PROC_DEL_MATRICULA_MEDICO` — blinda contra un click accidental
sobre el botón. Es una mejora deliberada sobre el patrón de referencia: `BTN_ELIMINAR_CLICK` de
`FECHADEATENCION_N` (horarios) no pide confirmación, pero acá el desarrollador la pidió
explícitamente (ver Non-Goals: retrofitear esa confirmación en `FECHADEATENCION_N` queda fuera de
este change).

## Risks / Trade-offs

- [Combo de Tipo de matrícula vacío hasta que se cargue la semilla] → aceptado: el desarrollador
  carga los datos de prueba manualmente después de este change; no bloquea la funcionalidad de
  alta/edición en sí (el campo Tipo queda sin opciones hasta entonces, comportamiento esperado).
- [Sin validación de duplicados tipo+provincia] → aceptado explícitamente por el desarrollador; si
  en el futuro se detecta que era necesario, se agrega en un change aparte (afecta specs).

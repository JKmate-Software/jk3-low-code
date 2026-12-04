# Administrador de proyectos JK3: modelo de datos

> Relevado el 2026-11-26. Estructura (PK, FK, columnas) y código de SP: **PLENITEST (DESARROLLO)**.
> Uso real: base **Colombia** (`COLOMBIAF3-202610050300`, copia local de solo lectura), que tiene un
> proyecto cargado de punta a punta. PLENITEST casi no tiene datos. Ninguna columna tiene descripción
> (`RDB$DESCRIPTION`) en ninguna de las dos bases.

## Visión general

El módulo tiene tres capas. Cada capa copia la clave de la anterior y le agrega datos propios:

1. **Plantillas (`*_MODELOS`)**: catálogo reutilizable de módulos, tareas, actividades, qué actividades
   lleva cada tarea, dependencias entre ellas y documentos de referencia. No depende de ningún proyecto.
2. **Planificación del proyecto (`PROYECTOS_*`)**: un proyecto concreto de un cliente toma pares
   tarea + actividad del catálogo y les asigna fechas, área, proceso, responsables, participantes,
   dependencias y documentos.
3. **Ejecución por sprints (`PROYECTOS_SPRINTS`, `SPRINTS_*`)**: el proyecto se divide en sprints y cada
   tarea-actividad planificada se programa en uno o varios sprints, con duración estimada/real, horario,
   estado y participantes.

La unidad de trabajo en todo el modelo es el par **tarea + actividad** (`COD_TAREA`, `COD_ACTIVIDAD`): la
*tarea* es el qué (p. ej. "Implementar facturación") y la *actividad* el tipo de trabajo (p. ej. análisis,
desarrollo, capacitación).

## Diagrama entidad-relación

Solo se muestran las claves y las columnas que definen relaciones; el detalle de columnas está más abajo.
Las líneas punteadas son relaciones que la base **no** valida con FK (por convención o por error, ver
"Observaciones").

```mermaid
erDiagram
    %% ---------- Catálogos ----------
    MODULOS_MODELOS {
        INTEGER COD_MODULO PK
        VARCHAR NOMBRE_MODULO
    }
    ACTIVIDADES_MODELOS {
        INTEGER COD_ACTIVIDAD PK
        VARCHAR NOMBRE_ACTIVIDAD
    }
    VERTICALES_JKMATE {
        INTEGER COD_VERTICAL PK
        VARCHAR NOMBRE_VERTICAL
    }
    AREAS_PROYECTOS {
        INTEGER COD_AREA PK
        VARCHAR NOMBRE_AREA
    }
    PROCESOS_PROYECTOS {
        INTEGER COD_PROCESO_PROYECTO PK
        VARCHAR NOMBRE
    }
    USUARIOS {
        INTEGER COD_USUARIO PK
    }
    AGENDA_EVENTOS {
        INTEGER COD_AGENDA PK
    }

    %% ---------- Plantillas ----------
    TAREAS_MODELOS {
        INTEGER COD_TAREA PK
        VARCHAR NOMBRE_TAREA
        INTEGER COD_MODULO FK
    }
    TAREAS_ACTIVIDADES_MODELOS {
        INTEGER COD_TAREA PK,FK
        INTEGER COD_ACTIVIDAD PK,FK
        INTEGER DURACION_ESTIMADA
    }
    TAREAS_DEPENDENC_MODELOS {
        INTEGER COD_TAREA PK,FK
        INTEGER COD_ACTIVIDAD PK,FK
        INTEGER DEPEND_COD_TAREA PK,FK
        INTEGER DEPEND_COD_ACTIVIDAD PK,FK
    }
    TAREAS_DOCS_MODELOS {
        INTEGER COD_TAREA PK,FK
        INTEGER COD_DOCUMENTO PK
    }
    VERTICALES_TAREAS {
        INTEGER COD_VERTICAL PK,FK
        INTEGER COD_TAREA PK,FK
    }

    %% ---------- Proyecto ----------
    PROYECTOS {
        INTEGER COD_PROYECTO PK
        VARCHAR NOMBRE_PROYECTO
        INTEGER COD_CLIENTE
        VARCHAR ESTADO_PROYECTO
    }
    PROYECTOS_MODULOS {
        INTEGER COD_PROYECTO PK,FK
        INTEGER COD_MODULO PK,FK
        INTEGER COD_USUARIO_RESP_JKMATE FK
        INTEGER COD_USUARIO_DUENO_CLIENTE FK
    }
    PROYECTOS_VERTICALES {
        INTEGER COD_PROYECTO PK,FK
        INTEGER COD_VERTICAL PK,FK
    }
    PROYECTOS_TAREAS_ACTIVIDADES {
        INTEGER COD_PROYECTO PK,FK
        INTEGER COD_TAREA PK,FK
        INTEGER COD_ACTIVIDAD PK,FK
        INTEGER COD_AREA_PROYECTO FK
        INTEGER COD_PROCESO_PROYECTO FK
        INTEGER COD_USUARIO_RESPONSABLE_JK FK
        INTEGER COD_USUARIO_RESPONSABLE_EMP FK
    }
    PROYECTOS_TAREAS_ACTIVI_USUAR {
        INTEGER COD_PROYECTO PK,FK
        INTEGER COD_TAREA PK,FK
        INTEGER COD_ACTIVIDAD PK,FK
        INTEGER COD_USUARIO PK,FK
        CHAR TIPO_PARTITIPACION PK
    }
    PROYECTOS_TAREAS_DEPEND {
        INTEGER COD_PROYECTO PK,FK
        INTEGER COD_TAREA PK,FK
        INTEGER COD_ACTIVIDAD PK,FK
        INTEGER DEPEND_COD_PROYECTO PK,FK
        INTEGER DEPEND_COD_TAREA PK,FK
        INTEGER DEPEND_COD_ACTIVIDAD PK,FK
    }
    PROYECTOS_TAREAS_DOCS {
        INTEGER COD_PROYECTO PK,FK
        INTEGER COD_TAREA PK,FK
        INTEGER COD_DOCUMENTO PK
    }

    %% ---------- Sprints ----------
    PROYECTOS_SPRINTS {
        INTEGER COD_SPRINT PK
        INTEGER COD_PROYECTO FK
        INTEGER COD_AGENDA FK
        VARCHAR ESTADO
    }
    SPRINTS_TAREAS_ACTIVIDADES {
        INTEGER COD_PROYECTO PK,FK
        INTEGER COD_SPRINT PK,FK
        INTEGER COD_TAREA PK,FK
        INTEGER COD_ACTIVIDAD PK,FK
        VARCHAR ESTADO
        INTEGER COD_AGENDA
    }
    SPRINTS_TAREAS_ACTIVI_USUARIOS {
        INTEGER COD_PROYECTO PK,FK
        INTEGER COD_SPRINT PK,FK
        INTEGER COD_TAREA PK,FK
        INTEGER COD_ACTIVIDAD PK,FK
        INTEGER COD_USUARIO PK,FK
        CHAR TIPO_PARTITIPACION PK
    }

    %% ---------- Relaciones: plantillas ----------
    MODULOS_MODELOS ||--o{ TAREAS_MODELOS : "agrupa"
    TAREAS_MODELOS ||--o{ TAREAS_ACTIVIDADES_MODELOS : "lleva"
    ACTIVIDADES_MODELOS ||--o{ TAREAS_ACTIVIDADES_MODELOS : "tipo"
    TAREAS_MODELOS ||--o{ TAREAS_DEPENDENC_MODELOS : "tarea / tarea previa"
    ACTIVIDADES_MODELOS ||--o{ TAREAS_DEPENDENC_MODELOS : "actividad / actividad previa"
    TAREAS_ACTIVIDADES_MODELOS ||..o{ TAREAS_DEPENDENC_MODELOS : "sin FK compuesta"
    TAREAS_MODELOS ||--o{ TAREAS_DOCS_MODELOS : "documenta"
    VERTICALES_JKMATE ||--o{ VERTICALES_TAREAS : ""
    TAREAS_MODELOS ||--o{ VERTICALES_TAREAS : ""

    %% ---------- Relaciones: proyecto ----------
    PROYECTOS ||--o{ PROYECTOS_MODULOS : ""
    MODULOS_MODELOS ||--o{ PROYECTOS_MODULOS : ""
    USUARIOS ||--o{ PROYECTOS_MODULOS : "resp. JKmate / dueño cliente"
    PROYECTOS ||--o{ PROYECTOS_VERTICALES : ""
    VERTICALES_JKMATE ||--o{ PROYECTOS_VERTICALES : ""
    PROYECTOS ||--o{ PROYECTOS_TAREAS_ACTIVIDADES : "planifica"
    TAREAS_MODELOS ||--o{ PROYECTOS_TAREAS_ACTIVIDADES : ""
    ACTIVIDADES_MODELOS ||--o{ PROYECTOS_TAREAS_ACTIVIDADES : ""
    TAREAS_ACTIVIDADES_MODELOS ||..o{ PROYECTOS_TAREAS_ACTIVIDADES : "sin FK compuesta"
    AREAS_PROYECTOS ||--o{ PROYECTOS_TAREAS_ACTIVIDADES : ""
    PROCESOS_PROYECTOS ||--o{ PROYECTOS_TAREAS_ACTIVIDADES : ""
    USUARIOS ||--o{ PROYECTOS_TAREAS_ACTIVIDADES : "resp. JK / resp. empresa"
    PROYECTOS_TAREAS_ACTIVIDADES ||..o{ PROYECTOS_TAREAS_ACTIVI_USUAR : "sin FK compuesta"
    USUARIOS ||--o{ PROYECTOS_TAREAS_ACTIVI_USUAR : "participa"
    PROYECTOS ||--o{ PROYECTOS_TAREAS_ACTIVI_USUAR : "FK_PTAU_PROYECTOS"
    PROYECTOS_TAREAS_ACTIVIDADES ||--o{ PROYECTOS_TAREAS_DEPEND : "depende de (x2)"
    PROYECTOS ||--o{ PROYECTOS_TAREAS_DOCS : ""
    TAREAS_MODELOS ||--o{ PROYECTOS_TAREAS_DOCS : ""

    %% ---------- Relaciones: sprints ----------
    PROYECTOS ||--o{ PROYECTOS_SPRINTS : "se divide en"
    AGENDA_EVENTOS ||--o| PROYECTOS_SPRINTS : ""
    PROYECTOS_SPRINTS ||--o{ SPRINTS_TAREAS_ACTIVIDADES : "programa"
    PROYECTOS_TAREAS_ACTIVIDADES ||--o{ SPRINTS_TAREAS_ACTIVIDADES : "se ejecuta en"
    SPRINTS_TAREAS_ACTIVIDADES ||..o{ SPRINTS_TAREAS_ACTIVI_USUARIOS : "sin FK compuesta"
    PROYECTOS_SPRINTS ||--o{ SPRINTS_TAREAS_ACTIVI_USUARIOS : ""
    USUARIOS ||--o{ SPRINTS_TAREAS_ACTIVI_USUARIOS : "participa"
    PROYECTOS ||--o{ SPRINTS_TAREAS_ACTIVI_USUARIOS : "FK_STAU_PROYECTOS"
```

## Tablas

Tipos: `INTEGER`, `VARCHAR(n)`, `CHAR(n)`, `DATE`, `TIMESTAMP`, `BLOB` texto, `NUMERIC` (con la escala
indicada). PK en **negrita**. Todas las FK son `ON DELETE RESTRICT`: no se puede borrar un padre con hijos.

### Catálogos

| Tabla | Columnas | Uso |
|---|---|---|
| `MODULOS_MODELOS` | **COD_MODULO**, NOMBRE_MODULO VARCHAR(100) | Módulo del sistema (contabilidad, ventas…) que agrupa tareas modelo. Generador por trigger `CRE_MODULOS_MODELOS`. |
| `ACTIVIDADES_MODELOS` | **COD_ACTIVIDAD**, NOMBRE_ACTIVIDAD VARCHAR(100) | Tipo de trabajo que se hace sobre una tarea. Trigger `CRE_ACTIVIDADES_MODELOS`. |
| `VERTICALES_JKMATE` | **COD_VERTICAL**, NOMBRE_VERTICAL VARCHAR(100) | Vertical de negocio de JKmate (rubro). Trigger `CRE_VERTICALES_JKMATE`. |
| `AREAS_PROYECTOS` | **COD_AREA**, NOMBRE_AREA VARCHAR(100) | Área del cliente a la que pertenece una tarea-actividad del proyecto. Trigger `CRE_AREAS_PROYECTOS`. |
| `PROCESOS_PROYECTOS` | **COD_PROCESO_PROYECTO**, NOMBRE VARCHAR(100) NOT NULL, OBSERVACIONES BLOB | Proceso de negocio del cliente al que se asocia una tarea-actividad. Trigger `CRE_PROCESOS_PROYECTOS`. |
| `USUARIOS` | (tabla general del sistema) | Responsables y participantes. Los SP muestran `USUARIOS.ALIAS`. |
| `AGENDA_EVENTOS` | (tabla general del sistema) | Evento de agenda asociado a un sprint. |

### Capa 1: plantillas

| Tabla | Columnas | Uso |
|---|---|---|
| `TAREAS_MODELOS` | **COD_TAREA**, NOMBRE_TAREA VARCHAR(100), COD_MODULO → `MODULOS_MODELOS` | Catálogo de tareas reutilizables. Trigger `CRE_TAREAS_MODELOS`. |
| `TAREAS_ACTIVIDADES_MODELOS` | **COD_TAREA** → `TAREAS_MODELOS`, **COD_ACTIVIDAD** → `ACTIVIDADES_MODELOS`, DURACION_ESTIMADA INTEGER | Qué actividades lleva cada tarea modelo y cuánto se estima cada una. Es la "receta" de la tarea. |
| `TAREAS_DEPENDENC_MODELOS` | **COD_TAREA**, **COD_ACTIVIDAD**, **DEPEND_COD_TAREA**, **DEPEND_COD_ACTIVIDAD** (las cuatro con FK simple a su catálogo) | Precedencia en la plantilla: la tarea-actividad (COD_TAREA, COD_ACTIVIDAD) depende de (DEPEND_COD_TAREA, DEPEND_COD_ACTIVIDAD). |
| `TAREAS_DOCS_MODELOS` | **COD_TAREA** → `TAREAS_MODELOS`, **COD_DOCUMENTO**, TIPO_ARCH_DOCUMENTO VARCHAR(20), FUNCION_DOCUMENTO VARCHAR(40), URL_UBICACION VARCHAR(1000) | Documentos de referencia de una tarea modelo (manual, plantilla…), guardados como URL. |
| `VERTICALES_TAREAS` | **COD_VERTICAL** → `VERTICALES_JKMATE`, **COD_TAREA** → `TAREAS_MODELOS` | Qué tareas modelo aplican a cada vertical. |

### Capa 2: planificación del proyecto

| Tabla | Columnas | Uso |
|---|---|---|
| `PROYECTOS` | **COD_PROYECTO**, NOMBRE_PROYECTO VARCHAR(200), COD_CLIENTE, NOMBRE_CLIENTE VARCHAR(200), COD_USUARIO_LIDER_CLIENTE, COD_USUARIO_LIDER_JKMATE, COD_USUARIO_FUNCIONAL_CLIENTE, COD_USUARIO_FUNCIONAL_JKMATE, COD_USUARIO_TECNICO_CLIENTE, COD_USUARIO_TECNICO_JKMATE, FECHA_INICIO_ESTIMADA, FECHA_FIN_ESTIMADA, DURACION_ESTIMADA INTEGER, ESTADO_PROYECTO VARCHAR(20), PORCENT_AVANCE NUMERIC(…,3) | Cabecera del proyecto: cliente, tres pares de referentes (líder, funcional y técnico, del lado cliente y del lado JKmate), fechas estimadas, estado y avance. Trigger `CRE_PROYECTOS`. **Ninguna** de las columnas de usuario ni COD_CLIENTE tiene FK. |
| `PROYECTOS_MODULOS` | **COD_PROYECTO** → `PROYECTOS`, **COD_MODULO** → `MODULOS_MODELOS`, COD_USUARIO_RESP_JKMATE → `USUARIOS`, COD_USUARIO_DUENO_CLIENTE → `USUARIOS` | Módulos que abarca el proyecto, con responsable JKmate y dueño del lado cliente por módulo. |
| `PROYECTOS_VERTICALES` | **COD_PROYECTO** → `PROYECTOS`, **COD_VERTICAL** → `VERTICALES_JKMATE` | Verticales del proyecto. |
| `PROYECTOS_TAREAS_ACTIVIDADES` | **COD_PROYECTO** → `PROYECTOS`, **COD_TAREA** → `TAREAS_MODELOS`, **COD_ACTIVIDAD** → `ACTIVIDADES_MODELOS`, FECHA_INICIO, FECHA_FIN, PORCENT_AVANCE NUMERIC(…,2), COD_AREA_PROYECTO → `AREAS_PROYECTOS`, COD_PROCESO_PROYECTO → `PROCESOS_PROYECTOS`, ENTORNO CHAR(30), COD_USUARIO_RESPONSABLE_JK → `USUARIOS`, COD_USUARIO_RESPONSABLE_EMP → `USUARIOS` | **Tabla central.** Cada tarea-actividad que el proyecto va a ejecutar, con fechas, avance, área, proceso, entorno y un responsable de JKmate y otro de la empresa cliente. |
| `PROYECTOS_TAREAS_ACTIVI_USUAR` | **COD_PROYECTO**, **COD_TAREA** → `TAREAS_MODELOS`, **COD_ACTIVIDAD** → `ACTIVIDADES_MODELOS`, **COD_USUARIO** → `USUARIOS`, **TIPO_PARTITIPACION** CHAR(30) | Participantes de una tarea-actividad del proyecto y su rol. Un usuario puede tener varios roles en la misma tarea-actividad (el tipo es parte de la PK). |
| `PROYECTOS_TAREAS_DEPEND` | **COD_PROYECTO**, **COD_TAREA**, **COD_ACTIVIDAD**, **DEPEND_COD_PROYECTO**, **DEPEND_COD_TAREA**, **DEPEND_COD_ACTIVIDAD**; FK compuestas a `PROYECTOS_TAREAS_ACTIVIDADES` para ambos lados | Precedencia real dentro del proyecto. Incluye `DEPEND_COD_PROYECTO`, así que el modelo admite dependencias **entre proyectos**. Es la única tabla con FK compuesta correcta a la tarea-actividad del proyecto. |
| `PROYECTOS_TAREAS_DOCS` | **COD_PROYECTO** → `PROYECTOS`, **COD_TAREA** → `TAREAS_MODELOS`, **COD_DOCUMENTO**, TIPO_ARCHIVO_DOC VARCHAR(20), FUNCION_DOCUMENTO VARCHAR(40), URL_UBICACION VARCHAR(1000) | Documentos de una tarea en un proyecto (a nivel tarea, no actividad). Trigger `CRE_PROYECTOS_TAREAS_DOCS`. |

### Capa 3: ejecución por sprints

| Tabla | Columnas | Uso |
|---|---|---|
| `PROYECTOS_SPRINTS` | **COD_SPRINT**, COD_PROYECTO → `PROYECTOS`, FECHA_INICIO, FECHA_FIN, ESTADO VARCHAR(20), DESCRIPCION VARCHAR(100), OBSERVACIONES BLOB, COD_AGENDA → `AGENDA_EVENTOS` | Sprint (iteración con fecha de inicio y fin) de un proyecto, opcionalmente vinculado a un evento de agenda. Trigger `CRE_PROYECTOS_SPRINTS`. La PK es solo COD_SPRINT: el código es global, no por proyecto. |
| `SPRINTS_TAREAS_ACTIVIDADES` | **COD_PROYECTO**, **COD_SPRINT** → `PROYECTOS_SPRINTS`, **COD_TAREA**, **COD_ACTIVIDAD** (FK compuesta a `PROYECTOS_TAREAS_ACTIVIDADES`), DURACION_ESTIMADA INTEGER, DURACION_REAL INTEGER, ESTADO VARCHAR(20), FECHA_INICIO, FECHA_FIN, HORA_INICIO TIMESTAMP, HORA_FIN TIMESTAMP, OBSERVACIONES BLOB, DESCRIPCION VARCHAR(100), COD_AGENDA (sin FK) | Programación de una tarea-actividad planificada dentro de un sprint: estimado vs real, estado y horario. Una tarea-actividad puede repartirse en varios sprints. |
| `SPRINTS_TAREAS_ACTIVI_USUARIOS` | **COD_PROYECTO**, **COD_SPRINT** → `PROYECTOS_SPRINTS`, **COD_TAREA** → `TAREAS_MODELOS`, **COD_ACTIVIDAD** → `ACTIVIDADES_MODELOS`, **COD_USUARIO** → `USUARIOS`, **TIPO_PARTITIPACION** CHAR(30) | Participantes de una tarea-actividad en un sprint puntual (análogo a `PROYECTOS_TAREAS_ACTIVI_USUAR`, pero por sprint). |

## Flujo funcional deducido

1. Se arma el catálogo: módulos, actividades, tareas modelo, sus actividades con duración estimada,
   dependencias, documentos y verticales.
2. Se da de alta el `PROYECTO` del cliente con sus referentes, módulos (`PROYECTOS_MODULOS`) y verticales.
3. Se eligen las tareas-actividades del proyecto: `PROC_GET_TAREAS_ACTIV_PARA_PRJ` ofrece los pares
   tarea × actividad que el proyecto todavía no tiene. Al agregarlos se completa área, proceso, entorno y
   responsables (`PROYECTOS_TAREAS_ACTIVIDADES`), y después participantes
   (`PROC_GET_USUA_ACTIV_PARA_PRJ` → `PROYECTOS_TAREAS_ACTIVI_USUAR`), dependencias
   (`PROC_GET_TAREAS_ACTIV_DEPEND` → `PROYECTOS_TAREAS_DEPEND`) y documentos (`PROYECTOS_TAREAS_DOCS`).
4. Se crean los sprints y se asigna cada tarea-actividad a uno o más (`PROC_GET_SPRINT_PARA_PRJ` →
   `SPRINTS_TAREAS_ACTIVIDADES`), con participantes por sprint.
5. Seguimiento: `PROC_GET_TAREAS_ACTIV_X_PRJ` lista las tareas-actividades del proyecto con filtros por
   módulo, área, proceso, actividad, usuario responsable, rango de fechas y sprint. Muestra el **último
   sprint** (`MAX(COD_SPRINT)`) en el que se programó cada una.

## Uso real (base Colombia)

Hay un solo proyecto: **"Jardines de Paz"** (`COD_PROYECTO` 1), la implementación del sistema en el
cliente, con sprints entre agosto de 2014 y junio de 2015. En la práctica el módulo se usó para seguir
la **implementación y las capacitaciones**, no el desarrollo de software.

| Tabla | Filas | Qué muestran los datos |
|---|---:|---|
| `PROYECTOS` | 1 | Solo el nombre: cliente, referentes, fechas, estado y avance en `NULL`. La cabecera no se usó. |
| `MODULOS_MODELOS` | 12 | Central, Ventas, Compras, Contabilidad, Fondos, Funeraria, General, Parque, Personal, Servicios Sociales, Stock, Estadísticas. |
| `ACTIVIDADES_MODELOS` | 5 | Capacitación, Desarrollo, Ingreso de Datos, Validación, Relevamiento. |
| `TAREAS_MODELOS` | 492 | Funcionalidades del sistema a implementar ("Ingreso de ventas", "Apertura de Cajas", "Retenciones de IVA"…), con códigos hasta 5539. Muchas son propias del cliente ("Emisión de factura Podamos", "EXEPAZ"): el "modelo" funcionó como la lista de tareas del cliente, no como plantilla genérica. Por módulo: Ventas 178, Contabilidad 53, Compras 48, Fondos 37, Funeraria 34, Stock 33, Parque 31, Personal 27, Servicios Sociales 23, General 15, Central 10, Estadísticas 3. |
| `AREAS_PROYECTOS` | 11 | Áreas del cliente: Contabilidad, Tesorería, Gestión Humana, Gerencia Financiera, Vicepresidencia comercial… |
| `PROCESOS_PROYECTOS` | 30 | Procesos del cliente, en dos familias: configuración ("Conf proceso compras", "Conf Proceso ventas"…) y operación ("Proceso cartera", "Proceso Nomina"…). Hay casi duplicados ("Proceso compras" / "Proceso Compras", "Conf generales" / "Configuraciones Generales"). |
| `PROYECTOS_TAREAS_ACTIVIDADES` | 712 | 476 Capacitación, 200 Ingreso de Datos, 29 Relevamiento, 5 Desarrollo, 2 Validación. Una tarea tiene 1 actividad (258 tareas), 2 (209) o 3 (12). Área, proceso y ambos responsables están cargados en casi todas las filas, pero `FECHA_INICIO`/`FECHA_FIN` solo en 3: las fechas viven en el sprint. `PORCENT_AVANCE` va de 0 a 100 (promedio 57 % en Capacitación). `ENTORNO`: `Web` (575), `Desktop` (82), `NULL` (55). Responsable JK: personal de JKmate; responsable empresa: usuario del cliente. |
| `PROYECTOS_TAREAS_ACTIVI_USUAR` | 40 | `TIPO_PARTITIPACION`: Capacitado (14), Capacitador (11), Otro (11), Oyente (2), Asesor (1), Organizador (1). Los roles son de una capacitación. |
| `PROYECTOS_TAREAS_DOCS` | 142 | Todas son URL de Dropbox a **videos `.mp4` de capacitación** por tarea ("Apertura de cajas", "Cierre de caja"…). `TIPO_ARCHIVO_DOC` y `FUNCION_DOCUMENTO` siempre `NULL`. |
| `PROYECTOS_SPRINTS` | 11 | Sprints de 2 semanas con descripción tipo "Octubre 6 - 17" (uno mensual, "Agosto"). `ESTADO`: `No iniciado`, `En progreso`, `Finalizado`. Solo el sprint 1 tiene `COD_AGENDA`. |
| `SPRINTS_TAREAS_ACTIVIDADES` | 186 | `ESTADO`: `Finalizado` (122), `No iniciado` (59), `En progreso` (5). `FECHA_INICIO`/`FECHA_FIN` cargadas siempre (es el día en que se dio la actividad). **`DURACION_*` está en horas**: 3 horas estimadas coinciden con `HORA_INICIO` 13:26 → `HORA_FIN` 16:26. Las horas se guardan como `TIMESTAMP` con fecha 30/12/1899 (fecha cero de Delphi): solo importa la parte horaria. La duración casi siempre es 0; solo los sprints 9 y 11 la cargan. 170 tareas-actividades en un sprint, 8 en dos. |
| `TAREAS_ACTIVIDADES_MODELOS`, `TAREAS_DEPENDENC_MODELOS`, `TAREAS_DOCS_MODELOS`, `VERTICALES_JKMATE`, `VERTICALES_TAREAS`, `PROYECTOS_MODULOS`, `PROYECTOS_VERTICALES`, `PROYECTOS_TAREAS_DEPEND`, `SPRINTS_TAREAS_ACTIVI_USUARIOS` | 0 | Vacías. Toda la capa de plantillas (salvo los catálogos), las verticales, las dependencias y los participantes por sprint nunca se usaron. |

**Diferencia de estructura:** en Colombia, `SPRINTS_TAREAS_ACTIVIDADES` no tiene `DESCRIPCION` ni
`COD_AGENDA`. Son columnas que se agregaron después en DESARROLLO.

## Objetos de base que las usan

| Objeto | Tipo | Tablas |
|---|---|---|
| `PROC_GET_TAREAS_ACTIV_X_PRJ` | SP (grilla de seguimiento con filtros) | PROYECTOS_TAREAS_ACTIVIDADES, TAREAS_MODELOS, ACTIVIDADES_MODELOS, MODULOS_MODELOS, AREAS_PROYECTOS, PROCESOS_PROYECTOS, USUARIOS, SPRINTS_TAREAS_ACTIVIDADES, PROYECTOS_SPRINTS |
| `PROC_GET_SPRINTS_TAREAS_ACTIV` | SP (lista de tareas-actividades de un proyecto con descripciones) | PROYECTOS_TAREAS_ACTIVIDADES + catálogos |
| `PROC_GET_TAREAS_ACTIV_PARA_PRJ` | SP (combo: pares tarea × actividad aún no asignados) | ACTIVIDADES_MODELOS, TAREAS_MODELOS, MODULOS_MODELOS, PROYECTOS_TAREAS_ACTIVIDADES |
| `PROC_GET_USUA_ACTIV_PARA_PRJ` | SP (combo: usuarios aún no asignados) | USUARIOS, PROYECTOS_TAREAS_ACTIVI_USUAR |
| `PROC_GET_TAREAS_ACTIV_DEPEND` | SP (combo: candidatos a dependencia: tareas-actividades del proyecto que aún no son dependencia, sin el propio par) | PROYECTOS_TAREAS_ACTIVIDADES, ACTIVIDADES_MODELOS, TAREAS_MODELOS, PROYECTOS_TAREAS_DEPEND |
| `PROC_GET_SPRINT_PARA_PRJ` | SP (combo: sprints del proyecto aún no asignados, por fecha de inicio) | PROYECTOS_SPRINTS, SPRINTS_TAREAS_ACTIVIDADES |
| `PROC_GET_PROYEC_TAREAS_ACT_USU` | SP (lectura) | PROYECTOS_TAREAS_ACTIVI_USUAR |
| `PROC_GET_PROYEC_TAREAS_DEPEND` | SP (lectura) | PROYECTOS_TAREAS_DEPEND |
| `PROC_GET_PROY_TAREAS_DOCS` | SP (lectura) | PROYECTOS_TAREAS_DOCS |
| `PROC_GET_SPRINTS_TAREAS_ACTI` | SP (lectura) | SPRINTS_TAREAS_ACTIVIDADES |
| `CRE_*` | Triggers de generador | PROYECTOS, TAREAS_MODELOS, ACTIVIDADES_MODELOS, MODULOS_MODELOS, VERTICALES_JKMATE, AREAS_PROYECTOS, PROCESOS_PROYECTOS, PROYECTOS_SPRINTS, PROYECTOS_TAREAS_DOCS |

Las ABM simples escriben directo sobre su tabla. El administrador escribe con `PROC_ACT_PROYEC_TAREAS_ACTIV`
y `PROC_AM_SPRINTS_TAREAS_ACTIV`, creados el 2026-11-26 en PLENITEST (ver "Formularios JK3 y
webservices").

`TAREAS_ACTIVIDADES_MODELOS`, `TAREAS_DEPENDENC_MODELOS`, `TAREAS_DOCS_MODELOS`,
`VERTICALES_TAREAS`, `PROYECTOS_MODULOS`, `PROYECTOS_VERTICALES` y `SPRINTS_TAREAS_ACTIVI_USUARIOS` no
aparecen en ningún SP, trigger ni vista.

Las tablas `TAREAS`, `TAREAS_USUARIOS`, `TAREAS_CLIENTES`, `TAREAS_EMPLEADOS`, `TAREAS_PROGRAMADAS`,
etc. **no** tienen FK con este módulo: son otro subsistema y quedan fuera de este documento.

## Formularios JK3 y webservices

Relevado en `PROCESOS_SISTEMAS`, `PROCESOS_SISTEMAS_CONTROLES`, `METODOS_WEBSERVICES` y
`FORMULARIOS_BROWSERS` de PLENITEST.

### Formularios web (JK3)

| Proceso | Nombre | Tabla base | Qué hace |
|---|---|---|---|
| 1002011598 | **Administrador de Proyectos** | (ninguna) | Pantalla principal. Combo de proyecto; filtros por módulo, área, proceso, actividad, sprint, responsable JK y rango de fechas; grilla de tareas-actividades (`getTareasXProyectosFormAdminProy`) y solapas de Sprint, Dependencias, Documentos (con carga de archivo) y Usuarios; botones Guardar y Actualizar. |
| 100841030 | Actividades Proyectos | `ACTIVIDADES_MODELOS` | ABM del catálogo (solo nombre). |
| 100841031 | Modulos Proyectos | `MODULOS_MODELOS` | ABM del catálogo (solo nombre). |
| 1111111525 | Areas Proyectos | `AREAS_PROYECTOS` | ABM del catálogo (solo nombre). |
| 1111111644 | **"Proyectos"** | `PROCESOS_PROYECTOS` | ABM de **procesos** (nombre y observaciones), pese a llamarse "Proyectos". |
| 1111210175 | Tareas Proyectos | `TAREAS_MODELOS` | ABM de tareas (nombre y módulo). |
| 1111210178 | Sprint de Proyectos | `SPRINTS_TAREAS_ACTIVIDADES` | Nombre (`DESCRIPCION`), duraciones, estado (dominio `ESTADO_PROYECTO`), fechas, horas, agenda y observaciones. No tiene controles para la PK (proyecto, sprint, tarea, actividad), y "Nombre" y "Agenda" calzan con `PROYECTOS_SPRINTS`: parece pensado como ABM de sprints pero quedó apuntando a otra tabla. |

También existen los procesos de escritorio (Delphi, `ES_PROCESO_WEB = 0`) 12126 Actividades Proyectos,
12127 Sprint Proyectos, 12128 Procesos Proyectos, 12129 Tareas Proyectos, 12130 Areas Proyectos, 12131
Modulos Proyectos y 12133 Administración de Tareas de Proyectos. Son la versión original: los datos de
Colombia (2014-2015) se cargaron con ellos.

**No hay formulario web para `PROYECTOS`, `PROYECTOS_SPRINTS` ni para las tablas de plantillas**
(`TAREAS_ACTIVIDADES_MODELOS`, `TAREAS_DEPENDENC_MODELOS`, `TAREAS_DOCS_MODELOS`, verticales).

### Webservices y browser

| Webservice | SQL | Linkeado al 1002011598 |
|---|---|---|
| `getTareasXProyectosFormAdminProy` | `PROC_GET_TAREAS_ACTIV_X_PRJ` | Sí |
| `getSprintsXTareasFormAdminProy` | `PROC_GET_SPRINTS_TAREAS_ACTI` | No |
| `getDependenciasXTareasFormAdminProy` | `PROC_GET_PROYEC_TAREAS_DEPEND` | No |
| `getDocumentosXTareasFormAdminProy` | `PROC_GET_PROY_TAREAS_DOCS` | No |
| `getUsuariosXTareasFormAdminProy` | `PROC_GET_PROYEC_TAREAS_ACT_USU` | No |
| `getTareasActividadesFormAdminProy` | `PROC_GET_TAREAS_ACTIV_DEPEND` | No |
| `getSprintXProyectoFormAdminProy` | `PROC_GET_SPRINT_X_PROYECTO` | No |
| `actualizaProyectosTareasAct` | `PROC_ACT_PROYEC_TAREAS_ACTIV` | No |
| `actualizarSprintsTareasAct` | `PROC_AM_SPRINTS_TAREAS_ACTIV` | No |
| Browser `BrowserDependencias` | `PROC_GET_TAREAS_ACTIV_DEPEND` | No |

Los combos "Sprint" (`PROC_GET_SPRINT_X_PROYECTO`) y "Responsable JK" (`PROC_GET_USUARIOS_X_PROYECTO`)
también usan SP propios. Estos SP y los dos de escritura **no existían** en PLENITEST ni en Colombia; se
crearon en PLENITEST el 2026-11-26:

| SP | Qué hace |
|---|---|
| `PROC_GET_SPRINT_X_PROYECTO(COD_PROYECTO)` | Devuelve `COD_SPRINT`, `DESCRIPCION` de los sprints del proyecto, ordenados por descripción. |
| `PROC_GET_USUARIOS_X_PROYECTO(COD_PROYECTO)` | Devuelve `COD_USUARIO`, `ALIAS` de los usuarios que son responsable JK de alguna tarea-actividad del proyecto. |
| `PROC_ACT_PROYEC_TAREAS_ACTIV` | Alta o modificación (*upsert*) de una fila de `PROYECTOS_TAREAS_ACTIVIDADES`. Devuelve `RESULTADO` = filas afectadas. |
| `PROC_AM_SPRINTS_TAREAS_ACTIV` | Alta o modificación de la tarea-actividad en el sprint con todos los datos recibidos (`ESTADO` NULL: `No iniciado` en el alta, conserva el actual en la modificación). Valida claves, que la fecha de fin no sea anterior a la de inicio y que el sprint sea del proyecto. Devuelve `RESULTADO` (1/0) y `MENSAJE_ERROR`. Corregido por el change `fl-admin-proyectos-correcciones-base`. |

### Dominios (`DOMINIOS`, vía `PROC_GET_DOMINIO`)

| Dominio | Valores | Columna |
|---|---|---|
| `ESTADO_PROYECTO` | No iniciado, En progreso, Finalizado | `PROYECTOS.ESTADO_PROYECTO`, y también lo usa el formulario de sprint para `ESTADO` |
| `TIPO_PARTICIPACION` | Capacitado, Capacitador, Oyente, Organizador, Asesor, Otro | `PROYECTOS_TAREAS_ACTIVI_USUAR.TIPO_PARTITIPACION` |
| `TIPO_PARTI_SPRINT` | los mismos 6 | `SPRINTS_TAREAS_ACTIVI_USUARIOS.TIPO_PARTITIPACION` |
| `TIPO_ENTORNO` / `ENTORNOS_PROCESOS` | Web, Desktop | `PROYECTOS_TAREAS_ACTIVIDADES.ENTORNO` (dos dominios duplicados) |

## Observaciones (posibles errores del modelo)

Ordenadas por impacto. Las observaciones 1, 2, 3 y 9 se corrigieron en DESARROLLO el 2026-11-26 con el
change `fl-admin-proyectos-correcciones-base` (scripts en `db-scripts/administrador_proyectos/aplicados/`),
que además llevó `GEN_PROYECTOS` a 1 para que el alta de proyectos no choque con el proyecto 1. Siguen
abiertas en Colombia y en el resto de las bases.

1. **[Corregida en DESARROLLO: `FK_PTAU_PROYECTOS` / `FK_STAU_PROYECTOS`] FK a la tabla equivocada en las tablas de participantes.** `FK_COD_PROCESO_PROYEC_USU`
   (`PROYECTOS_TAREAS_ACTIVI_USUAR`) y `FK_COD_PROCESO_PROYECTO_USU` (`SPRINTS_TAREAS_ACTIVI_USUARIOS`)
   apuntan `COD_PROYECTO` → `PROCESOS_PROYECTOS.COD_PROCESO_PROYECTO`. Debería ser → `PROYECTOS`. Efecto:
   no se puede cargar un participante en un proyecto cuyo código no exista también como código de
   proceso, y sí se puede cargar uno con un código de proyecto inexistente. En Colombia no explotó de
   casualidad: el único proyecto es el 1 y existe un proceso 1. Con un segundo proyecto, el alta de
   participantes falla si su código no coincide con el de algún proceso.
2. **[Corregida en DESARROLLO; ahora además ofrece solo tareas-actividades del proyecto] `PROC_GET_TAREAS_ACTIV_DEPEND` compara la actividad con la tarea**: `P.COD_ACTIVIDAD = :COD_TAREA_ENT`.
   El `NOT EXISTS` casi nunca excluye nada, así que el combo ofrece candidatos que ya son dependencia.
3. **[Corregida en DESARROLLO; `PROC_AM_SPRINTS_TAREAS_ACTIV` también valida el sprint] `PROC_GET_SPRINT_PARA_PRJ` no filtra por proyecto**: devuelve los sprints de **todos** los
   proyectos. Como `SPRINTS_TAREAS_ACTIVIDADES` valida el sprint solo por `COD_SPRINT` (la PK de
   `PROYECTOS_SPRINTS` no incluye el proyecto), nada impide programar una tarea del proyecto A en un
   sprint del proyecto B. En Colombia no hay casos porque hay un solo proyecto.
4. **Las plantillas no restringen la planificación.** `PROYECTOS_TAREAS_ACTIVIDADES` tiene FK simples a
   `TAREAS_MODELOS` y `ACTIVIDADES_MODELOS`, no a `TAREAS_ACTIVIDADES_MODELOS`, y
   `PROC_GET_TAREAS_ACTIV_PARA_PRJ` arma el producto cartesiano de todas las tareas por todas las
   actividades. Por eso `TAREAS_ACTIVIDADES_MODELOS` y `TAREAS_DEPENDENC_MODELOS` no se usan en el código:
   la "receta" de una tarea y sus dependencias modelo no se copian al proyecto. Los datos lo confirman:
   en Colombia esas dos tablas están vacías. Hay que decidir si es una funcionalidad pendiente o si se
   abandonó.
5. **Participantes sin FK a su cabecera.** `PROYECTOS_TAREAS_ACTIVI_USUAR` no tiene FK compuesta a
   `PROYECTOS_TAREAS_ACTIVIDADES`, ni `SPRINTS_TAREAS_ACTIVI_USUARIOS` a `SPRINTS_TAREAS_ACTIVIDADES`: puede
   haber participantes de tareas-actividades que no están en el proyecto o en el sprint. **Pasa en
   Colombia:** 4 de los 40 participantes son de tareas-actividades que no existen en el proyecto (p. ej.
   "RETENCION CREE" con actividad Validación).
6. **`PROYECTOS` sin integridad en referentes y cliente**: las 6 columnas `COD_USUARIO_*` y `COD_CLIENTE`
   no tienen FK, y `NOMBRE_CLIENTE` está duplicado (desnormalizado).
7. **Detalles menores**: `TIPO_PARTITIPACION` tiene un error de tipeo y es `CHAR(30)` dentro de la PK (se
   rellena con espacios; comparar con `TRIM`). `ENTORNO` también es `CHAR(30)`. El documento se llama
   `TIPO_ARCH_DOCUMENTO` en la plantilla y `TIPO_ARCHIVO_DOC` en el proyecto. `PORCENT_AVANCE` tiene 3
   decimales en `PROYECTOS` y 2 en `PROYECTOS_TAREAS_ACTIVIDADES`. `SPRINTS_TAREAS_ACTIVIDADES.COD_AGENDA`
   no tiene FK (la de `PROYECTOS_SPRINTS` sí). `HORA_INICIO`/`HORA_FIN` son `TIMESTAMP`, no `TIME`.
   `PROC_GET_TAREAS_ACTIV_X_PRJ` muestra el sprint de mayor código, no el más reciente por fecha.

8. **El administrador web quedó incompleto**: le faltaban 4 SP (creados el 2026-11-26), 8 webservices y
   el browser no están linkeados al formulario, y no hay ABM web de `PROYECTOS` ni de
   `PROYECTOS_SPRINTS`. Eso explica por qué la cabecera del proyecto está vacía en Colombia.
9. **[Corregida en DESARROLLO] `PROC_AM_SPRINTS_TAREAS_ACTIV` pierde datos**: el `UPDATE` asigna `FECHA_FIN = :FECHA_INICIO` (en
   Colombia hay 4 filas con fecha de fin distinta de la de inicio), y en el alta descarta todos los
   valores recibidos. Tampoco valida que el sprint sea del mismo proyecto (ver observación 3).
10. **Nombres confusos**: el formulario "Proyectos" administra `PROCESOS_PROYECTOS`, y el formulario
    "Sprint de Proyectos" apunta a `SPRINTS_TAREAS_ACTIVIDADES` en vez de a `PROYECTOS_SPRINTS`.

## Pendientes

Ninguno sobre el modelo.

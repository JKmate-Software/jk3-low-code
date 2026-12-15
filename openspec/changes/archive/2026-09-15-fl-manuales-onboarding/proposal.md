## Why

El onboarding de clientes nuevos consume mucho tiempo del equipo: se explican y configuran
las mismas cosas una y otra vez porque no existe una guia de inicializacion formal. Ya existe
el motor de "ayuda asistida" (AYUDAS_ASISTIDAS_JK3, 914 ayudas activas) que guia paso a paso
por los controles de un formulario, pero no hay forma de agrupar esas ayudas en un recorrido
de inicializacion con progreso visible por usuario. Un intento previo dejo todo el schema base
aplicado en la base (`MANUALES`, `MODULOS_DE_MANUALES`, `MANUALES_MODULOS`, `MODULOS_AYUDAS`,
`PROGRESO_AYUDA`, `HIST_DET_AYUDAS_USUARIOS`) e incluso 3 ayudas ya vinculadas como contenido
piloto, pero sin formulario visor, sin logica de progreso y sin columna de alcance en
`MANUALES`.

## What Changes

- **Correccion, no creacion, de schema**: `MODULOS_AYUDAS`, `PROGRESO_AYUDA` y
  `HIST_DET_AYUDAS_USUARIOS` YA ESTAN aplicadas (contra lo que se penso en un analisis previo
  de este mismo change) - no hay que crearlas. Lo que si falta:
  - Agregar columna de alcance a `MANUALES` (usuario vs empresa).
  - `AYUDAS_ASISTIDAS_JK3` tiene dos columnas paralelas: `COD_AYUDA_ASISTIDA_JK3` (codigo
    portable de JKmate, compartido entre instancias de clientes, sin constraint de unicidad
    local) y `COD_AYUDA_ASISTIDA_JK3_COD` (PK local de esta base). `MODULOS_AYUDAS` referencia
    la columna portable (diseño correcto para contenido de manual, pensado para ser portable
    entre clientes) pero sin FK que la respalde localmente; `PROGRESO_AYUDA` referencia la PK
    local (correcto, el progreso es dato local de esta instancia). Agregar una constraint
    `UNIQUE` sobre `AYUDAS_ASISTIDAS_JK3.COD_AYUDA_ASISTIDA_JK3` (ya es unica en los 914
    registros existentes) y la FK que hoy falta en `MODULOS_AYUDAS`, sin cambiar a que columna
    apunta cada tabla.
- Nuevo formulario "Mis Manuales" (visor, no ABM): un usuario ve los manuales que le
  corresponden, sus modulos en orden, el estado de cada ayuda (pendiente/completada) y una
  barra de progreso por modulo y por manual. No bloquea el uso del resto del sistema.
- Enganchar el motor de ayuda asistida existente para que, al completar una ayuda, registre
  el avance en `PROGRESO_AYUDA` del usuario actual.
- Agregar una grilla hija en el ABM existente "Manuales" (proceso `111741575`) para
  asignar/ordenar modulos dentro de un manual via `MANUALES_MODULOS` (hoy solo cargable por
  SQL/MCP directo).
- Revisar y completar el contenido piloto: el modulo "Configuracion Inicial" (`COD_MODULO=12`)
  del manual "Funeraria" (`COD_MANUAL=1`) ya tiene 3 ayudas vinculadas via `MODULOS_AYUDAS`
  ("CB Sucursal", "Vendedores Funeraria", "Tipo Servicio") - confirmar si alcanzan o si faltan
  mas ayudas activas de configuracion inicial (aranceles, tipos de servicio adicionales, etc.).

## Capabilities

### New Capabilities
- `mis_manuales/recorrido-manual-con-progreso`: nuevo formulario visor que lista manuales,
  modulos y ayudas del usuario logueado, con estado de completado y barra de progreso;
  aplica la semantica de alcance usuario/empresa al calcular "completado".
- `manuales/orden-modulos-en-manual`: grilla hija en el ABM "Manuales" para asignar y
  ordenar modulos (`MANUALES_MODULOS`) dentro de un manual.

### Modified Capabilities
(ninguna - no existen specs previas para `manuales/*` ni `modulos_de_manuales/*`; los ABMs
actuales se construyeron fuera del flujo de OpenSpec)

## Impact

**Codigo/formularios afectados:**
- `JK3-ADA/Forms/111741575-manuales/` (ABM existente "Manuales"): agrega grilla hija para
  `MANUALES_MODULOS`.
- Formulario nuevo a crear: "Mis Manuales" (visor, sin ABM) - no existe todavia, se crea con
  `crear_formulario` durante el apply.
- Motor de ayuda asistida (donde corre `JS_ACCION_SIGUIENTE`/`JS_ACCION_ACTUAL` de
  `DET_AYUDAS_ASISTIDAS_JK3`): punto de enganche exacto a confirmar durante `design.md` -
  no se asume su ubicacion sin verificarla.

**Tools MCP para el cambio estructural:** `crear_formulario`, `crear_control`,
`agregar_columna_grilla`, `crear_evento_formulario`/`crear_evento_control`,
`crear_webservice_desde_procedure`, `linkear_webservice_formulario`,
`compilar_y_previsualizar`.

**Cambios de BD:** si, pero de ajuste, no de creacion - `MODULOS_AYUDAS`, `PROGRESO_AYUDA` y
`HIST_DET_AYUDAS_USUARIOS` ya estan aplicadas. Falta: columna `ALCANCE` en `MANUALES`,
constraint `UNIQUE` sobre `AYUDAS_ASISTIDAS_JK3.COD_AYUDA_ASISTIDA_JK3` y la FK que hoy falta
en `MODULOS_AYUDAS` hacia esa columna. Van como scripts en `db-scripts/<formulario>/pendientes/`
con confirmacion explicita antes de aplicarse - dado que el change toca mas de un formulario
(`manuales` existente y `mis_manuales` nuevo), la ubicacion exacta del script queda pendiente
de definir con el desarrollador (ver `tasks.md`).

**Dependencias nuevas:** los webservices que se creen para leer/escribir progreso deben
declararse en `dependencias/dependencias.json` de cada formulario que los use (`manuales` y
`mis_manuales`), con confirmacion explicita antes de linkearlos.

**Fuera de alcance:** soporte multiempresa, bloqueo del uso del sistema hasta completar un
manual, roles/admin para cerrar o validar un manual de alcance empresa.

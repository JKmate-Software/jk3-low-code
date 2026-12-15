**Tarea JKmate:** #6972 -- Crear ABM de Proyectos para el Administrador de Proyectos JK3

## Why

El Administrador de Proyectos (formulario `1002011598`) trabaja sobre un proyecto elegido en un
combo, pero hoy no existe ningún formulario web para dar de alta o mantener `PROYECTOS`. Como
consecuencia, en Colombia -- la única base con datos reales -- la cabecera del proyecto quedó
prácticamente vacía (solo tiene el nombre), sin referentes, fechas ni módulos/verticales asociados.

## What Changes

- Completar el formulario `abm/proyectos` (`170771188-proyectos`, hoy un stub vacío) con:
  - Cabecera de `PROYECTOS`: nombre, cliente, los 6 referentes (líder/funcional/técnico por el lado
    JKmate y por el lado cliente), fechas estimadas de inicio/fin, duración estimada, estado
    (dominio `ESTADO_PROYECTO`) y porcentaje de avance.
  - Grilla de detalle `PROYECTOS_MODULOS` (módulo, responsable JKmate, dueño cliente).
  - Grilla de detalle `PROYECTOS_VERTICALES` (`COD_VERTICAL` contra `VERTICALES_JKMATE`).
- Ajustar el generador `GEN_PROYECTOS` en PLENITEST (está en 0 con el proyecto 1 ya creado, lo que
  haría chocar la primera alta) -- vía script en `db-scripts/`, no directo.

## Capabilities

### New Capabilities
- `proyectos/gestion-proyectos`: alta, modificación y consulta de un proyecto (cabecera +
  módulos + verticales) desde el formulario web `abm/proyectos`.

### Modified Capabilities
(ninguna -- no existe spec previa para este formulario)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771188-proyectos/` (formulario `abm/proyectos`,
  hoy un stub sin controles de negocio).
- **Tools MCP para el cambio estructural**: `crear_control`/`modificar_control` para la cabecera,
  `agregar_columna_grilla`/`modificar_columna_grilla` para las grillas `PROYECTOS_MODULOS` y
  `PROYECTOS_VERTICALES`, `crear_evento_formulario`/`crear_evento_control` para los eventos de
  alta/modificación/consulta, y `compilar_y_previsualizar` tras cada tanda de cambios.
- **Cambios de BD**: ajuste del generador `GEN_PROYECTOS` (actualmente en 0 en PLENITEST con el
  proyecto 1 ya existente) -- script en `db-scripts/proyectos/pendientes/`, nunca ejecutado directo.
  Ningún DDL de tabla/procedure nuevo: `PROYECTOS`, `PROYECTOS_MODULOS` y `PROYECTOS_VERTICALES` ya
  existen.
- **Dependencias nuevas a declarar en `dependencias.json`**: a determinar durante el diseño --
  `dependencias/dependencias.json` del formulario hoy solo tiene webservices de notificaciones
  genéricas (`getNovedades`, `PROC_GET_CANT_NOTIF_MSJ_TICKET`), sin nada de `PROYECTOS`. Los
  webservices que expongan el alta/modificación/consulta de `PROYECTOS` y sus grillas se linkean
  recién con confirmación explícita (ver `skills/detectar_dependencias_faltantes.md`).

**Tarea JKmate:** #6810 -- Formulario abm/retirosFuneraria - grilla de retiros de extinto del empleado logueado

## Why

El formulario `abm/retirosFuneraria` existe pero está vacío. Los choferes y acompañantes asignados a un
retiro de extinto (tabla `SERVICIOS_SEPELIOS_OPERADORES`, `OPERACION = 'Retiro Extinto'`) no tienen hoy
ninguna pantalla que les muestre, al entrar, qué retiros tienen asignados.

## What Changes

- Nuevo procedure Firebird que devuelve los retiros de extinto asignados a un empleado puntual
  (filtra `SERVICIOS_SEPELIOS_OPERADORES.OPERACION = 'Retiro Extinto'` por `COD_EMPLEADO`), siguiendo el
  patrón de lectura de `PROC_GET_SALIDAS_FUN_DIA` pero sin filtrar por fecha.
- Nuevo webservice sobre ese procedure, parametrizado por `COD_EMPLEADO`.
- En `abm/retirosFuneraria`: evento `onLoad` que lee `_usuario.COD_EMPLEADO` de la sesión y dispara la
  carga automática de la grilla (sin acción del usuario).
- Grilla con 5 columnas: botón **SERVICIO** (abre el formulario de observaciones del retiro, ya
  existente, pasándole `COD_SERVICIO_SEPELIO`), **Fecha hora retiro**, **Fallecido**,
  **Chofer / Acompañante**, **Lugar retiro**.

## Capabilities

### New Capabilities
- `retiros_funeraria/retiros-asignados-empleado`: listar automáticamente, al abrir el formulario, los
  retiros de extinto asignados al empleado logueado, con botón de acceso a las observaciones del retiro.

### Modified Capabilities
(ninguna — `abm/retirosFuneraria` está en blanco, no tiene requirements previos)

## Impact

- **Formulario:** `JK3-ADA/Forms/1125813957-retirosFuneraria/` (`abm/retirosFuneraria`), actualmente en
  blanco — se agrega evento `onLoad` de formulario, grilla principal con 5 columnas y su evento de botón
  SERVICIO.
- **Tools MCP:** `crear_control` (grilla + botón), `crear_evento_formulario` (onLoad),
  `crear_evento_columna_grilla` (click del botón SERVICIO), `crear_webservice_desde_procedure`,
  `linkear_webservice_formulario`.
- **BD:** un procedure nuevo (`CREATE OR ALTER`, sin tocar objetos existentes) — script completo en
  `db-scripts/retirosFuneraria/pendientes/`. Sin alteración de tablas.
- **Dependencias:** el webservice nuevo y el formulario de observaciones del retiro (si no está linkeado
  aún) se agregan a `JK3-ADA/Forms/1125813957-retirosFuneraria/dependencias/dependencias.json`.

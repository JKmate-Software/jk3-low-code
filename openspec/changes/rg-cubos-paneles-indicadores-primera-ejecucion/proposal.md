**Tarea JKmate:** #7249 -- Cubos Paneles: sumar indicadores desde la primera ejecucion del panel
**Ticket JKmate:** #75682 -- CUBO ORIGEN Y APLICACIÓN DE FONDOS DETALLADOS

## Why

En el visor "Cubos Paneles", la primera vez que se ejecuta un panel con indicadores, las columnas
indicador (por ejemplo DEBE y HABER) se agrupan como si fueran dimensiones en vez de sumarse. Recién
en la segunda ejecución salen los totales. El usuario ve importes sueltos en lugar de totales, sin
ningún aviso, y concluye que el panel está mal. Así lo reportó OASIS NORTE SA en el ticket #75682,
con el panel "Origen y Aplicacion de Fondos Detallado". El visor es compartido: el problema afecta a
todos los paneles con indicadores de todos los clientes que tengan esta versión.

## What Changes

- La primera ejecución de un panel suma sus indicadores igual que hoy lo hace la segunda: la grilla
  se arma recién cuando se conocen los indicadores del panel.
- Al cambiar de panel, la grilla usa los indicadores del panel elegido y no los del anterior.
- Si falla la consulta de indicadores, el visor lo avisa y arma la grilla igual (sin sumas), en vez
  de dejarla vacía.
- No cambian los paneles sin indicadores, la exportación a Excel, el gráfico, los filtros ni el
  movimiento de dimensiones entre barra y filas.
- El despliegue a clientes se hace de a uno y solo después de comparar su versión del visor contra
  la de DESARROLLO. Llevarlo a todas las bases de forma masiva queda fuera de alcance.

## Capabilities

### New Capabilities
- `cubos_paneles/visor-indicadores`: cómo el visor "Cubos Paneles" aplica los indicadores de un
  panel (suma y exclusión de la agrupación) desde la primera ejecución, al cambiar de panel y ante un
  error al leerlos.

### Modified Capabilities
<!-- Ninguna: no hay spec previa del visor en openspec/specs/. -->

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/100841153-cubos_paneles/eventos/100841153-FORM_SCRIPTS.js`
  (evento `FORM_SCRIPTS` del formulario 100841153 "Cubos Paneles"), función `crearColumnas` y, si
  hace falta, `indicadoresPaneles`. El formulario está tomado por el desarrollador en DESARROLLO.
- **Tools MCP**: ninguna tool de estructura (no cambian controles ni columnas). Se edita el `.js` de
  un evento existente y se compila con `compilar_y_previsualizar`. El envío a la central se hace con
  `jkmate-form-checkout` (`enviar_formulario_vcs`).
- **BD**: sin cambios de esquema ni de datos. Los webservices `getColumnasCuboPanel` y
  `getIndicadoresPaneles` se usan tal cual.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`.
- **Otros clientes**: cada base tiene su propia versión del evento. La de oasis-test (evento 9044)
  es idéntica a la de DESARROLLO (comparada el 2026-12-15); producción de Oasis y las demás bases se
  comparan antes de llevarles el cambio.

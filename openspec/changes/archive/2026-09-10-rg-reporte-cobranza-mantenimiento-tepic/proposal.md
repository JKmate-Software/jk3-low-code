**Tarea JKmate:** #5968 -- Reporte de Cobranza de Mantenimiento - Tepic (filtro Periodo/Sucursal/Cobrador)

## Why

Tepic necesita un reporte de cobros de mantenimiento ya realizados (no deuda pendiente), filtrable
por Periodo/Sucursal/Cobrador, y hoy no existe ningún reporte/browser/webservice que cubra ese caso.
El SP que el cliente sugirió como base (`CONS_TODOS_DEUDAS_FECHA`) devuelve el universo opuesto
(deuda pendiente a vencer), por lo que no sirve como punto de partida (aunque sí como referencia de
estructura/lógica de joins para el SP nuevo).

## What Changes

- Nuevo stored procedure de consulta (`PROC_LIST_COBROS_MANTENIMIENTO`) que une
  `MOVIMIENTOS_FONDOS` + `CUOTAS_PERIODICAS` + `CONFIG_CUOTAS_PERIODICAS` + `MEDIOS_COBROS` +
  `ZONA_COBRANZA` + `COBRADORES` para listar cobros de mantenimiento ya realizados en un período,
  parametrizado por Fecha Desde/Hasta, Sucursal (opcional) y Cobrador (opcional). Se basa en la
  estructura y lógica de `CONS_TODOS_DEUDAS_FECHA` (reutilizado como referencia de circuito de
  datos/joins) -- **`CONS_TODOS_DEUDAS_FECHA` no se modifica**, es un SP nuevo e independiente.
- Nuevos controles de filtro (Periodo, Sucursal, Cobrador) y un botón que dispara la generación del
  reporte, agregados al formulario existente `abm/cobranza_mantenimiento`
  (`JK3-ADA/Forms/111741702-cobranza_mantenimiento/`).
- **Los 3 puntos originalmente abiertos ya fueron resueltos con el cliente** (ver
  `design.md` -- Decisiones):
  - "No. Propuesta": confirmado que `PROPUESTA.LEGAJO` (ya devuelto por el SP, sin prefijo) es
    exactamente lo que el cliente necesita -- sin cambios.
  - "Folio Manual": confirmado que es redundante con el campo Comprobante (`NRO_COMPROBANTE`) ya
    devuelto por el SP -- se omite, sin cambios.
  - "Gestión Cobrador": el cliente confirmó que es SI/NO según si el cliente tiene un seguimiento
    capturado en `DATOS_CAMPANIAS` (telecobranza) -- se agrega como campo nuevo `GESTION_COBRADOR`
    al SP ya aplicado (`ALTER PROCEDURE`).
- **Fuera de alcance explícito** (no se implementan en este change):
  - El Reporte Web (`reporteCobranzaMantenimientoTepic`) y su webservice: los crea el desarrollador
    manualmente por fuera de este change.
  - Modificar `CONS_TODOS_DEUDAS_FECHA` o cualquier reporte de deuda pendiente existente.

## Capabilities

### New Capabilities
- `cobranza_mantenimiento/listado-cobros-mantenimiento`: listado de cobros de mantenimiento ya
  realizados en un período, filtrable por Sucursal y Cobrador, disparado desde el formulario
  `abm/cobranza_mantenimiento`, para Tepic.

### Modified Capabilities

(ninguna -- no se modifica ningún reporte/browser/webservice/SP existente)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/111741702-cobranza_mantenimiento/` (nuevos
  controles de filtro + botón + evento de disparo del reporte).
- **Objetos de BD nuevos/modificados:**
  - SP `PROC_LIST_COBROS_MANTENIMIENTO` (consulta, sin escritura), basado en la estructura/lógica
    de `CONS_TODOS_DEUDAS_FECHA` sin modificarlo -- ver `design.md` para firma y justificación del
    nombre. Ya aplicado en DESARROLLO (`db-scripts/cobranza_mantenimiento/aplicados/`).
  - `ALTER PROCEDURE PROC_LIST_COBROS_MANTENIMIENTO` para agregar la salida `GESTION_COBRADOR`
    (join contra `DATOS_CAMPANIAS`, ver `design.md`) -- pendiente de confirmación y aplicación.
  - Sin alteración de tablas/vistas/triggers/índices existentes.
- **Tools MCP para el cambio estructural:** `crear_control`, `crear_evento_control` (formulario
  `111741702-cobranza_mantenimiento`), y `compilar_y_previsualizar` al final de la tanda.
- **Dependencias nuevas:** ninguna a declarar en este change -- el webservice que consumirá el botón
  lo crea el desarrollador manualmente después, y recién ahí corresponde declararlo en
  `dependencias/dependencias.json` del formulario.
- **Puntos con el cliente:** los 3 quedaron resueltos por el cliente de Tepic (ver `design.md`).

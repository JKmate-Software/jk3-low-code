**Tarea JKmate:** #6257 -- CRM Ventas (RAMON OVIEDO): barra "Adeudado" muestra cuotas pagadas/3 en vez de la deuda vencida real
**Ticket JKmate:** #74474 -- AJUSTES EN EL CRM ACTUAL

## Why

En `abm/crm_ventas` (`111741613-crm_ventas`), cada venta de abono periódico muestra una barra roja
con la etiqueta "Adeudado" que no mide deuda. Su valor es `PORCENTAJE_PAGADO` de
`PROC_GET_CONTRATOS_VENDEDOR_CRM`. En el bloque activo del SP (`CONFIG_CUOTAS_PERIODICAS`) ese valor
se calcula como `cantidad de cuotas pagadas * 100 / 3`, con divisor fijo. El vendedor ve más rojo
cuanto más pagó el cliente, y con 4 o más cuotas pagadas el porcentaje pasa de 100% (133%, 166%,
...). La etiqueta y el color comunican lo contrario de lo que se calcula.

## What Changes

- `PROC_GET_CONTRATOS_VENDEDOR_CRM` agrega dos columnas de salida al final de `RETURNS`:
  - `PORCENTAJE_ADEUDADO`: porción del importe vencido de la venta que sigue impaga, de 0 a 100.
  - `IMPORTE_ADEUDADO`: importe vencido impago.

  Ambas se calculan sobre `CUOTAS_PERIODICAS` (no anuladas, con `FECHA_VENCIMIENTO` menor o igual a
  hoy).
- `PORCENTAJE_PAGADO` y `PORCENTAJE_COMISION` no se tocan (ni nombre ni cálculo), para no romper la
  firma del SP.
- En el mismo `ALTER` se corrigen tres defectos del bloque activo:
  - `CUOTAS` hoy vuelve siempre vacía porque se filtra por `COD_CREDITO` (siempre `NULL`).
  - El parámetro de entrada `COD_VENDEDOR` se pisa con el `INTO` del cursor. Por eso un jefe de
    equipo veía solo sus ventas y las de una parte arbitraria de su equipo. **Cambio de
    comportamiento visible (aceptado):** con el fix, el jefe ve las ventas de todo su equipo (en
    DESARROLLO, jefe 1073742399: de 64 ventas de 5 vendedores a 963 de 34).
  - `TOTAL_PAGADO` queda sin `COALESCE`.
- En el JS del formulario (`FORM_SCRIPTS`, plantilla `plantillaCotizacionSS`), la barra roja
  "Adeudado" y su porcentaje pasan a usar `PORCENTAJE_ADEUDADO`. El ancho de la barra queda limitado
  a 100%, y junto a la barra se muestra el importe adeudado formateado.
- Mientras se cargan las ventas se muestra el control "Pantalla de cargando" (`LOADINGVENTAS`), y
  la llamada a `PROC_GET_CONTRATOS_VENDEDOR_CRM` pasa a ser asincrónica para que el navegador no
  se congele (agregado a pedido del desarrollador).
- **Bug previo, corregido a pedido:** al limpiar el combo `selVendedores`, `cargarVentas()`
  mandaba `COD_VENDEDOR: ""` al webservice (parámetro `Integer`) y el servidor respondía "Input
  string was not in a correct format.". Sin vendedor seleccionado, el formulario ya no consulta y
  muestra un aviso para elegir uno.

## Capabilities

### New Capabilities
- `crm_ventas/barra-adeudado-venta`: qué muestra la barra "Adeudado" de cada venta de abono
  periódico en la grilla de ventas del vendedor (porcentaje e importe vencido impago) y cómo se
  calcula a partir de las cuotas.

### Modified Capabilities
(ninguna: `crm_ventas/filtro-fechas-contratos-vendedor` no cambia sus requisitos)

## Impact

- **Código/formulario afectado**: `abm/crm_ventas`
  (`JK3-ADA/Forms/111741613-crm_ventas/`), evento existente
  `eventos/111741613-FORM_SCRIPTS.js` (plantilla `plantillaCotizacionSS` y el armado de filas en
  `cargarVentas()`). No se agregan ni modifican controles ni columnas de grilla.
- **Tools MCP para el cambio**: ninguna tool de estructura. El `.js` del evento existente se edita
  directo y después se corre `compilar_y_previsualizar`.
- **Cambios de BD**: `ALTER` de `PROC_GET_CONTRATOS_VENDEDOR_CRM` (2 columnas de salida nuevas +
  fixes internos, mismos parámetros de entrada). El script va en
  `db-scripts/crm_ventas/pendientes/` y se ejecuta solo con confirmación del desarrollador. Sin
  tablas, vistas, triggers ni índices nuevos.
- **Webservice**: `PROC_GET_CONTRATOS_VENDEDOR_CRM` (`COD_METODO_WEBSERVICE 111741620`,
  `DATASET_SQL`, `select * from ...`) no cambia: las columnas nuevas llegan solas por el `select *`
  y no hay parámetros nuevos.
- **Dependencias nuevas**: ninguna (`dependencias/dependencias.json` no cambia).
- **Testing (alcance agregado durante la implementación)**: `playwright/specs/crm_ventas.spec.js` nuevo
  (declarado como `specPuntual` en `playwright/formularios.json`). También se corrigió
  `playwright/helpers/smoke.js`, que es compartido: escribía fechas `dd/mm/aaaa` en `input type="date"`
  nativos y rompía el smoke de todo formulario con controles INPUT DATE.
- **Consumidores del SP modificado** (`JKMT_DONDE_SE_USA('PROC_GET_CONTRATOS_VENDEDOR_CRM', ...)`):
  - `abm/crm_ventas`, `FORM_SCRIPTS` vía webservice `PROC_GET_CONTRATOS_VENDEDOR_CRM`, **riesgo
    MEDIO**: se agregan columnas (BAJO) y cambia la lógica interna de `CUOTAS` y del uso de
    `COD_VENDEDOR` (MEDIO). Es el único consumidor, y es el formulario que este change actualiza.
    Las 4 filas que devolvió la consulta son versiones (con y sin `FECHA_DESDE`/`FECHA_HASTA`) del
    mismo webservice en el mismo formulario.
- **Relacionado, fuera de alcance**: el parámetro `ESTADO` del SP y el filtro "En mora" del combo
  `ESTADOVENTA` siguen sin implementarse (decisión explícita del desarrollador). Pueden apoyarse más
  adelante en `IMPORTE_ADEUDADO > 0`. Tampoco cambian el panel de resumen (change
  `quitar-hardcodeo-resumen-crm-ventas`), la plantilla con crédito (`plantillaCotizacion`) ni el
  bloque comentado `CONTRATOS`/`CUOTAS` del SP.

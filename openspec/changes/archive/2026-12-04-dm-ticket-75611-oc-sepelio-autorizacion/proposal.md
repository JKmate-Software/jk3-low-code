**Ticket JKmate:** #75611 -- Ajustar OC del circuito de compras de servicios

## Why

Las órdenes de compra que genera **Guardar Cambios** (`CONTROL_FORM_100381505`) de `reasignar_articulos`
vía `Insertar_Orden_Serv_Sep` (`PROC_GENE_ORDENES_SERV_SEP_JK3`) nunca quedan autorizadas: el SP no graba
`DET_COMPROBANTES_PROVEEDORES.COD_USUARIO_AUTORIZO`/`FECHA_HORA_AUTORIZO`, aunque el usuario tenga
`AUTORIZA_AUTOMATICO = 1` en su estación. La carga manual de OC (`PROC_INSERT_NOTAS_PEDIDOS` +
`PROC_INSERT_DET_NOTAS_PEDIDOS`) sí respeta esa marca.

En el circuito 27 "Compras Servicios" de Plenitud (63 Orden de Compra Servicios → 32 Remisión, sin paso
de autorización) eso deja las OC trabadas: "Circuitos posibles" (`LIST_CIRCUITOS_PENDIENTES`) las lista,
pero la remisión (`PROC_DET_REM_CIRCUITOS_COMPRAS`, que exige `COD_USUARIO_AUTORIZO IS NOT NULL`) vuelve
vacía con "No hay órdenes de compra pendientes de remitir para el perfil y filtro seleccionados." Ya se
corrigieron a mano 159 OC (tickets #75576/#75611) y el 2026-12-03 se generaron 111 más con el mismo
problema.

## What Changes

- `PROC_GENE_ORDENES_SERV_SEP_JK3`, misma firma: si la estación del usuario que genera la orden
  (`COD_USUARIO`, proceso inicial del circuito elegido, sucursal del servicio) tiene
  `AUTORIZA_AUTOMATICO = 1`:
  - cada renglón se graba con `COD_USUARIO_AUTORIZO = COD_USUARIO` y `FECHA_HORA_AUTORIZO = CURRENT_TIMESTAMP`;
  - si el paso siguiente al proceso inicial en el circuito es un proceso de autorización
    (`ES_PROCESO_AUTORIZACION = 1`), se registra ese paso en `CIRCUITO_PROCESO_HISTORIAL`.
  Sin la marca, la orden queda como hoy (sin autorizar).
- Fuera de alcance: los datos ya generados (se corrigen aparte con
  `docs/despliegues/plenitud/dm-ticket-75611-autorizar-oc-servicios-sepelio.sql`, a mano en Plenitud),
  la inconsistencia entre "Circuitos posibles" y la remisión, y que el SP grabe el código de modelo en
  `COMPROBANTES_PROVEEDORES.COD_CIRCUITO`.

## Capabilities

### New Capabilities

_(ninguna)_

### Modified Capabilities

- `reasignar_articulos/asignacion-proveedor-articulos`: se agrega el requisito de que la orden generada
  quede autorizada según la autorización automática de la estación del usuario.

## Impact

- **Código/formulario**: sin cambios en `JK3-ADA/Forms/100385023-reasignar_articulos/` (ni controles ni
  eventos). Solo cambia el SP.
- **Tools MCP de estructura**: ninguna (no hay cambio estructural de formulario).
- **BD**: `CREATE OR ALTER PROCEDURE PROC_GENE_ORDENES_SERV_SEP_JK3` (misma firma, solo lógica interna),
  en `db-scripts/reasignar_articulos/pendientes/proc-gene-ordenes-serv-sep-autoriza.sql`, con respaldo en
  `rollback/`. Sin cambios de esquema.
- **Dependencias nuevas**: ninguna.
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `abm/reasignar_articulos` (riesgo MEDIO): `CONTROL_FORM_100381505_CLICK` llama a
    `Insertar_Orden_Serv_Sep`, único webservice que usa el SP. Cambia solo la lógica interna.
- **Efecto en otros circuitos**: las órdenes de sepelio también se generan en el circuito 37 "Desde
  orden de compra" (30 → 31 Autorización → 32). Un usuario con `AUTORIZA_AUTOMATICO = 1` en el proceso
  30 (en Plenitud, MDAVID y MMONTOYA en sucursal 1) va a generar ahí órdenes ya autorizadas, con el paso
  31 registrado, igual que si las cargara a mano.

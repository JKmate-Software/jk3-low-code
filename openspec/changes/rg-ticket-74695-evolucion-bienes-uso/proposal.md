**Tarea JKmate:** #7162 -- Cuadro de evolución de bienes de uso y depreciaciones a fecha de corte (Inmobiliaria de Cortés)
**Ticket JKmate:** #74695 -- REPORTE DE DEPRECIONES

## Why

Inmobiliaria de Cortés (Honduras) necesita el cuadro de evolución de bienes de uso y depreciación acumulada
(anexo contable de activo fijo) a una fecha de corte, y hoy no existe en JK3 ningún reporte ni SP que lo arme.
Además, los datos de bajas son inconsistentes (bienes dados de baja sin fecha de baja y activos con fecha de
baja cargada), y el cliente pidió verlos aparte para revisarlos y corregirlos (respuesta del 2026-12-08, msj
26930).

## What Changes

- Formulario nuevo `evolucion_bienes_uso` (no ABM): fecha de corte (inicial: 31/12 del año anterior), botón
  Consultar, grilla del cuadro agrupada por subgrupo con subtotales y total general, grilla "A revisar" y
  descarga a Excel con las dos hojas.
- Stored procedure nuevo `PROC_LIST_EVOLUCION_BIENES_USO`: por cada bien, valor de origen (saldo al 31/12 del
  año anterior, altas del año, retiros del año, saldo al corte), depreciación acumulada (mismas cuatro
  columnas) y valor neto; filas de subtotal por subgrupo y total general; sección aparte con los bienes a
  revisar y el motivo.
- El "año" es el de la fecha de corte; se puede emitir con cortes de años anteriores. Se incluyen los bienes en
  estado GASTO. La depreciación es la fiscal (`BIENES_USO_DEPRECIACIONES`).

## Capabilities

### New Capabilities
- `evolucion_bienes_uso`: cuadro de evolución de bienes de uso y depreciaciones a una fecha de corte, con
  sección de bienes a revisar y exportación a Excel.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario afectado:** nuevo, `JK3-ADA/Forms/<codProceso>-evolucion_bienes_uso/` (el `codProceso` se
  conoce al crearlo con `jkmate-form-catalogo`).
- **Tools MCP para la estructura:** `crear_formulario`, `crear_control` (fecha, botones, dos SELGRID),
  `agregar_columna_grilla`, `crear_evento_formulario` / `crear_evento_control` /
  `crear_evento_columna_grilla`, `crear_webservice_desde_procedure`, `compilar_y_previsualizar`.
- **Base de datos:** solo objetos nuevos; sin cambios de esquema sobre tablas existentes.
  - `db-scripts/evolucion_bienes_uso/pendientes/proc-list-evolucion-bienes-uso.sql` (`CREATE OR ALTER
    PROCEDURE PROC_LIST_EVOLUCION_BIENES_USO`).
  - Lee `BIENES_USO`, `BIENES_USO_DEPRECIACIONES`, `ARTICULOS`, `SUBGRUPOS`, `ESTADOS_BIENES_USO`.
- **Dependencias nuevas a declarar en `dependencias.json`:** webservice `PROC_LIST_EVOLUCION_BIENES_USO`.
- **Objetos existentes modificados:** ninguno, así que no hay consumidores afectados (`JKMT_DONDE_SE_USA` no
  aplica).
- **Datos de prueba:** DESARROLLO no tiene depreciaciones (`BIENES_USO_DEPRECIACIONES` vacía). Los importes se
  validan en `honduras-nueva-test` (`firebird-clientes`, solo lectura), con el SP aplicado a mano por el
  desarrollador en esa base.
- **Presupuesto:** el presupuesto aprobado (P-0001-00000189) es de 1 h; este alcance lo supera. Pendiente de
  definición interna, fuera de este change.

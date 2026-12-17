**Tarea JKmate:** #7284 -- Administrador web de asientos de liquidaciones de sueldos (Personal) - Cortes
**Ticket JKmate:** #75293 -- Administrador de asientos de liquidaciones de sueldos (módulo Personal)

## Why

Los asientos de las liquidaciones de sueldos solo se generan y administran desde el desktop
("Generador de Asientos Personal", `modulopersonal\uGeneradorAsientosPersonal`). En la web no hay una
pantalla equivalente a las de Ventas y Compras. Por definición con Andrés Peláez (reunión del
2026-12-16), la pantalla web toma la lógica SQL del desktop (qué datos, de dónde) y el diseño de
`abm/administradorAsientosVentas` y `abm/generadorAsientosCompras`.

## What Changes

- Formulario nuevo `abm/administrador_asientos_personal` en el módulo Personal:
  - Filtros en cascada: tipo de liquidación, año y período (con mes, inicio y fin solo lectura),
    empresa (opcional), asiento modelo y radios Con/Sin/Ambos asiento, centros y cuentas.
  - Grilla multiselección con una fila por liquidación de empleado: tipo, etiqueta, empleado,
    departamento, total, fecha del asiento, asiento modelo e íconos de con asiento, balanceado,
    contabilizado, distribución a centros y con cuenta, más un ojo para ver/corregir el asiento.
  - Botones Generar, Eliminar e Imprimir asiento.
- Generar: solo las filas sin asiento; usa el asiento modelo del período
  (`PERIODOS_LIQUIDACIONES.COD_ASIENTO_ASOCIADO`) o, si no tiene, el del combo. Un asiento que no
  balancea o con distribución errónea se guarda igual y queda marcado en la grilla para corregirlo
  desde "ver" (criterio JK3, sin los radios de acción del desktop).
- Eliminar: solo asientos no contabilizados y fuera de período cerrado `MOD_PERSON`, validado en la
  base.
- Ver/corregir: modal con `abm/asientos_modulos` en iframe (como Ventas y Compras). Imprimir:
  `reporteAsientoModulos`.
- `PROC_GEN_ASIENTOPERSONAL_MASIVO` y `PROC_BORRAR_ASIENTOS_PERSONAL` se corrigen (hoy duplican
  asientos y borran contabilizados). `PROC_TRAER_ASIENTOS_PERSONAL` suma filtros y el asiento modelo.
- SPs nuevos para los combos de año y período.

## Capabilities

### New Capabilities
- `administrador_asientos_personal/administracion-asientos-liquidaciones`: listar, generar, ver,
  eliminar e imprimir los asientos de las liquidaciones de sueldos de un período.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario**: nuevo `JK3-ADA/Forms/<cod>-administrador_asientos_personal/` (se crea con
  `jkmate-form-catalogo`, módulo Personal). Ningún formulario existente se modifica.
- **Tools MCP**: `crear_formulario`, `crear_control`, `agregar_columna_grilla`,
  `crear_evento_formulario`, `crear_evento_control`, `crear_webservice_desde_procedure`,
  `linkear_webservice_formulario`, `linkear_reporte_formulario`, `compilar_y_previsualizar`.
- **BD** (scripts en `db-scripts/administrador_asientos_personal/`):
  - Nuevos: `PROC_GET_ANIOS_PERIODOS_LIQ`, `PROC_GET_PERIODOS_LIQ_X_TIPO`.
  - Modificados (con rollback): `PROC_TRAER_ASIENTOS_PERSONAL`, `PROC_GEN_ASIENTOPERSONAL_MASIVO`,
    `PROC_BORRAR_ASIENTOS_PERSONAL`. `JKMT_DONDE_SE_USA` sin consumidores web y sin uso en el
    código Delphi (índice `sp-usos.json`): riesgo BAJO aunque cambia la firma de salida.
  - Sin tocar: `ESTADO_ASIENTOS_PERSONAL` (lo usan `uGeneradorAsientosPersonal` y
    `UContImportacion`) y `GENERAR_ASIENTO_PERSONAL` (lo usan `uGeneradorAsientosPersonal` y
    `USueldoLiquidacionGrupal`).
- **Dependencias a linkear**: webservices `PROC_TRAER_ASIENTOS_PERSONAL`,
  `PROC_GEN_ASIENTOPERSONAL_MASIVO`, `PROC_BORRAR_ASIENTOS_PERSONAL`, `PROC_GET_PERIODO_LIQUI_X_COD`,
  `PROC_LLENAR_TABLA_TEMP_FILTRO`; reporte `reporteAsientoModulos`. Datasets de combos:
  `PROC_GET_DOMINIO('TIPO_LIQUIDACION')`, `PROC_GET_ANIOS_PERIODOS_LIQ`,
  `PROC_GET_PERIODOS_LIQ_X_TIPO`, `PROC_GET_EMPRESAS`, `PROC_GET_ASIE_MOD_MODU_X_MODULO('MOD_PERSON')`.
- **Datos de prueba**: DESARROLLO no tiene períodos de liquidación con pasaje contable ni asientos
  modelo de Personal; se arman fixtures descartables y se borran al terminar.

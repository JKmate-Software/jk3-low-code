**Tarea JKmate:** #6250 -- Administrador de asientos de ventas: columnas Cliente/Nro. Documento y reorden de grilla
**Ticket JKmate:** #74703 -- Asientos de compras sin nombre del Proveedor (mejora adicional en ventas)

## Why

Como mejora adicional del ticket de compras (Campos de Paz no podía identificar el proveedor de cada asiento), se
replica en el administrador de asientos de ventas (`abm/administradorAsientosVentas`): hoy la grilla de comprobantes
no muestra a qué cliente corresponde cada comprobante/asiento, y las columnas de estado, las más consultadas, quedan
al final.

## What Changes

- `PROC_TRAER_ASIENTOS_VENTAS` devuelve dos campos nuevos al final de `RETURNS`: `NRO_DOCUMENTO` y `CLIENTE`
  (`CLIENTES.NRO_DOCUMENTO` / `CLIENTES.NOMBRE` por `COD_CLIENTE`). Sin cambios en parámetros de entrada.
- `PROC_TRAER_ASIENTOS_VENTAS` resetea `COD_ASIENTO_MODULO` y `COD_ASIENTO_MODELO_AUX` en cada iteración: hoy un
  comprobante sin fila en `ASIENTOS_MODULOS` hereda los valores del comprobante anterior (mismo bug corregido en
  compras). Incluido a pedido del desarrollador.
- Grilla `GRILLA_LISTADO_COMPROBANTES`: columnas nuevas `NRO_DOCUMENTO` ("Nro. Documento") y `CLIENTE` ("Cliente").
- Grilla `GRILLA_LISTADO_COMPROBANTES`: reorden por `POSICION` con los estados al inicio (ver spec).
- Sin cambios en JS: el webservice `getAsientosVentas` hace `SELECT *` del SP y `BTNACTUALIZAR_CLICK` pasa las filas
  tal cual a la grilla.
- ~~`PROC_ACT_CONDICIONAL_DET_COMP` filtra `DET_COMPROBANTES` también por `ORDEN`~~ **Revertido (2026-10-08):** se
  pidió que la tarea se limite a lo que llena la grilla. El SP vuelve a su versión original; queda conocido que Generar
  Asiento falla con "multiple rows in singleton select" en comprobantes de ventas con más de una línea de detalle.
- `JKMT_AGRUPAR_ASIENTO`: al agrupar las líneas del Haber de una misma cuenta escribe el total en `DEBE` en vez de
  `HABER`, dejando el asiento desbalanceado (detectado al regenerar `A-0307-00000766`: asiento 1332083 con Debe
  246.400 / Haber 61.600). Resuelto sin script propio: la versión de DESARROLLO estaba desactualizada y el
  desarrollador la reemplazó por la vigente, que ya agrupa el Haber correctamente.

## Capabilities

### New Capabilities
- `administradorAsientosVentas/identificacion-cliente-asientos-ventas`: identificación del cliente (nro. de documento
  y nombre) en la grilla de comprobantes del administrador de asientos de ventas, orden de columnas y código de
  asiento correcto por fila.

### Modified Capabilities
- (ninguna)

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1002011618-administradorAsientosVentas` (`abm/administradorAsientosVentas`,
  COD_PROCESO_SISTEMA 1002011618), montado en esta instancia.
  - Grilla `GRILLA_LISTADO_COMPROBANTES` (control 100202189): 2 columnas nuevas + cambio de `POSICION` de las 15
    existentes.
  - Sin controles ni eventos nuevos o modificados.
- **Tools MCP:** `agregar_columna_grilla`, `modificar_columna_grilla`, `compilar_y_previsualizar`.
- **Base de datos:** modificación de `PROC_TRAER_ASIENTOS_VENTAS` (agrega campos de resultado
  `NRO_DOCUMENTO VARCHAR(30)` y `CLIENTE VARCHAR(100)` al final; resetea variables por iteración; misma firma de
  entrada). Script en `db-scripts/administradorAsientosVentas/pendientes/`, se aplica solo con confirmación del
  desarrollador.
  - Consumidores según `JKMT_DONDE_SE_USA('PROC_TRAER_ASIENTOS_VENTAS', NULL, NULL, NULL)`:
    - `abm/administradorAsientosVentas` → webservice `getAsientosVentas` → `BTNACTUALIZAR_CLICK` (`btnActualizar`)
      (riesgo **MEDIO**): por los campos nuevos al final sería BAJO (`SELECT *`), pero el reset de variables cambia
      la lógica interna: las filas sin asiento pasan a devolver `COD_ASIENTO_MODULO` nulo, lo que afecta a lo que
      hacen Ver Asiento, Imprimir Asiento, Generar Asiento (`FORM_SCRIPTS`, filtro por `COD_ASIENTO_MODULO == null`)
      y Eliminar Asiento sobre esas filas. Es la corrección buscada, pero requiere regresión de esas acciones.
    - No hay otros consumidores.
- **Base de datos (2) — revertido, fuera de alcance:** se había modificado `PROC_ACT_CONDICIONAL_DET_COMP` (agrega `AND C.ORDEN = :ORDEN` al
  `SELECT ... INTO` de `DET_COMPROBANTES`, igual que sus hermanos `PROC_ACT_CONDI_DET_ALI/GAST/DESC/RECAR_COMP`; misma
  firma). Script en `db-scripts/administradorAsientosVentas/pendientes/`, se aplica solo con confirmación.
  - `JKMT_DONDE_SE_USA('PROC_ACT_CONDICIONAL_DET_COMP', ...)` no devuelve consumidores directos. Cadena por
    `RDB$DEPENDENCIES`: `PROC_ACT_CONDICIONAL_COMP` → `GENERAR_ASIENTO_COMPROBANTE` → `PROC_GEN_ASIENTOSVENTAS_MASIVO` /
    `PROC_GEN_ASNTOSVTAS_MASIVO_CAM`. Consumidores en formularios (todos riesgo **MEDIO**: solo lógica interna; los
    comprobantes con varias líneas pasan de fallar a generar el asiento y cargar los condicionales de cada línea):
    - `abm/administradorAsientosVentas` → webservice `generarAsientosVentasMasivo` (`FORM_SCRIPTS`).
    - `abm/EmisiondeComprobantes` → webservice `GENERAR_ASIENTO_COMPROBANTE` (`FORM_SCRIPTS`).
    - `abm/emisioncomprobantev2` → webservice `GENERAR_ASIENTO_COMPROBANTE` (`FORM_SCRIPTS`).
    - `abm/IngresoStock` → webservice `GENERAR_ASIENTO_COMPROBANTE`.
  - Fuera de alcance, anotado: `PROC_ACT_CONDICIONAL_COMP` tiene otro singleton sin `WHERE`
    (`SELECT P.COD_TIPO_PROPUESTA FROM CONTRATOS C INNER JOIN PROPUESTA P ... INTO`) que fallaría en comprobantes con
    contratos asociados.
- **Base de datos (3):** `JKMT_AGRUPAR_ASIENTO` reemplazado por el desarrollador con la versión vigente (ya agrupa el
  Haber en `HABER`; misma firma). Sin script en `db-scripts/` para este SP.
  - `JKMT_DONDE_SE_USA('JKMT_AGRUPAR_ASIENTO', ...)` sin consumidores directos. Lo llaman `GENERAR_ASIENTO_COMPROBANTE`
    (cadena y formularios de la sección anterior) y `GENERAR_ASIENTO_PROV_AGRUPADO` (webservice homónimo en
    `abm/ordenescompra`; SPs `PROC_GEN_ORDEN_COMPRAS_MAS` y `PROC_GEN_RECEPCION_MERCADERIA`). Riesgo **MEDIO** en
    todos: solo lógica interna; los asientos con 2+ líneas del Haber en la misma cuenta pasan de quedar
    desbalanceados a quedar correctos. Los asientos ya generados con este bug no se corrigen solos.
  - Fuera de alcance, anotado: en el mismo bloque del Haber la leyenda unificada se arma con `AUX_CONCEPTO` del bloque
    del Debe (concatena una leyenda ajena).
- **Dependencias a declarar en `dependencias.json`:** ninguna (`getAsientosVentas` ya está linkeado).
- **Fuera de alcance:** leyendas del asiento de ventas y pasaje a contabilidad; cambios en Ver Comprobante, Ver
  Asiento, Imprimir, Generar o Eliminar Asiento más allá del efecto del reset y del fix de
  `PROC_ACT_CONDICIONAL_DET_COMP` descritos arriba.
- **Referencia:** change hermano `amo-generador-asientos-compras-proveedor-imprimir` (tarea #6249, misma mejora en
  `generadorAsientosCompras`).

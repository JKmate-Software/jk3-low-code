**Tarea JKmate:** #6953 -- Formulario de corrección de IVA de comprobantes de proveedores (reclasificar_art_comprobantes_proveedores)
**Ticket JKmate:** #73822 -- Reporte para DIO Infor de Comproba Y Traslado IVA

# Proposal

## Why

Después de cambiar la configuración de un artículo, el tipo de un comprobante o las alícuotas de un
proveedor, los renglones ya cargados quedan con un desglose de IVA que no coincide con la configuración
actual y la DIOT sale mal. Hoy se corrigen a mano en tepic-prod con dos SPs descartables
(`TMP_CORREGIR_IVA_CONSTRUCCION` y `TMP_CORREGIR_IVA_FACTURAS_ART`). Esos SPs:
- se pisan en las facturas de construcción (FCON también tiene `IVA_NO_COMPUTABLE` = 1);
- tienen alícuotas fijas en el código;
- no permiten previsualizar;
- dependen de un respaldo manual para revertir.

Además, su borrado está planificado para ~2026-12-01. El operador de IT necesita una herramienta
definitiva, con previsualización y con la posibilidad de deshacer.

## What Changes

- **Formulario `abm/reclasificar_art_comprobantes_proveedores`** (170861002, hoy vacío), con cuatro
  secciones:
  - filtros: fecha desde y hasta, proveedor, tipo de comprobante, artículo y número de comprobante;
  - previsualización: grilla por renglón con selección, el antes y el después, el caso y el motivo de
    exclusión;
  - aplicar: solo los renglones seleccionados, con confirmación;
  - historial de corridas: con la opción de deshacer.
- **Corrección según la configuración actual del artículo**, calculada con el motor del sistema
  (`JKMT_TOTAL_IMP_ART_PROV_INV`: artículo, proveedor y fecha del comprobante). No hay elección
  manual del tipo de corrección: cada comprobante se trata según su tipo.
  - **Tipos con IVA computable:** solo se alinean los renglones sin IVA, entre tasa 0%, exento y no
    gravado.
  - **Tipos con IVA no computable** (10731, 10939, 10940, 10941): se rearma el renglón en cualquier
    dirección, siempre que el asiento del comprobante cierre por cuenta de compra.
  - **En ningún caso** cambian el `TOTAL`, las retenciones ni el asiento.
- **Sin alta automática** de tipos de alícuota a proveedores: el renglón queda excluido con su motivo.
- **Registro de corridas** con los valores previos de cada renglón y de sus filas de IVA. Permite
  deshacer una corrida mientras sus renglones no se hayan vuelto a modificar.
- **Factorización con el cambio de artículo de `modificarComprobantesProveedores`**, sin cambio de
  comportamiento:
  - una única definición del desglose de un renglón según un artículo;
  - una única escritura de ese desglose: renglón, filas de IVA y cabecera ajustada por diferencia.
  - `PRV_ALI_CAMBIO_ART_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV` mantienen su firma.

## Capabilities

### New Capabilities
- `reclasificar_art_comprobantes_proveedores/correccion-iva-renglones`: previsualización, aplicación y
  reversión de la corrección del desglose de IVA de renglones de comprobantes de proveedor según la
  configuración actual de su artículo.

### Modified Capabilities
- Ninguna.
  - `modificarComprobantesProveedores/cambio-articulo-renglon` no cambia de comportamiento: solo
    reutiliza la nueva definición del desglose.
  - `exportar_diot/iva-renglones-segun-articulo` describe el SP descartable. Se retira cuando se borre
    el SP, en la fecha planificada (fuera de este change).

## Impact

- **Código / formulario:**
  - `JK3-ADA/Forms/170861002-reclasificar_art_comprobantes_proveedores/`: controles, grillas y eventos
    nuevos. Hoy no tiene controles.
  - `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/`: sin cambios de controles ni de JS.
- **Tools MCP (estructura):**
  - `crear_control`, `agregar_columna_grilla`, `modificar_control`;
  - `crear_evento_formulario` y `crear_evento_control`;
  - `crear_webservice_desde_procedure` (crea y linkea);
  - `compilar_y_previsualizar`.
- **BD** (DESARROLLO, scripts en `db-scripts/reclasificar_art_comprobantes_proveedores/pendientes/` y
  repositorio de migraciones):
  - tablas nuevas `SEMI_CORR_IVA_PROV`, `SEMI_CORR_IVA_RENG_PROV`, `CORRECCIONES_IVA_PROV`, `CORRECCIONES_IVA_PROV_RENG` y
    `CORRECCIONES_IVA_PROV_ALI`, y el generador `GEN_CORRECCIONES_IVA_PROV`;
  - privados nuevos `PRV_DESGLOSE_RENG_PROV` y `PRV_APLICAR_DESGLOSE_RENG_PROV`;
  - públicos nuevos `PROC_INS_SEMI_CORR_IVA_PROV`, `PROC_GET_SEMI_CORR_IVA_PROV`,
    `PROC_SEL_SEMI_CORR_IVA_PROV`, `PROC_DEL_SEMI_CORR_IVA_PROV`, `PROC_UPD_SEMI_CORR_IVA_PROV`,
    `PROC_LIST_CORRECCIONES_IVA_PROV` y `PROC_DEL_CORRECCION_IVA_PROV`;
  - modificados (misma firma): `PRV_ALI_CAMBIO_ART_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`.
- **Consumidores de los objetos modificados** (`JKMT_DONDE_SE_USA`):
  - `abm/modificarComprobantesProveedores` (riesgo MEDIO): llama al webservice
    `PROC_UPD_CAMBIO_ART_RENG_PROV` desde `FORM_SCRIPTS`. Misma firma; cambia la lógica interna, que
    pasa a usar el privado compartido.
  - `PRV_ALI_CAMBIO_ART_PROV` (riesgo MEDIO): `JKMT_DONDE_SE_USA` no le encuentra consumidores
    directos. Lo usan `PRV_CALC_CAMBIO_ART_PROV` (previsualización del cambio de artículo) y
    `PROC_UPD_CAMBIO_ART_RENG_PROV`. Misma firma y misma salida.
- **Datos que modifica al aplicar:**
  - `DET_COMPROBANTES_PROVEEDORES` (`NETO`, `IVA`, `EXENTO`, `NO_GRAVADO`, `IMPORTE`);
  - `DET_COMPROBANTES_PROV_ALICUOTAS` (solo filas con `ES_IVA` = 1);
  - `COMPROBANTES_PROVEEDORES` (`NETO`, `IVA`, `EXENTO`, `NO_GRAVADO`).
  - Asientos: ninguno.
- **Dependencias nuevas en `dependencias.json`:** los siete webservices públicos de arriba, linkeados
  al formulario 170861002.
- **Precondición:** cerrar `apt-tarea-6935-iva-no-computable-cambio-art` (dueño actual de
  `PROC_UPD_CAMBIO_ART_RENG_PROV` y `PRV_ALI_CAMBIO_ART_PROV`).
- **Acceso:** el formulario se asigna solo al perfil de IT desde la configuración de permisos del
  sistema. Es un paso manual, no lleva código.

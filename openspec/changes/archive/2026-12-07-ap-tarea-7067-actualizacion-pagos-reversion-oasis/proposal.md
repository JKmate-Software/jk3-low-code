**Tarea JKmate:** #7067 -- Analizar saldo de proveedor que no descuenta pagos en ficha pago a proveedores (Oasis Norte)
**Ticket JKmate:** #70792 -- VERIFICACION FICHA PAGO A PROVEEDOR

# Proposal

## Why

Oasis Norte corre versiones viejas de los SPs de carga de comprobantes de proveedor, pago a
proveedores y reversión de movimientos de fondos. Esas versiones generan las inconsistencias del
ticket #70792: cuotas pendientes infladas ×100 desde la carga, cuotas que quedan pagas y saldos a
favor que quedan vivos cuando se revierte el pago. Corregir los datos (change
`ap-tarea-7067-correccion-saldos-proveedores`) no alcanza si el sistema los vuelve a generar. Antes
de actualizar Oasis hay que saber exactamente qué ejecutar, en qué orden y con qué riesgo.

## What Changes

- Análisis objeto por objeto, DESARROLLO contra Oasis (copia `oasis` del 17/09/2026), de los tres
  circuitos:
  - **Carga de comprobantes de proveedor**: `PROC_INSERT_SEMI_CUOTAS_PROV`,
    `PROC_GUARDAR_SEMI_COMPPROVEEDOR`, `PROC_INSERT_SEMICUO_X_CREPRO` y el JS que calcula
    `MONTO_CUOTA` en los formularios de carga.
  - **Pago a proveedores**: `PROC_PAGOS_PROVEEDORES`, `PROC_UPD_PAGOS_PROVEEDORES`,
    `PROC_PAGO_CREDITOS_PROVEED`, `PROC_GUARDAR_IMP_CUOTASPROV`, `GET_TOTAL_PENDIENTE_IMPUTAR`,
    `PROC_GET_SEMI_PAGO_X_FILTRO`, `PROC_GET_TOTAL_SEMI_PAGOS_PROV`, `PROC_GET_DIF_COTIZ_PAGO_PROV`
    y el formulario `pagoaproveedores` (proceso 1111210176 en Oasis).
  - **Reversión de movimientos de fondos**: `PROC_SET_REVERTIR_MOV_FONDO_JK3`,
    `PROC_SET_REVERTIR_MOV_FONDO`, `PROC_SET_REVERTIR_MOVF_CONTROL`, `PROC_DESIMPUTAR_CUOTA_PROV`,
    `PRV_ACT_SALDO_FAVOR_PROV` y el formulario `RevertirMovimientosFondos`.
- Confirmación del origen del ×100 en la carga, con un caso reproducido en DESARROLLO.
- Mapeo de cada objeto que difiere a los scripts del repositorio central de migraciones
  (ClienteFlutterMigraciones) que lo dejan en su **versión de referencia**, por prioridad: (1)
  repositorio central de migraciones y este change, (2) el script candidato
  `workspace/T-70792/20261207 - Pago a proveedor.sql`, (3) DESARROLLO. Huecos: objetos que difieren
  en Oasis y que ningún script central cubre.
- Validación del script candidato contra Oasis: si corre tal cual (objetos o columnas que da por
  existentes, bloques ajenos al circuito o al país, SPs repetidos, DDL no idempotente) y qué objetos
  que difieren deja sin cubrir.
- Plan de ejecución para Oasis: orden de scripts y de envío de formularios por el VCS, dependencias
  entre objetos, merges con personalizaciones de otros clientes, riesgos y verificación posterior.
- Entregable: `docs/explorations/70792-actualizacion-pagos-reversion-oasis.md`.

## Capabilities

### New Capabilities

Ninguna. El change es de análisis y no cambia comportamiento del sistema (`skip_specs: true`).

### Modified Capabilities

Ninguna.

## Impact

- **Código/formularios analizados** (solo lectura):
  - `JK3-ADA/Forms/1111210262-RevertirMovimientosFondos/` (montado en DESARROLLO).
  - `pagoaproveedores`, `modificarComprobantesProveedores` y `ordenescompra` (no montados en
    DESARROLLO: se inspeccionan sin tomarlos con `jkmate-form-catalogo`, o se leen sus eventos por
    SQL).
  - Los mismos formularios en Oasis, por `firebird-clientes` con `base: "oasis"`.
- **Script candidato** (solo lectura): `workspace/T-70792/20261207 - Pago a proveedor.sql`, exportado
  de migraciones del 09/09 al 07/12/2026 para `ordenescompra`, `pagoaproveedores` y
  `RevertirMovimientosFondos`. No se ejecuta en ninguna base desde este change.
- **Tools MCP**: `tomar_formulario_inspeccion` / `liberar_inspeccion_formulario` (inspección),
  `extract_ddl`, `get_dependencies`, `query_database` de `jk3-DESARROLLO`; `execute-query` de
  `firebird-desarrollo` y `firebird-clientes`. Sin tools de estructura.
- **Cambios de BD**: sin cambios de esquema. Ningún script en `db-scripts/`. Si la reproducción del
  ×100 necesita datos, va a `db-scripts/modificarComprobantesProveedores/datos-prueba/`.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Relación con `ap-tarea-7067-correccion-saldos-proveedores`**: independiente. Conviene desplegar
  primero la actualización (este análisis) y después corregir los datos, para que no aparezcan
  casos nuevos. El análisis lo deja como recomendación.
- **Despliegue en Oasis**: fuera de este change. Ejecutar los scripts centrales y enviar formularios
  son operaciones con efecto externo y llevan su propia confirmación.

**Tarea JKmate:** #6956 -- Mostrar campo CBU en Frame Medios Cobro (medio Bancos) para PRJ_FUTURO
**Ticket JKmate:** #75420 -- Cambio de medio de cobros, agregar funcionalidad de CBU del desktop al form jk3

# Proposal

## Why

En `abm/frame_medios_cobros` (1002011678), el evento `FORM_SCRIPTS` oculta el campo CBU
(`#FRAME_MODCOBRO_BAN_CBU`) del panel Bancos para todo cliente que no tenga `PRJ_ARGENTINA` ni
`PRJ_ROVIEDO`. Futuro (`PRJ_FUTURO`) necesita cargar y ver el CBU de los medios de cobro Bancos,
y hoy no puede porque el campo queda oculto en `Cambio Medio Cobro` (111741427) y en todos los
formularios que embeben el frame.

## What Changes

- En el `$(document).ready` de `FORM_SCRIPTS` de `abm/frame_medios_cobros`, sumar
  `PRJ_FUTURO` a los precompiladores que exceptúan el ocultamiento de
  `#FRAME_MODCOBRO_BAN_CBU` (hoy `PRJ_ARGENTINA` y `PRJ_ROVIEDO`).
- Sin cambios en guardado ni carga: `FRAME_MODCOBRO` ya envía `CBU` al guardar y lo recupera al
  cargar el medio de cobro Bancos sin depender del precompilador.
- Fuera de alcance: la validación de CBU obligatorio (hoy solo con `PRJ_ARGENTINA`), validaciones
  de formato/longitud/dígito verificador y cambios en otros campos del panel Bancos.

## Capabilities

### New Capabilities
- `frame_medios_cobros/visibilidad-cbu-medio-cobro-banco`: qué instalaciones (precompiladores)
  ven el campo CBU en el panel Bancos del Frame Medios Cobro.

### Modified Capabilities
(ninguna)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1002011678-frame_medios_cobros/eventos/1002011678-FORM_SCRIPTS.js`
  (evento `FORM_SCRIPTS` existente, edición directa del `.js`).
- **Formularios que embeben el frame** (`PROCESOS_SISTEMAS_CONTROLES.COD_PROCESO_SISTEMA_FRAME = 1002011678`),
  heredan el cambio sin tocarlos: `abm/cambio_medio_cobro` (111741427), `abm/clientes`
  (1111111486), `abm/alta_cuotas_periodicas_mant` (111741591), `abm/ingreso_contratos`
  (100841368), `abm/modificarcontratos` (100841137), `abm/refinanciaciones` (111161060),
  `abm/abm_config_cuotas_periodicas` (100841022), `abm/generacion_servicios_sociales`
  (111161007), `abm/crm_paso6` (1002011663), `abm/DlgPlandeCuota` (1111210195). Ninguno oculta ni
  muestra el CBU por su cuenta (verificado en `PROCESOS_SISTEMAS_EVENTOS`, última versión).
- **Riesgo (bajo, preexistente):** `abm/crm_paso6` (1002011663) carga
  `$("#FRAME_MODCOBRO_BAN_CBU").val(listarBeneficiariosDelPlanXBD[0].NRO_DOCUMENTO)`, es decir, el
  número de documento en el CBU. Hoy no se ve en Futuro porque el campo está oculto; con este
  change quedaría visible (y ya se guardaba igual). No se corrige acá.
- **Tools MCP para cambio estructural:** ninguna (no hay controles nuevos ni modificados); al
  terminar, `compilar_y_previsualizar` del frame.
- **Base de datos:** sin cambios de esquema ni scripts.
- **Dependencias nuevas en `dependencias.json`:** ninguna.

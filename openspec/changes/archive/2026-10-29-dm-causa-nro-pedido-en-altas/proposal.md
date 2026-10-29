**Ticket JKmate:** #69158 -- Ajuste form Generación Servicios Sociales

## Why

En Generación de Servicios Sociales (Plenitud), Causa y N° Pedido solo aparecen al modificar una afiliación existente: el change `2026-10-23-dm-ticket-69158-causa-nro-pedido-modif-config` excluyó las altas a propósito. El cliente reporta que al crear una solicitud nueva no ve esos campos y necesita registrarlos también en el alta, con el mismo carácter obligatorio que en una modificación.

## What Changes

- Generación de Servicios Sociales (`111161007`), **solo `PRJ_PLENITUD`**:
  - El panel "Datos de la modificación" (`PANEL_DATOS_MODIF`, con `ddlCausaModif` y `txtNroPedidoModif`) se muestra también en el alta, cuando "Nueva Solicitud" (`CONTROL_FORM_111121514`) crea la solicitud con `PROC_NUEVA_SOLICITUD`.
  - En el alta, Generar Certificado (`CONTROL_FORM_111121519`) exige Causa y N° Pedido, igual que en una modificación.
  - Al generar el certificado de un alta se graba una fila en `LOG_MODIF_CONFIGS` vía `PROC_INS_LOG_MODIF_CONFIG`.
- No cambia:
  - No se distingue alta de modificación en el log; el usuario lo indica con la Causa.
  - Las Causas siguen saliendo de `CAT_MENSAJE`; si Plenitud quiere una categoría para altas, la crea ella.
  - El título "Modificaciones registradas" de Consulta Mostrador (`1000010134`) queda igual.
  - Recupero, Retiro Venta, Baja y Renovación son solo de edición y no cambian.
  - Para otros clientes no cambia nada.

## Capabilities

### New Capabilities
<!-- Ninguna. -->

### Modified Capabilities
- `generacion_servicios_sociales/registro-modificaciones-afiliacion`: el panel, la obligatoriedad y el registro en el log pasan a aplicarse también al alta de una solicitud, no solo a una afiliación existente.

## Impact

**Formularios / código afectado**
- `JK3-ADA/Forms/111161007-generacion_servicios_sociales/eventos/111161007-FORM_SCRIPTS.js`: `esModifRegistrable()` y `NuevaSolicitud()`. No se tocan eventos de control: `CONTROL_FORM_111121519_CLICK` ya llama a `validarDatosModificacion()` (verificado en `PROCESOS_SIS_CONTROL_EVENTOS`) y `GenerarCertificado()` ya llama a `registrarModificacion()`.

**Tools MCP**
- Ninguna estructural (no hay controles, columnas ni eventos nuevos). Solo `compilar_y_previsualizar` después de editar `FORM_SCRIPTS.js`.

**Base de datos**
- Sin cambios de esquema. `LOG_MODIF_CONFIGS`, `PROC_INS_LOG_MODIF_CONFIG` y sus webservices se usan tal cual están.

**Dependencias**
- Ninguna nueva para `dependencias/dependencias.json`.

**Ticket JKmate:** #69546 -- Corrección Guardar Clientes

## Why

Al confirmar una solicitud del CRM, `PROC_ACT_CLIENTES_PRE_CONFIG` da de alta a los titulares y beneficiarios nuevos en `CLIENTES` sin grabar `NOMBRE_SOLO_DOS` ni `APELLIDO_MATERNO_SOLO`. Por eso el trigger `TR_CLIENTES_NOMBRES`, que arma `CLIENTES.NOMBRE` con las cuatro partes, solo tiene apellido y primer nombre, y en consultas como la de mostrador los nombres salen incompletos (ticket #69546, Protección Plenitud). En plenitud-test-viejo hay 7614 clientes nuevos con segundo nombre o apellido materno en `PRE_CONFIG_CLIENTE` que no llegaron a `CLIENTES`.

Además, el SP tiene dos versiones divergentes: Plenitud agrega los campos de calle (`TIPO_CALLE`, `CALLE_1/2`, `LETRA_CALLE_1/2`, `COMPLEMENTO_CALLE_1/2`) y el domicilio sin barrio, y DESARROLLO tiene el domicilio laboral y los mensajes de agregados. Se unifican en DESARROLLO para que haya una sola versión que se pueda desplegar.

## What Changes

- **Alta de cliente** (`COD_CLIENTE_EXISTENTE = 0`): se leen y graban `NOMBRE_SOLO_DOS` y `APELLIDO_MATERNO_SOLO`. `APELLIDO_SOLO` deja de recortarse a 20 caracteres (pasa a 40, el largo de la columna).
- **Campos de calle (de Plenitud):** se leen de `PRE_CONFIG_CLIENTE` y se graban en `DOMICILIOS`, en el alta y en la actualización.
- **Domicilio principal con o sin barrio (de Plenitud):** sin barrio se graba `COD_LOCALIDAD` y la localidad se toma de `COD_LOCALIDAD`. Corrige el caso del cliente existente sin barrio, que hoy inserta `DIRECCION` en NULL.
- **Formato de `DOMICILIOS.DIRECCION`:** se mantiene el de DESARROLLO.
- **Domicilio laboral condicional:** se genera solo si la fila trae algún dato laboral (`COD_BARRIO_LABORAL`, `COD_CALLE_LABORAL`, `ALTURA_LABORAL` distintos de NULL y de 0; `DOMICILIO_LABORAL`, `DEPARTAMENTO_LABORAL` distintos de NULL y de vacío). Si no hay datos, en el alta queda en NULL y en la actualización se conserva el que ya tenía el cliente. Así se respeta la macro `CRMPIDELAB`, que en `crm_paso3` oculta esos controles.
- **Cliente existente:** pasa a leer los datos laborales de `PRE_CONFIG_CLIENTE`. Hoy no los lee y usa valores que quedaron de la iteración anterior.
- **Se mantiene de DESARROLLO:** mensajes de agregados (`PROC_GUARDAR_MENSCLI_AGREGADO`), datos de mascota, historial de cambio de nombre PRJ_COL_JDPAZ y la marca `ES_AGREGADO_CRM`.
- **No se trae de Plenitud:** el bloque `BAJA = 1` que inserta la alerta `ALERTA VIGENCIA EXEPAZ` en `MENSAJES_CLIENTES`. Allá nunca se ejecuta porque `:BAJA` no se carga.
- La firma no cambia (`COD_CONFIGURACION INTEGER`, sin salidas).

## Capabilities

### New Capabilities
- `pre_config_cliente/confirmacion-integrantes-clientes`: cómo se graban en `CLIENTES` y `DOMICILIOS` los integrantes de una solicitud al confirmarla. Cubre las cuatro partes del nombre, los campos de calle, el domicilio principal con o sin barrio y el domicilio laboral condicional.

### Modified Capabilities
_(ninguna: `pre_config_cliente/sincronizacion-datos-mascota-cliente` no cambia sus requisitos)_

## Impact

- **Código/formulario afectado:** ningún formulario cambia. Cambia el SP `PROC_ACT_CLIENTES_PRE_CONFIG`, que se invoca solo desde `PROC_CONFIR_VENTA_PRE_CONFIG`. Consumidores según `JKMT_DONDE_SE_USA`, todos con riesgo **MEDIO** (cambia la lógica interna, la firma es la misma):
  - `abm/AutorizarVentaTemporal` (riesgo MEDIO): `BTNAUTORIZAR_CLICK` → `configVentaPreConfig`.
  - `abm/modificarcontratos` (riesgo MEDIO): `FORM_SCRIPTS` → `insertarDefinitivamenteBeneficiarios`.
  - `abm/crm_paso6`, `abm/vss_paso5`, `abm/sf_paso6`, `abm/cotizador_paso_4` (riesgo MEDIO): `FORM_SCRIPTS` → `ws_crm_guardar_contrato_final`.
  - En todos, cambian los domicilios grabados: se suman los campos de calle, y el domicilio laboral ya no se crea vacío.
- **Tools MCP:** ninguna estructural. El script se aplica con `firebird-desarrollo` dentro del flujo de `jkmate-apply`.
- **Cambios de BD:** `CREATE OR ALTER PROCEDURE PROC_ACT_CLIENTES_PRE_CONFIG` en `db-scripts/pre_config_cliente/pendientes/proc_act_clientes_pre_config.sql`, con su respaldo en `rollback/`. No hay cambios de esquema: DESARROLLO ya tiene todas las columnas usadas.
- **Dependencias nuevas (`dependencias.json`):** ninguna.
- **Prerrequisitos para desplegar en Plenitud** (fuera de este change): Plenitud no tiene `PROC_GUARDAR_MENSCLI_AGREGADO`, y su `TR_CLIENTES_NOMBRES` no tiene el tope de 100 caracteres ni omite partes vacías (change `dm-registrocliente-nombre-desagregado`). Hay que llevar ambos antes que este SP. Además, en Plenitud no existe la categoría `1073741858` ("Observaciones agregados") en `CAT_MENSAJE`, que usa `PROC_GUARDAR_MENSCLI_AGREGADO`: si una solicitud trae `PRE_CONFIG_CLIENTE.MENSAJE`, la confirmación falla por FK. Ese campo solo lo graba `setObservacionesVendedor` desde `modificarcontratos`, habilitado por la macro `CRMOBSVEND`. Decisión: en Plenitud se apaga `CRMOBSVEND` (app 10) antes de desplegar este SP.

**Fuera de alcance:** corregir los datos históricos (completar las partes 2 en `CLIENTES` desde `PRE_CONFIG_CLIENTE`, unos 7614 casos en plenitud-test-viejo, y recalcular `NOMBRE` en unos 9564 clientes desalineados), que se decide aparte; el bloque de alerta de baja de Plenitud; la longitud de `NOMBRE_SOLO`/`APELLIDO_SOLO` en la rama de actualización.

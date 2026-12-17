**Ticket JKmate:** #75561 -- VISUALIZACION DE LOS PLANES QUE TENEMOS!

## Why

Organización Martínez (OMSA) vende tres planes (Comunidad, OMSA y Básico) y los carga todos con la
plantilla "PLANTILLA SERV SOC". En el buscador de deudas de Imputación y Facturación, un cliente con dos
carnets ve dos filas idénticas: "Descripcion" y "Descripción contrato" muestran las dos "PLANTILLA SERV
SOC", y no se sabe qué carnet es de qué plan. El cliente pidió crear una plantilla por plan, pero el plan
ya está registrado en cada integrante del carnet: lo que falta es mostrarlo. Con plantillas nuevas solo
se distinguirían los carnets nuevos, se dependería de que el operador elija bien la plantilla y habría que
mantener varias plantillas con la misma configuración.

## What Changes

- `PROC_GET_DEUDAS_X_CLIE`: en las tres ramas de `CUOTAS_PERIODICAS` (por configuración, por cliente y
  por propuesta), `DESCRIPCION_CONTRATO` deja de repetir `CONFIG_CUOTAS_PERIODICAS.DESCRIPCION` y muestra
  los planes de los integrantes vigentes del carnet (`CONFIG_CUOTA_PER_CLIENTES.COD_PLAN_SERVICIO` ->
  `PLAN_SERVICIOS_SOCIALES.DESCRIPCION`), separados por coma y recortados a 50 caracteres.
- Si el carnet no tiene integrantes vigentes con plan, `DESCRIPCION_CONTRATO` conserva el valor actual
  (`CONFIG_CUOTAS_PERIODICAS.DESCRIPCION`), así que las cuotas periódicas que no son de servicios sociales
  no cambian.
- Las ramas de `CUOTAS` (créditos) y `DOCUMENTOS_FONDOS` no cambian.
- El script parte de la versión vigente en DESARROLLO, que es la del script central 94 (change
  `dm-ticket-69531-pagos-titulares-retirados`, macro `ESTREACORI`), y la conserva.
- No se crean plantillas ni se corrigen datos: los carnets existentes muestran su plan sin tocarlos.

## Capabilities

### New Capabilities
- `imputyfacturacion/plan-carnet-buscador-deudas`: el buscador de deudas (`getDeudasXClie`) identifica
  el plan de cada carnet de servicios sociales en la columna "Descripción contrato".

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario**: ningún cambio en `JK3-ADA/Forms/1111111704-imputyfacturacion` (formulario
  `abm/imputyfacturacion`, hoy tomado por APELAEZ) ni en el browser `getDeudasXClie`. El JS
  (`FORM_SCRIPTS`, `buscarDeuda`/`Continuar`) solo usa `COD_CONFIGURACION_SALIDA` y `TABLA` de lo
  seleccionado; no lee `DESCRIPCION_CONTRATO`.
- **Tools MCP para el cambio estructural**: ninguna (sin controles, columnas ni eventos).
- **Cambios de BD**: `CREATE OR ALTER` de `PROC_GET_DEUDAS_X_CLIE` con la misma firma.
  Script: `db-scripts/imputyfacturacion/pendientes/01-PROC_GET_DEUDAS_X_CLIE-plan-carnet.sql`; estado
  previo en `db-scripts/imputyfacturacion/rollback/`. Sin cambios de esquema.
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - Browser `getDeudasXClie` (riesgo MEDIO): llama a `PROC_GET_DEUDAS_X_CLIE`, que cambia solo la
    lógica interna con la misma firma. Muestra el plan en "Descripción contrato" para los carnets de
    servicios sociales.
  - `abm/imputyfacturacion` / `FORM_SCRIPTS` (riesgo MEDIO): abre `getDeudasXClie` en `buscarDeuda`; no
    usa la columna modificada.
- **Todos los clientes**: el procedimiento es compartido. En cualquier base, los carnets con integrantes
  con plan pasan a mostrar el plan en "Descripción contrato" en lugar de repetir la descripción.
- **Despliegue en OMSA**: la copia de prueba de OMSA (`omsasersoc-test`) tiene la versión previa al script
  94 (hash del fuente `7536710032106760372`). Desplegar esta versión lleva también el cambio de estados
  reactivables, que sin la macro `ESTREACORI` configurada no altera nada. Hay que confirmar la versión en
  la base real de OMSA antes de desplegar.
- **Dependencias nuevas en `dependencias.json`**: ninguna.

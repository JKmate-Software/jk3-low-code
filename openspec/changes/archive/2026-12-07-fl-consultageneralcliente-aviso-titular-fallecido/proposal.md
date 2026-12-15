**Tarea JKmate:** #7128 -- Aviso "titular fallecido" en Consulta General de Cliente (Tepic)
**Ticket JKmate:** #71306 -- Estatus de fallecido al titular

## Why

El ticket 71306 pide que, al consultar la pantalla de consulta general, "se visualice un texto o
estado que diga titular fallecido". El change archivado `consultageneralcliente-titular-fallecido`
(2026-09-08) solo agregó la columna "Fallecimiento" con la fecha a `GRILLAHOJA2`: está al final de una
grilla ancha (no se ve sin scroll horizontal), no distingue si la persona es el titular y no dice
"titular fallecido". Quien atiende puede no enterarse de que el titular de una propuesta falleció.

## What Changes

- Nuevo aviso en `abm/consultageneralcliente`, arriba de `GRILLAHOJA2` (panel "Propuesta,
  Parcelas"): un HTMLBOX con un `alert alert-danger` de Bootstrap que lista **todas** las propuestas
  del resultado cuyo titular está fallecido, una línea por propuesta: "La propuesta 14922 tiene el
  titular fallecido (06/07/2026)".
- El aviso aparece aunque el cliente buscado no sea el titular (ej. se busca a un beneficiario y el
  titular de ese contrato falleció): se arma con todas las filas que devuelve
  `contratosClientesPar`, que ya trae a todas las personas de cada contrato del cliente buscado.
- Titular = fila con `TIPO_CARACTER = 'Titular'` (decide el catálogo `CARACTER_TITULARES`); un
  `TIPO_CARACTER` nulo o distinto de 'Titular' (incluido 'Co-Titular') no dispara el aviso.
- Sin propuestas con titular fallecido el aviso queda vacío y oculto; se limpia al buscar otro
  cliente.
- La columna "Fallecimiento" de `GRILLAHOJA2` se mantiene sin cambios.
- El `callbackError` de `cargarContratosClientes()` pasa de `alert()` a `BSAlert()` (convención
  JK3; se toca la misma función).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `consultageneralcliente/estado-titular-fallecido`: se agrega el requisito del aviso "titular
  fallecido" por propuesta (ADDED). Los requisitos existentes (columna en `GRILLAHOJA2` y campo
  `FECHA_FALLECIMIENTO` de `PROC_CONTRATOS_CLIENTES_PAR`) no cambian.

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/1002011519-consultageneralcliente/eventos/1002011519-FORM_SCRIPTS.js`: funciones
    `cargarContratosClientes()` (arma el aviso) y `limpiarGrillas()` (lo vacía), más una función nueva
    para armar/mostrar el aviso.
  - Formulario `abm/consultageneralcliente` (codProceso 1002011519): control HTMLBOX nuevo dentro del
    panel `CONTROL_FORM_10020273` ("Propuesta, Parcelas"), antes de `GRILLAHOJA2`.
- **Tools MCP para el cambio estructural**: `crear_control` (HTMLBOX, `COD_TIPO_CONTROL` 29),
  `modificar_control` para renumerar `ORDEN` del panel, luego `compilar_y_previsualizar` + verificación
  en frío de `form.json`/`form.html`. Checkout del formulario con `jkmate-form-checkout`.
- **Cambios de BD**: sin cambios de esquema. Solo un fixture descartable en
  `db-scripts/consultageneralcliente/datos-prueba/titular-fallecido-con-beneficiarios.sql` para
  probar el caso "cliente buscado no es el titular" y "varias propuestas".
- **Dependencias nuevas a declarar en dependencias.json**: ninguna (`contratosClientesPar` ya está
  declarado).
- **Coordinación con otro change**: `dm-consultageneralcliente-mantencion-liberada` (archivado
  2026-12-02, migración central 82) reescribió `PROC_CONTRATOS_CLIENTES_PAR` y tocó
  `cargarContratosClientes()`/`GRILLAHOJA2` del mismo formulario. En PLENITEST la migración 82 (y la
  75, del mismo formulario) siguen pendientes y la copia montada del formulario no tiene esos cambios:
  hay que traer la versión de la central y aplicar esas migraciones antes de implementar (task 1).

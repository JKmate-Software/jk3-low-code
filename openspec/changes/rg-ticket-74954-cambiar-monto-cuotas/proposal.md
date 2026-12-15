**Ticket JKmate:** #74954 -- MODIFICAR CUOTA PERIODICA EN JK3

## Why

Oasis Norte necesita corregir, de a un cliente, el monto de las cuotas periódicas impagas ("la deuda"),
como hacía en desktop con la ficha "Cuotas periódicas sin restricción". En JK3 no puede: la búsqueda de
Modificar Cuotas Periódicas (`abm/ModificarCuota`) no encuentra ningún contrato de Oasis, porque
`CONSULTA_CO_TITULAR_FILTRO` busca en el grupo familiar (`CONFIG_CUOTA_PER_CLIENTES`, vacío en Oasis) y su
browser descarta al titular (`ORDEN NOT IN (0)`). Además el formulario no tiene ninguna acción para cambiar
el monto de una cuota. El ticket está en prioridad CRITICA. Análisis completo en
`docs/explorations/74954-modificar-cuota-periodica-validacion.md`.

## What Changes

- **Búsqueda de contratos sin grupo familiar**: SP nuevo `PROC_LIST_CONTRATOS_CUOTA_PER` y browser nuevo
  `BROW_PROC_LIST_CONTRATOS_CUOTA_PER`, que devuelven el contrato por su titular (`CONFIG_CUOTAS_PERIODICAS`)
  y por los integrantes del grupo familiar si los hay, con los mismos parámetros que usa el frame.
- **Hook en el frame compartido** `abm/DlgBuscarContrado` (1111210199): `BuscaDatos` usa el browser que
  indique la variable global opcional `FRAME_BUSCCONTRATO_BROWSER`; si no está definida, sigue usando
  `CONSULTA_CO_TITULAR_FILTRO`. ModificarCuota la define; los otros 4 formularios del frame no cambian.
- **Acción "Cambiar monto"** en la solapa Cuotas de ModificarCuota: sobre las filas seleccionadas de
  `GRID_CUOTAS`, pide el nuevo monto en un modal y llama a un SP nuevo, `PROC_SET_MONTO_CUOTAS_PER`, en una
  sola llamada con la lista de cuotas. El SP cambia `MONTO` solo en cuotas no usadas, recalcula descuentos,
  gastos y `TOTAL`, y devuelve el detalle de las cuotas cambiadas y salteadas con su motivo.
- Cada cambio exitoso registra un contacto con el monto anterior y el nuevo por cuota, usando
  `registrarContactoModCuota` del change `dm-modificarcuota-contacto-mod-cambio-cuota`.
- Sin cambios **BREAKING**: no se modifica ningún SP ni browser existente; el frame mantiene su
  comportamiento para quien no defina la variable.

Fuera de alcance: fijar el importe del contrato para las cuotas que se generen después
(`USAR_PRECIOS_CATEGORIA`, `CONFIG_CUOTAS_PER_FECHAIMPORTE`), pendiente de la respuesta del cliente
(msj 27800); y la edición de gastos, descuento o punitorio por cuota que permite desktop.

## Capabilities

### New Capabilities
- `modificar_cuota/busqueda-contratos-cuotas-periodicas`: encontrar desde Modificar Cuotas Periódicas un
  contrato por titular, documento, responsable o carnet, tenga o no grupo familiar cargado.
- `modificar_cuota/cambio-monto-cuotas`: cambiar el monto de cuotas periódicas impagas seleccionadas, solo
  si no fueron usadas, con detalle de salteadas y registro como contacto.

### Modified Capabilities
_(ninguna: no hay specs archivadas de este formulario; `registro-contactos-modificacion-cuotas` del change
de dm sigue sin archivar y no cambia su requisito, solo suma una acción que lo usa)_

## Impact

**Código / formulario afectado**
- `JK3-ADA/Forms/1111210252-ModificarCuota/` (`abm/ModificarCuota`, formulario en SOLICITUD APROBADA,
  sin montar): `FORM_SCRIPTS` (evento 1030) con la definición de `FRAME_BUSCCONTRATO_BROWSER` y las
  funciones del cambio de monto; botón nuevo en `TAB_CUOTA` y modal nuevo.
- `JK3-ADA/Forms/1111210199-DlgBuscarContrado/` (`abm/DlgBuscarContrado`, frame): `FORM_SCRIPTS`
  (función `BuscaDatos`, que está definida dos veces). **Hoy tomado por DENCINADEV-PROMED desde el
  28/08/2025**: hay que conseguir que lo libere antes de implementar esa parte.
- Formularios que usan el frame y no deben cambiar: `abm/AutorizarVenta` (1111210197),
  `abm/InformeCarnet` (1111210230), `abm/gestionpreventa` (111741685), `abm/gestorfirmaasesor` (111741686).

**Tools MCP (cambio estructural)**
- `crear_control` (botón `BTN_CAMBIAR_MONTO` en `TAB_CUOTA`, modal `MODAL_CAMBIAR_MONTO` con sus
  controles), `crear_evento_control` (click), edición de `FORM_SCRIPTS` de ambos formularios,
  `compilar_y_previsualizar`.
- `crear_webservice_desde_procedure` (`PROC_SET_MONTO_CUOTAS_PER`, linkeado a 1111210252).
- `crear_browser` + `agregar_parametro_entrada_browser` + `agregar_columna_salida_browser`
  (`BROW_PROC_LIST_CONTRATOS_CUOTA_PER`), `linkear_browser_formulario` a 1111210199 y 1111210252.
- `tomar_formulario_vcs`/`enviar_formulario_vcs` vía `jkmate-form-checkout` para ambos formularios.

**Base de datos** (scripts en `db-scripts/ModificarCuota/pendientes/`, se aplican con confirmación
explícita del desarrollador)
- `CREATE OR ALTER PROCEDURE PROC_LIST_CONTRATOS_CUOTA_PER` (nuevo).
- `CREATE OR ALTER PROCEDURE PROC_SET_MONTO_CUOTAS_PER` (nuevo). Escribe `CUOTAS_PERIODICAS.MONTO` y
  `TOTAL`, y llama a `PROC_APLIC_DESC_RECAR_CUO_PER` (existente, sin cambios).
- Sin cambios de esquema. No se modifica ningún objeto existente: no aplica `JKMT_DONDE_SE_USA`.
- Pase a Oasis: además de estos objetos, el formulario arrastra el helper del change de dm; hacen falta
  en Oasis `PROC_INS_CONTACTO_MOD_CUOTA`, su webservice y la macro `CATM_MODCU` (hoy no existen en
  oasis-test).

**Dependencias nuevas a declarar en `dependencias.json`**
- ModificarCuota: webservice `PROC_SET_MONTO_CUOTAS_PER`, browser `BROW_PROC_LIST_CONTRATOS_CUOTA_PER`.
- DlgBuscarContrado: browser `BROW_PROC_LIST_CONTRATOS_CUOTA_PER`.

# registro-contactos-modificacion-cuotas Specification

## Purpose

Registrar automáticamente, como contacto del cliente, cada modificación que se hace con éxito sobre una afiliación desde Modificar Cuotas Periódicas, para que quede la trazabilidad de quién cambió qué y cuándo sin cargarlo a mano.

## Requirements

### Requirement: Categoría de contacto configurable con la macro CATM_MODCU
La categoría del contacto SHALL salir de la macro `CATM_MODCU` de `CONFIGURACION_GENERAL` (campo `VALOR_ENTERO`, referencia a `CAT_MENSAJE.COD_CATEGORIA_MENSAJE`). Si la macro no existe o su valor es NULL, el sistema MUST NOT registrar ningún contacto, y el formulario Modificar Cuotas Periódicas (`abm/ModificarCuota`, 1111210252) SHALL comportarse igual que antes del change.

#### Scenario: Macro sin configurar
- **WHEN** `CATM_MODCU` tiene `VALOR_ENTERO` NULL y el usuario parte una cuota con éxito
- **THEN** `PROC_INS_CONTACTO_MOD_CUOTA` devuelve `RESULTADO = 1` sin insertar en `MENSAJES_CLIENTES`, y el usuario ve solo el mensaje habitual de la acción

#### Scenario: Macro configurada en Plenitud
- **WHEN** `CATM_MODCU` tiene `VALOR_ENTERO = 2057` ("MOD CAMBIO CUOTA") y el usuario parte una cuota con éxito
- **THEN** se inserta una fila en `MENSAJES_CLIENTES` con `COD_CATEGORIA_MENSAJE = 2057`

#### Scenario: Categoría configurada inexistente
- **WHEN** `CATM_MODCU` tiene un `VALOR_ENTERO` que no existe en `CAT_MENSAJE`
- **THEN** `PROC_INS_CONTACTO_MOD_CUOTA` devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` y no inserta nada

### Requirement: Datos del contacto registrado
Cada contacto SHALL insertarse en `MENSAJES_CLIENTES` con:
- `COD_CLIENTE`: el cliente de la afiliación (`CONFIG_CUOTAS_PERIODICAS.COD_CLIENTE`);
- `COD_CONFIGURACION`: la afiliación;
- `COD_CATEGORIA_MENSAJE`: la categoría de `CATM_MODCU`;
- `COD_USUARIO`: el usuario logueado;
- `FECHA_HORA`: la fecha-hora del servidor;
- `LEIDO = 1`;
- `MENSAJE`: `CUOTA MODIFICADA DESDE MODIFICAR CUOTAS PERIODICAS - <acción> - <detalle>`.

El contacto SHALL verse en Consulta Mostrador Servicios Sociales (1000010134) > Contactos > "Titular actual" sin cambios en ese formulario.

#### Scenario: Contacto visible en Consulta Mostrador
- **WHEN** en Plenitud el usuario genera una sobre cuota con éxito en la afiliación 12345 y después abre esa afiliación en Consulta Mostrador > Contactos
- **THEN** en "Titular actual" aparece el contacto con la categoría "MOD CAMBIO CUOTA", el usuario, la fecha-hora y un mensaje que empieza con `CUOTA MODIFICADA DESDE MODIFICAR CUOTAS PERIODICAS - SOBRE CUOTA`

#### Scenario: Afiliación inexistente
- **WHEN** se invoca `PROC_INS_CONTACTO_MOD_CUOTA` con un `P_COD_CONFIGURACION` que no existe en `CONFIG_CUOTAS_PERIODICAS`, con la macro configurada
- **THEN** devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` y no inserta nada

#### Scenario: Usuario inexistente
- **WHEN** se invoca `PROC_INS_CONTACTO_MOD_CUOTA` con un `P_COD_USUARIO` nulo o que no existe en `USUARIOS`, con la macro configurada
- **THEN** devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` y no inserta nada

### Requirement: Un contacto por cada acción exitosa
Con la macro configurada, el formulario SHALL registrar un contacto después de que termine con éxito cada una de estas acciones, y MUST NOT registrarlo si la acción falla o el usuario la cancela:

| Acción | Webservice | Acción en el mensaje |
|---|---|---|
| Anular Cuota (`CONTROL_FORM_111122412`) | `PROC_ANULAR_CUOTA_PER` | `ANULAR CUOTA` |
| Eliminar Cuotas (`CONTROL_FORM_111122410`) | `PROC_ELIMINAR_CP` | `ELIMINAR CUOTAS SIN IMPUTAR` |
| Partir Cuota (`BTN_GUARDAR` de `ML_PARTIRCUOTA`) | `PROC_PARTIR_CUOTA_PER` | `PARTIR CUOTA` |
| Sobre Cuota (`CONTROL_FORM_111122428` de `MODAL_SOBRECUOTA`) | `PROC_SOBRECUOTA_CUOTA_PER` | `SOBRE CUOTA` |
| Gen Cuota (`CONTROL_FORM_111122435` de `ModalAddCuotas`) | `generarCuotasPeriodicas` | `GENERAR CUOTAS` |
| Act Fecha Venc (`CONTROL_FORM_111122453` de `MODAL_ACTFVENC`) | `PROC_SET_DATOS_VENC_CONFIG` | `ACTUALIZAR DATOS DE VENCIMIENTO` |
| Act. Cliente (`CONTROL_FORM_11239785` de `MODAL_CLIENTE`) | `PROC_UPDATE_CUOTAS_CLI` | `CAMBIO DE RESPONSABLE DE PAGO` |
| Suspendido hasta (`btnGuardarFechaSus`) | `wsSetSuspendidoHasta` | `SUSPENDIDO HASTA` |
| Guardar descuento (`CONTROL_FORM_111122398`) | `PROC_INS_DESCU_FIJOS_CUOTA_PER` | `ALTA DE DESCUENTO` |
| Borrar descuento (grilla `GRID_DESCUENTO`) | `PROC_ELI_DESC_FIJOS_X_CONFIG` | `BAJA DE DESCUENTO` |
| Guardar gasto (`BTN_GUARDARGASTOS`) | `PROC_INS_GASTOS_FIJOS_CUOTA_PER` | `ALTA DE GASTO` |
| Borrar gasto (grilla `GRID_GASTOS`) | `PROC_ELI_GASTOS_FIJOS_X_CONFIG` | `BAJA DE GASTO` |

El detalle SHALL identificar lo modificado: cuota y pago, montos, fechas, cantidad o cliente nuevo, según la acción.

#### Scenario: Partir cuota exitoso
- **WHEN** el usuario parte la cuota 12, pago 1, con monto a dividir 5000 y `PROC_PARTIR_CUOTA_PER` devuelve `RESULTADO` distinto de -1
- **THEN** se registra un contacto cuyo mensaje incluye `PARTIR CUOTA`, la cuota 12, el pago 1 y el monto 5000

#### Scenario: Acción con error
- **WHEN** `PROC_SOBRECUOTA_CUOTA_PER` devuelve `RESULTADO = -1`
- **THEN** se muestra su `MENSAJE_ERROR` como hasta ahora y no se registra ningún contacto

#### Scenario: Usuario cancela la confirmación
- **WHEN** el usuario presiona Eliminar Cuotas y responde que no en la confirmación
- **THEN** no se llama a `PROC_ELIMINAR_CP` ni se registra ningún contacto

#### Scenario: Eliminar cuotas sin resultado del SP
- **WHEN** el usuario confirma Eliminar Cuotas y la llamada a `PROC_ELIMINAR_CP` no da error
- **THEN** se registra un contacto `ELIMINAR CUOTAS SIN IMPUTAR` (el SP no devuelve resultado que permita distinguir si eliminó cuotas)

#### Scenario: Cambio de responsable de pago
- **WHEN** el usuario elige otro cliente en `MODAL_CLIENTE` y `PROC_UPDATE_CUOTAS_CLI` devuelve `RESULTADO` distinto de -1
- **THEN** se registra un contacto `CAMBIO DE RESPONSABLE DE PAGO` con el código y nombre del cliente nuevo

### Requirement: Un solo contacto por acción masiva
Una acción que modifica varias cuotas en una sola operación SHALL registrar un único contacto. En la anulación con varias cuotas seleccionadas en `GRID_CUOTAS`, el contacto MUST listar solo las cuotas y pagos que `PROC_ANULAR_CUOTA_PER` anuló con éxito, y MUST NOT registrarse si no se anuló ninguna.

#### Scenario: Anulación masiva parcial
- **WHEN** el usuario selecciona las cuotas 3, 4 y 5 (pago 1), confirma Anular Cuota, y `PROC_ANULAR_CUOTA_PER` anula 3 y 4 pero devuelve `RESULTADO = -1` para la 5
- **THEN** se registra un solo contacto `ANULAR CUOTA` que lista la cuota 3 pago 1 y la cuota 4 pago 1, sin la cuota 5

#### Scenario: Anulación masiva sin éxitos
- **WHEN** `PROC_ANULAR_CUOTA_PER` devuelve `RESULTADO = -1` para todas las cuotas seleccionadas
- **THEN** no se registra ningún contacto

#### Scenario: Anulación de una sola cuota
- **WHEN** el usuario selecciona una sola cuota y la anulación termina con éxito
- **THEN** se registra un contacto `ANULAR CUOTA` con esa cuota y pago

#### Scenario: Generar cuotas
- **WHEN** el usuario genera 6 cuotas desde `ModalAddCuotas`
- **THEN** se registra un solo contacto `GENERAR CUOTAS` con la cantidad 6 y la fecha hasta la que se emitió

### Requirement: Aviso si falla el registro del contacto
Si la acción terminó con éxito pero `PROC_INS_CONTACTO_MOD_CUOTA` devuelve `RESULTADO = 0` o la llamada falla, el usuario SHALL ver un aviso de que la operación se realizó pero no se pudo registrar el contacto, junto con el motivo. La acción MUST NOT revertirse.

#### Scenario: Falla el registro
- **WHEN** el usuario genera una sobre cuota con éxito y `PROC_INS_CONTACTO_MOD_CUOTA` devuelve `RESULTADO = 0` con `MENSAJE_ERROR`
- **THEN** la sobre cuota queda generada y el usuario ve el aviso de que no se pudo registrar el contacto, con ese `MENSAJE_ERROR`

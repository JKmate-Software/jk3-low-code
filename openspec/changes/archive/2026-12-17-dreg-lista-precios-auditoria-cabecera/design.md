# Design

## Context

Ver proposal.md (Why). El formulario `abm/ListaPrecioArticulos` (1111210196) es un ABM simple sobre `LISTAS_PRECIOS_ARTICULOS` con un solo evento propio (`FORM_SCRIPTS`: `DATOSLOGIN()`, carga de `CODIGO` desde el querystring `clave`, apertura del detalle en un modal). Guardar lo hace la plataforma, sin webservice propio. La auditoria del detalle ya existe en Promed (`AUDITORIA_DET_LISTA_PRECIO`, `PROC_GET_AUDIT_LISTA_PRECIO`, boton y modal en `abm/DetallePrecioArticulos`) y es el patron a seguir.

## Goals / Non-Goals

**Goals:**
- Saber usuario, fecha y estado de cada alta y modificacion de la cabecera, con consulta desde el propio formulario.
- Seguir el patron de la auditoria del detalle para que Promed vea algo conocido.

**Non-Goals:**
- Auditar la baja, otras pestanas, ni cambios hechos fuera de este formulario (scripts, otros formularios, la pantalla "Crear lista").
- Impedir el guardado si falla la auditoria.

## Decisions

1. **Eventos JS + webservice, no trigger de base.** `onAfterInsertRecord(clave, row, event)` y `onAfterUpdateRecord(clave, row, event)` llaman a `PROC_INS_AUDIT_LISTA_PRECIO_CAB` con `COD_USUARIO: _usuario.COD_USUARIO` (el mismo origen que usa Detalle). Un trigger veria cualquier cambio pero no conoce al usuario de la aplicacion (solo el usuario de base). Alternativa descartada; fue decision ya tomada con el desarrollador.
2. **Foto del estado nuevo, no pares antes/despues.** El procedure lee la fila de `LISTAS_PRECIOS_ARTICULOS` ya guardada y la copia entera a la tabla de auditoria (igual que `AUDITORIA_DET_LISTA_PRECIO`). Evita leer el estado previo desde JS. Los campos modificados se calculan al consultar, comparando cada foto con la anterior de la misma lista.
3. **No grabar si no cambio nada.** En `MODIFICACION`, el procedure compara con la ultima foto de la lista (`IS NOT DISTINCT FROM` columna a columna) y omite el insert si es igual. Asi un guardado sin cambios, o un cambio en una columna no auditada, no ensucia el historial.
4. **Punto de partida opcional (`INICIAL`).** Una lista creada antes de esta auditoria no tiene foto previa; su primera modificacion quedaria sin "antes". Un script aparte inserta una foto `INICIAL` por cada lista existente. Es un `INSERT` masivo en la base del cliente y necesita su propio ok; si no se aplica, la primera modificacion de una lista vieja se muestra como "Sin estado anterior registrado".
5. **Contrato `RESULTADO`/`MENSAJE_ERROR` solo para validaciones** del procedure de alta (parametros faltantes, accion invalida, lista inexistente). Los errores de base se propagan sin `WHEN` (convencion `firebird-conventions`). El procedure de consulta devuelve filas, sin contrato.
6. **Nombres.** `AUDITORIA_LISTA_PRECIO_CAB` (26 caracteres), `GEN_AUDITORIA_LISTA_PRECIO_CAB` (30), `PROC_INS_AUDIT_LISTA_PRECIO_CAB` y `PROC_GET_AUDIT_LISTA_PRECIO_CAB` (31, justo en el limite de Firebird 3). Parametros con prefijo `P_`. El webservice usa el mismo nombre que el procedure; verificar contra `PARAMS_METODOS_WEBSERV` los nombres registrados antes de invocar.
7. **Ventana de historial.** Control `MODAL` con filtros de fecha (`INPUT DATE2`, convertidos con `moment` a `YYYY-MM-DD` antes de enviar) y una tabla HTML renderizada por JS, igual que `Modal_Detalle` y el historial de Detalle. Boton habilitado solo con `CODIGO` cargado, como `btnDetListaPrecio`.

## Risks / Trade-offs

- [La auditoria falla despues de guardar y la lista queda sin registro] → `BSAlert` con el error; el desarrollador puede reintentar guardando de nuevo (el procedure omite duplicados).
- [`_usuario` no definido en este formulario] → verificar en la prueba que `DATOSLOGIN()` lo carga; si no, usar la misma fuente que `abm/DetallePrecioArticulos`.
- [Dos guardados casi simultaneos o un cambio hecho desde otro lugar entre el guardado y la auditoria] → la foto refleja el estado al momento de auditar; es aceptable para este uso.
- [DESARROLLO desalineado con promed: la tabla de promed puede tener columnas que DESARROLLO no (por ejemplo `PERMITE_EDITAR_PRECIO`), que no se auditan por no estar en la pestana pedida] → confirmar con `describe-table` en `promed-test` antes de aplicar; si Promed quiere auditarlas hay que agregarlas a la tabla y a los dos procedures.
- [Los scripts se aplican en una base de cliente] → los corre el desarrollador o el agente solo con su ok explicito, siempre en `promed-test` primero.

## Migration Plan

1. Aplicar `auditoria-lista-precio-cab.sql` en `promed-test` (tabla, generador, indice, 2 procedures). Rollback: los `DROP` del encabezado.
2. Opcional, con ok aparte: `auditoria-lista-precio-cab-baseline.sql`.
3. Crear los webservices, linkearlos, armar el formulario en DESARROLLO, compilar y subir a promed desde el IDE.

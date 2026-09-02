## Context

Ver `proposal.md` - Why. Contexto tecnico relevante para las decisiones de abajo:

- `abm/crm_facturacion` es un formulario JK3 multi-tenant: la misma base de codigo (eventos
  `FORM_ONLOAD`/`FORM_SCRIPTS`) corre para varios clientes distintos, cada uno con su propia fila
  en `CONFIGURACION_GENERAL`. Un valor por defecto fijo en el control (campo `POR_DEFECTO` del
  control `COD_COMERCIALIZADORA`, hoy vacio) seria el mismo para todos los clientes y no se podria
  ajustar sin recompilar el formulario - por eso el default tiene que resolverse en runtime contra
  la macro `CRMCOMERDF`, no fijarse en el diseñador.
- El control `COD_COMERCIALIZADORA` es un SELECT AJAX (tipo 17) con dataset
  `SELECT * FROM PROC_GET_COMERCIALIZADORAS` (clave `COD_ENTIDAD`, texto `NOMBRE`). El patron real
  encontrado para preseleccionar este tipo de control en otro formulario de este mismo repo es
  `JKSelectInstances["<id>"].selectItem(codigo, texto)` - requiere codigo y texto explicitos, no
  resuelve el texto solo a partir del codigo.
- Ya existen en el catalogo general (no hace falta crear nada): `PROC_GET_CONFIG_GENERAL_X_MACRO`
  (lee `CONFIGURACION_GENERAL` por macro, devuelve entre otros `VALOR_ENTERO`) y
  `ws_comercializadora_x_cod` (`SELECT * FROM PROC_GET_COMERCIALIZADORAS WHERE
  COD_ENTIDAD=@COD_ENTIDAD`), pero ninguno esta vinculado hoy a `abm/crm_facturacion`.
- Este mismo formulario ya usa el patron de llamar a un webservice de macro directo desde
  `FORM_SCRIPTS` para otra macro (`CRMCONCONT`, via `ws_crm_varibles_moneda`) - es un patron en uso
  real, no una convencion solo documentada.

## Goals / Non-Goals

**Goals:**
- Resolver el valor por defecto en runtime contra `CONFIGURACION_GENERAL` (macro `CRMCOMERDF`),
  sin fijarlo en el diseñador del control.
- Que la precarga nunca pise una eleccion manual del usuario, incluso si esa eleccion ocurre
  mientras las llamadas de precarga todavia estan en curso (ver Decisiones).

**Non-Goals:**
- No se ataca el mismo problema en otros pasos del stepper ni en otros formularios (`Fuera de
  alcance` en `proposal.md`).
- No se adopta el mecanismo declarativo de "requisitos" (macros precargadas server-side) para este
  cambio - ver Decision 1.

## Decisions

### 1. Llamada directa a webservice en FORM_ONLOAD, no el mecanismo de "requisitos" server-side
Las convenciones documentadas del repo mencionan un mecanismo declarativo (`REQUISITOS` /
`PROC_SIST_REQUISITOS`, tipo `Macro`) para precargar macros de `CONFIGURACION_GENERAL` server-side
y evitar una llamada directa desde el cliente. Se investigo su uso real: el formulario
`crm_facturacion` ya tiene declarada una fila de tipo `Macro` (`CRMCONCONT`) en
`PROC_SIST_REQUISITOS`, pero el codigo JS vigente de este mismo formulario **no la consume** por
ese mecanismo - en cambio, llama directo a un webservice (`ws_crm_varibles_moneda`) pasando la
macro por parametro. No se encontro en ningun formulario de este repo un ejemplo funcionando de
como un valor de `REQUISITOS` termina expuesto en el JS del cliente.

**Decision**: replicar el patron que si esta confirmado funcionando (llamada directa a
`PROC_GET_CONFIG_GENERAL_X_MACRO` desde `FORM_ONLOAD`/`FORM_SCRIPTS`), en vez de apoyarse en un
mecanismo cuyo lado de consumo no se pudo verificar. Si mas adelante se confirma como se consume
`REQUISITOS` en JS, migrar este y `CRMCONCONT` juntos es un cambio aislado, no bloqueante para esta
propuesta.

### 2. Resolver el texto a mostrar con `ws_comercializadora_x_cod`, no filtrando el dataset completo
Alternativa descartada: pedir el dataset completo (`PROC_GET_COMERCIALIZADORAS`, sin filtro) y
buscar el `COD_ENTIDAD` devuelto por la macro en el cliente. Se descarta porque ya existe un
webservice (`ws_comercializadora_x_cod`) que filtra por `COD_ENTIDAD` del lado del servidor -
usarlo evita traer y recorrer una lista completa de comercializadoras solo para resolver un texto,
y sigue el mismo patron `_x_cod` ya usado en otros puntos del repo para este tipo de resolucion.

### 3. Guard contra pisar la seleccion manual, chequeado dos veces
La condicion "no pisar una seleccion manual" (ver `proposal.md` - What Changes) tiene una carrera
posible: las dos llamadas a webservice son asincronas, asi que el usuario podria seleccionar algo
a mano en la ventana de tiempo entre que se dispara `PROC_GET_CONFIG_GENERAL_X_MACRO` y que
responde `ws_comercializadora_x_cod`. Chequear `$("#COD_COMERCIALIZADORA").val()` una sola vez, al
arrancar la funcion, no cubre ese caso.

**Decision**: chequear el valor del control dos veces - una vez antes de disparar la primera
llamada (evita el trabajo si el usuario ya eligio algo al momento de cargar la pagina) y otra vez
justo antes de llamar a `selectItem(...)`, dentro del callback de exito de
`ws_comercializadora_x_cod` (evita pisar una eleccion hecha mientras las llamadas estaban en
curso). Ver los escenarios correspondientes en
`specs/crm_facturacion/comercializadora-por-defecto/spec.md`.

## Risks / Trade-offs

- [Riesgo] La macro `CRMCOMERDF` apunta a un `COD_ENTIDAD` que ya no existe o esta inactivo en
  `PROC_GET_COMERCIALIZADORAS` -> Mitigacion: `ws_comercializadora_x_cod` devuelve cero filas, la
  funcion no hace nada y el control queda vacio - mismo tratamiento que "macro sin valor" (ver
  spec, Scenario "Codigo de macro sin comercializadora vigente").
- [Riesgo] Dos llamadas asincronas encadenadas agregan latencia visible en el `FORM_ONLOAD` -
  Mitigacion: ambas son consultas puntuales por clave (`CONFIGURACION_GENERAL` por macro,
  `PROC_GET_COMERCIALIZADORAS` por `COD_ENTIDAD`), no consultas pesadas; no se justifica
  optimizarlas en un solo webservice para este alcance.
- [Riesgo] Si en el futuro se confirma el mecanismo de `REQUISITOS` como forma oficial de precarga
  server-side, este cambio y `CRMCONCONT` quedarian usando el patron "viejo" (llamada directa) -
  Mitigacion: no bloquea esta propuesta (Decision 1); queda como candidato a una migracion
  separada si se decide adoptar `REQUISITOS` mas adelante.

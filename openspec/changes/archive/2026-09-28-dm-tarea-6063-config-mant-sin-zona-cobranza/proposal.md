**Tarea JKmate:** #6063 -- PROC_INSERT_CONFIG_MANT: fallback a zona de cobranza 10 inexistente al crear medio de cobro

## Why

Cuando `PROC_INSERT_CONFIG_MANT` recibe `COD_MEDIO_COBRO` en NULL, crea un medio de cobro sobre
`COALESCE(COD_ZONA_COBRANZA_X_DEFECTO, 10)`. La zona 10 no existe (ni en Honduras ni en DESARROLLO),
y 5 de 20 categorías de Honduras (34 de 251 en DESARROLLO) no tienen zona por defecto.

La versión actual del SP (change `ap-alta-cuotas-periodicas-mant-flujo-completo`, ya desplegada en
DESARROLLO) corta ese caso en la validación V11, pero lo hace apoyándose en el mismo literal 10:
calcula `ZONA_COBRANZA_A_USAR = COALESCE(zona, 10)` y verifica que exista. Esto tiene dos problemas.
El mensaje le habla al usuario de una "zona 10" que nadie configuró, y si algún día se crea una zona
con código 10, las categorías sin zona la usarían sin avisar y V11 dejaría de cortar.

## What Changes

- V11 de `PROC_INSERT_CONFIG_MANT` pasa a validar la configuración, no la existencia de un
  fallback: si `COD_MEDIO_COBRO` es NULL y la categoría efectiva no tiene
  `COD_ZONA_COBRANZA_X_DEFECTO`, devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que nombra la
  categoría y le indica al operador que seleccione o cree un medio de cobro. No escribe nada.
- Se elimina el literal 10 y la variable `ZONA_COBRANZA_A_USAR`. El alta automática del medio de
  cobro (`PROC_INSERT_MEDIOS_COBROS_API`) usa directamente `COD_ZONA_COBRANZA_X_DEFECTO`.
- Se elimina el `EXISTS` contra `ZONA_COBRANZA`: la FK `FK_CAT_CUOTAS_PERIODICAS12` ya garantiza que
  una zona por defecto informada existe.
- Se actualizan el comentario de V11 y la línea `Ultima modificacion` del encabezado del SP.
- La firma del SP no cambia: mismos 11 parámetros de entrada y mismas 3 salidas
  (`COD_CONFIGURACION`, `RESULTADO`, `MENSAJE_ERROR`).

## Capabilities

### New Capabilities
- `alta_cuotas_periodicas_mant/medio-cobro-automatico-alta-mantenimiento`: reglas del alta de
  mantenimiento cuando no se informa medio de cobro (creación automática sobre la zona por defecto
  de la categoría, y rechazo explícito cuando esa zona no está configurada).

### Modified Capabilities
(ninguna: no hay spec archivada del formulario en este repositorio)

## Impact

**Código / formulario afectado**
- `JK3-ADA/Forms/111741591-alta_cuotas_periodicas_mant/` (`abm/alta_cuotas_periodicas_mant`): sin
  cambios de código. Es el único consumidor del SP según `JKMT_DONDE_SE_USA`.
- Consumidores relevados con `JKMT_DONDE_SE_USA('PROC_INSERT_CONFIG_MANT', NULL, NULL, NULL)`:
  - `abm/alta_cuotas_periodicas_mant`, evento `BTN_GENERAR_CLICK` del control `BTN_GENERAR`, vía el
    webservice `PROC_INSERT_CONFIG_MANT` (111741576). **Riesgo MEDIO**: solo cambia la lógica
    interna, la firma queda igual. El evento ya lee `RESULTADO`/`MENSAJE_ERROR`, y además bloquea en
    JS el envío sin medio de cobro, así que desde este formulario el camino nuevo no se alcanza. El
    impacto observable es nulo mientras esa validación JS siga.
  - El mismo webservice registrado a nivel formulario (sin evento puntual): es el mismo consumidor.

**Tools MCP**
- Ninguna tool de estructura (`crear_control`, `modificar_*`): no hay cambios en el formulario.
- `query_database` (solo lectura) para verificar el resultado después de aplicar el script.

**Cambios de BD**
- `CREATE OR ALTER PROCEDURE PROC_INSERT_CONFIG_MANT`, con la misma firma. El script va en
  `db-scripts/alta_cuotas_periodicas_mant/pendientes/` y requiere confirmación explícita del
  desarrollador antes de ejecutarse.
- Sin cambios de esquema (tablas, FK, datos).

**Dependencias nuevas en `dependencias.json`**
- Ninguna.

**Riesgo de coordinación**
- El change `ap-alta-cuotas-periodicas-mant-flujo-completo` (APELAEZ) es dueño de la versión actual
  del SP. Si ese change vuelve a desplegar su script después de este, pisa la corrección. Hay que
  coordinar para que 6063 quede incorporado en su versión, o se aplique siempre después de ella, en
  cada instancia (DESARROLLO y Honduras).

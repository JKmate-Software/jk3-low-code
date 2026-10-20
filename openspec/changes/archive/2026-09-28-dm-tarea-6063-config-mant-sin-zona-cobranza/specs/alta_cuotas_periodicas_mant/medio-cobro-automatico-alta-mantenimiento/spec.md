## Purpose

Define cómo se comporta el alta de una cuota periódica de mantenimiento (`PROC_INSERT_CONFIG_MANT`)
cuando no se informa medio de cobro: cuándo crea uno automáticamente y cuándo rechaza el alta con
un mensaje claro.

## ADDED Requirements

### Requirement: Alta sin medio de cobro requiere zona de cobranza por defecto configurada
Cuando `PROC_INSERT_CONFIG_MANT` recibe `COD_MEDIO_COBRO` en NULL y la categoría efectiva del alta
(el `COD_CAT_CUOTA_PERIODICA` enviado o, si no se envía, el de la plantilla) tiene
`CAT_CUOTAS_PERIODICAS.COD_ZONA_COBRANZA_X_DEFECTO` en NULL, el SP SHALL devolver una única fila con
`RESULTADO = 0`, `COD_CONFIGURACION = NULL` y un `MENSAJE_ERROR` que identifique la categoría y le
indique al operador que seleccione o cree un medio de cobro para el cliente. El SP SHALL NOT crear
registros en `MEDIOS_COBROS`, `CONFIG_CUOTAS_PERIODICAS`, `CUOTAS_PERIODICAS_SERVICIOS`,
`CUOTAS_PERIODICAS`, `CONFIG_CUOTAS_PER_FECHAIMPORTE` ni `MENSAJES_CLIENTES`, y SHALL NOT consumir
`GEN_CONFIG_CUOTAS_PERIODICAS`.

#### Scenario: Categoría sin zona por defecto y sin medio de cobro
- **WHEN** se invoca `PROC_INSERT_CONFIG_MANT` con `COD_MEDIO_COBRO` NULL y una categoría efectiva con `COD_ZONA_COBRANZA_X_DEFECTO` NULL (por ejemplo la 3, PROTECCION INTEGRAL, en Honduras)
- **THEN** devuelve `RESULTADO = 0`, `COD_CONFIGURACION = NULL` y un `MENSAJE_ERROR` que menciona esa categoría y pide seleccionar o crear un medio de cobro
- **AND** no se inserta ninguna fila en `MEDIOS_COBROS` ni en `CONFIG_CUOTAS_PERIODICAS`

#### Scenario: El mensaje no menciona zonas inexistentes
- **WHEN** el alta se rechaza porque la categoría no tiene zona de cobranza por defecto
- **THEN** `MENSAJE_ERROR` no hace referencia a ningún código de zona de cobranza (en particular, no menciona la zona 10)

### Requirement: Alta sin medio de cobro crea el medio sobre la zona por defecto de la categoría
Cuando `PROC_INSERT_CONFIG_MANT` recibe `COD_MEDIO_COBRO` en NULL y la categoría efectiva tiene
`COD_ZONA_COBRANZA_X_DEFECTO` informado, el SP SHALL crear el medio de cobro con
`PROC_INSERT_MEDIOS_COBROS_API` usando exactamente esa zona, sin ningún valor de reemplazo, y
completar el alta con `RESULTADO = 1`.

#### Scenario: Categoría con zona por defecto válida
- **WHEN** se invoca `PROC_INSERT_CONFIG_MANT` con `COD_MEDIO_COBRO` NULL y una categoría efectiva con `COD_ZONA_COBRANZA_X_DEFECTO` informado (por ejemplo la 6, GRAMA CRUZ NORMAL, zona 2, en Honduras)
- **THEN** se crea un registro en `MEDIOS_COBROS` con `COD_ZONA_COBRANZA` igual a la zona por defecto de esa categoría
- **AND** la configuración se genera con ese medio de cobro y el SP devuelve `RESULTADO = 1` y el `COD_CONFIGURACION` generado

### Requirement: Alta con medio de cobro informado no depende de la zona por defecto
Cuando `PROC_INSERT_CONFIG_MANT` recibe `COD_MEDIO_COBRO` informado, el SP SHALL ignorar
`COD_ZONA_COBRANZA_X_DEFECTO` de la categoría (aunque sea NULL), SHALL NOT crear un medio de cobro
nuevo, y SHALL mantener el resto de las validaciones y el alta igual que antes de este cambio.

#### Scenario: Medio de cobro informado con categoría sin zona por defecto
- **WHEN** se invoca `PROC_INSERT_CONFIG_MANT` con un `COD_MEDIO_COBRO` existente del mismo cliente y una categoría efectiva con `COD_ZONA_COBRANZA_X_DEFECTO` NULL
- **THEN** el alta se genera con ese medio de cobro, no se crea ningún registro nuevo en `MEDIOS_COBROS`, y el SP devuelve `RESULTADO = 1`

#### Scenario: Consumidor actual sin cambios
- **WHEN** el operador genera un alta desde `abm/alta_cuotas_periodicas_mant` con el botón `BTN_GENERAR` (evento `BTN_GENERAR_CLICK`) y un medio de cobro seleccionado o creado
- **THEN** el comportamiento es el mismo que antes del cambio: el webservice `PROC_INSERT_CONFIG_MANT` devuelve `RESULTADO = 1` y el formulario muestra "Se han guardado las cuotas con éxito"

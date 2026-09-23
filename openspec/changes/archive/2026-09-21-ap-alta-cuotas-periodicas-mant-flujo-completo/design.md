## Context

Ver `proposal.md` — Why para la motivación. Acá solo las restricciones que condicionan el cómo.

**El SP es el dueño de la lógica.** `PROC_INSERT_CONFIG_MANT` resuelve hoy ~40 campos de
`CONFIG_CUOTAS_PERIODICAS` leyendo `PLANTILLAS_CUOTAS_PERIODICAS` y `CAT_CUOTAS_PERIODICAS`. La
pantalla solo le manda 9 parámetros. Cualquier dato que el operador elija y que el SP hoy deduce
tiene que entrar como parámetro nuevo, no replicarse en JS.

**`api/*.js` no se puede tocar.** Los archivos bajo `JK3-ADA/Forms/<form>/api/` tienen permisos
`-r--r--r--` y son idénticos entre formularios (md5 coincidente): son proyección de la plataforma
JK3, no del repo. `existePrecompilador()` y el global `_PRECOMPILADORES` viven ahí. Esto acota dónde
puede vivir el objeto de configuración.

**El scope global es compartido.** Todo el JS de eventos del formulario comparte `window` con
`apiJKMT.js`, `site.js`, `cControlesAjax.js`, `cFuncionesGrillas.js` y demás. Cualquier global que
declare el formulario compite con esos nombres.

**`TABLA_PRECOMPILADORES` tiene una sola fila en esta instancia: `PRJ_HONDURAS`.**

**Sin datos productivos que preservar.** El formulario nunca generó una fila (ver `proposal.md`), así
que no hay compatibilidad hacia atrás que sostener ni migración de datos existentes.

## Goals / Non-Goals

**Goals**

- Que agregar una instalación con el mismo comportamiento sea una edición en un solo lugar.
- Que el SP siga siendo la única fuente de las reglas de negocio del alta.
- Que el contrato de salida de la grilla no cambie, cualquiera sea el camino del alta.

**Non-Goals**

- No se propone un mecanismo de configuración a nivel plataforma (ver Decisión 2).
- No se reescribe `PROC_INSERT_CONFIG_MANT`: se le agregan parámetros y se le quita código muerto.
- No se toca el frame `FMEDIO_COBRO_CLIENTE` (1002011678) ni el frame buscador (111741470); se
  cambia cómo el formulario los usa, no su implementación.

## Decisions

### 1. Override de categoría por parámetro, no moviendo reglas al JS

`PROC_INSERT_CONFIG_MANT` recibe `COD_CAT_CUOTA_PERIODICA` opcional y resuelve
`COALESCE(:COD_CAT_CUOTA_PERIODICA, <el de la plantilla>)`. El resto de la lectura de plantilla y
categoría queda como está.

*Alternativa descartada*: que la pantalla resuelva los valores efectivos y se los mande todos al SP.
Obligaría a replicar en JS la lógica de `PLANTILLAS_CUOTAS_PERIODICAS` + `CAT_CUOTAS_PERIODICAS`,
con dos implementaciones de la misma regla divergiendo con el tiempo. El costo del parámetro es
mínimo y el único consumidor del SP es este formulario.

### 2. El objeto de configuración vive en `FORM_SCRIPTS`, no en la plataforma

```js
var CFG_ALTA_CUOTAS = {
    clienteSeparado  : existePrecompilador("PRJ_HONDURAS"),
    vendedorEditable : existePrecompilador("PRJ_HONDURAS"),
    propuestaOpcional: existePrecompilador("PRJ_HONDURAS")
};
```

`FORM_SCRIPTS` (evento 1030) se inyecta antes de que corra `FORM_ONLOAD` (1000) — es la razón por la
que hoy funcionan los callbacks `FRAME_BUSCADOR_PROP_Callback` y
`FRAME_MODCOBRO_continuarGuardarMedioCobro`, definidos ahí y llamados desde los frames. El objeto
aprovecha ese mismo orden.

Tres puntos de la forma elegida:

- **El nombre lleva prefijo.** Se verificó que hoy no existe ningún `CONFIG` ni `config` global en
  `api/*.js`, pero el scope es compartido y el prefijo elimina el riesgo de entrada.
- **Las claves nombran comportamientos, no países.** `clienteSeparado` en vez de `esHonduras`: la
  condición de la derecha cambia, el resto del código no se entera.
- **Solo entra lo que varía.** `IMPORTE` readonly y vencimiento a fin de mes son universales; ponerlos
  como flags que nunca son falsos reintroduce el ruido que el objeto viene a eliminar.

*Alternativa descartada*: un `ConfigJKMT` global en `apiJKMT.js`, reutilizable por todos los
formularios. Es la forma correcta a largo plazo, pero ese archivo pertenece a la plataforma y es de
solo lectura desde este repo. Queda como pedido separado al core de JKmate.

*Alternativa descartada*: leer los flags de una tabla de parámetros en BD, para habilitarlos sin
tocar código. Sobra para tres flags booleanos y agrega una consulta al arranque del formulario.

### 3. Un solo concepto de "cliente efectivo"

`clienteEfectivo = clienteIngresado ?? primerTitularDeLaPropuesta`, resuelto una vez en
`FRAME_BUSCADOR_PROP_Callback` (y en el callback del browser de clientes). De ahí salen el
`COD_CLIENTE` que va al SP, el argumento de `FRAME_MODCOBRO_AsignarCliente`, el nombre mostrado en
`CLIENTE` y, en el SP, el destinatario del `MENSAJES_CLIENTES`.

Con `clienteSeparado = false`, `clienteIngresado` es siempre vacío y la regla degrada exactamente al
comportamiento actual: el flag no cambia la lógica, solo si el operador puede llenar ese hueco.

*Alternativa descartada*: ramificar por `CFG_ALTA_CUOTAS.clienteSeparado` en cada uno de los cuatro
lugares donde hoy se usa el cliente de la propuesta. Cuatro condicionales que hay que mantener
sincronizados, y olvidarse de uno produce el bug del medio de cobro cruzado.

### 4. Un solo browser de propuestas para las dos variantes

`PROC_GET_PROPUESTAS_FAC(@COND_COD_CLIENTE, @COND_PROP, @SOLO_ACTIVAS)` filtra por cliente cuando
recibe un código y devuelve todas cuando recibe NULL. La variante sale del parámetro, no de elegir
otro browser.

*Alternativa descartada*: `PROC_PROPUESTA_X_COD_CLIENTE` (browser 100703) para el caso filtrado.
Además de requerir un segundo browser, solo trae propuestas donde el cliente es `Titular` y filtra
por contrato y propuesta activos — más restrictivo que el camino actual.

### 5. `PROC_GET_CONFIG_X_CLIENTE` copia el contrato, no el `INNER JOIN`

El SP nuevo devuelve los mismos 11 campos que `PROC_GET_CONFIG_X_PROPUESTA` para que `GRILLA_CUOTAS`
sirva a los dos caminos sin tocar sus columnas. Pero sustituye los `INNER JOIN` sobre
`TIPOS_COMPROBANTES` y `MONEDAS` por `LEFT JOIN`: con `INNER`, una configuración sin comprobante de
factura desaparece del resultado, y una fila omitida en un control anti-duplicado produce
exactamente la duplicación que el control debía evitar.

### 6. Fin de mes se confirma como regla, no se revive el cálculo

El bloque de `CAMPO_CALCULO_FECHA_VENCIMIENTO` / `PRIMER_VENCIMIENTO` / `REDONDEO_FIN_MES` se
elimina en lugar de conectarse. Razones: el sistema ya se comporta a fin de mes de hecho, no hay
datos generados bajo la otra regla, y las 20 categorías tienen `USAR_FECHA_BASE_FIJA = 0`, con lo
cual el bloque de prorrateo asociado tampoco se ejecuta nunca (`COEFICIENTE` queda siempre en 1).
Dejarlo escrito sugiere una capacidad que no existe.

### 7. `PROC_INSERT_CONFIG_MANT` adopta el contrato `RESULTADO` / `MENSAJE_ERROR`

El SP pasa a devolver `RESULTADO SMALLINT` (1/0) y `MENSAJE_ERROR VARCHAR(500)` además de
`COD_CONFIGURACION`, y valida todo antes de escribir nada. Es la convención de la casa para un SP
que la app invoca directamente (skill `convenciones-jkmate:firebird-conventions`), y acá resuelve
además un problema concreto: con el combo de categoría liberado y el camino sin propuesta, la
cantidad de combinaciones que el SP puede recibir crece, y hoy cualquiera de esas que falle llega
al operador como un error crudo de Firebird por el `alert(error)` del evento.

Las validaciones van todas antes de cualquier escritura, como guard clauses: `RESULTADO` arranca en
`0`, cada condición de error setea `MENSAJE_ERROR` y corta con `SUSPEND; EXIT;`, y recién pasadas
todas se pone `RESULTADO = 1` y se ejecuta el resto. Así un rechazo no deja nada escrito por
construcción, sin depender de ningún mecanismo de deshacer.

El SP no captura errores inesperados. Un fallo de base a mitad de las escrituras propaga la
excepción y la deshace la transacción de la llamada al webservice, no el SP. La contrapartida es que
ese caso vuelve al operador como error crudo por el `alert(error)` del evento, no como
`MENSAJE_ERROR`: el contrato cubre lo que el SP valida, no lo imprevisto.

*Alternativa descartada*: señalizar con excepciones `EXC_*`. Es lo que corresponde a un SP privado
invocado por otro SP; éste lo invoca la app directamente.

*Alternativa descartada*: envolver las escrituras en `BEGIN ... WHEN ANY DO ... END`. Firebird le da
savepoint implícito y permitiría devolver también los errores imprevistos como `RESULTADO = 0`, pero
no es el patrón que usa la casa.

*No se renombra el SP* a `PROC_INS_*` como pediría la convención de prefijos: obligaría a rehacer
el webservice y está fuera del alcance de este change.

### 8. El layout se organiza por etapa del flujo, en paneles

El formulario pasa a siete paneles que siguen el orden en que el operador trabaja: buscar →
verificar lo que encontró → ver antecedentes → ingresar lo suyo → medio de cobro → confirmar. Cada
panel agrupa una sola cosa, y los dos paneles de datos (propuesta y cliente) son íntegramente de
solo lectura, así queda visible de un vistazo qué campos son entrada y cuáles resultado.

Esto reemplaza el layout anterior, donde el vendedor estaba mezclado con los datos de la propuesta,
el importe y el botón de confirmar compartían fila con la plantilla, y el medio de cobro aparecía
antes del bloque de ingreso.

**El buscador de propuesta sigue siendo el frame `FRAME_BUSCADOR_PROP` (`111741470`).** El frame ya
acepta las dos entradas — por número de propuesta o por titular — y siempre devuelve una propuesta;
no hay nada que agregar del lado del formulario.

Esto aclara un malentendido que arrastraba el `proposal.md`: el Delphi fuerza `Dlg.SqlWhere := ''`
bajo `{$IFDEF PRJ_HONDURAS}` porque allá es *el mismo* diálogo el que queda filtrado por el cliente
ya elegido. Acá son dos cosas distintas — el cliente del frame sirve para **encontrar** la
propuesta, y el del bloque de cliente indica **quién paga** — y el formulario nunca le pasa al frame
el cliente ingresado. El requisito se cumple por construcción, no por código.

*Alternativa descartada*: reemplazar el frame por un `INPUT SEARCH` propio sobre
`PROC_GET_PROPUESTAS_FAC` con `COND_COD_CLIENTE` en NULL. Duplicaría lo que el frame ya resuelve
(incluida su búsqueda por titular) y el frame está explícitamente fuera de alcance. Consecuencia: el
browser `PROC_GET_PROPUESTAS_FAC` (`1123910`) no se usa desde ningún evento.

### 9. El vendedor se elige en un combo de activos, no en un browser

`COD_VENDEDOR` pasa a ser un `SELECT AJAX` alimentado por `PROC_GET_VENDEDORES_ACT`, que ya filtra
por vendedores activos. Reemplaza al trío anterior — display `VENDENDOR` + `INPUT SEARCH`
`BUSCAR_VENDEDOR` + hidden `COD_VENDEDOR` —, que eran tres controles y un evento para lo que el
combo resuelve solo: muestra el nombre del elegido y guarda el código en el mismo control.

El combo también es lo único que el procedure permite: `PROC_GET_VENDEDORES_ACT` no recibe
parámetros, así que un browser sobre él no podría filtrar nada y el `INPUT SEARCH` quedaría con una
caja de texto que no hace nada.

Consecuencia: el browser `brwVendedoresXNombre` (`100201069`) queda linkeado y sin uso, igual que
`PROC_GET_PROPUESTAS_FAC`. No hay tool para deslinkear browsers.

### 10. Fecha de inicio y fecha de primera cuota son dos campos distintos

`FECHA_INICIO` es el dato que el operador ingresa y el que se persiste; `FECHA_PRIMER_CUOTA` pasa a
ser un informativo de solo lectura. Antes eran el mismo control, lo que mezclaba "desde cuándo rige
el mantenimiento" con "cuándo se cobra la primera cuota".

### 11. El mes de la primera cuota es una variante por instalación, resuelta en las dos capas

El alta de prueba del 2026-09-21 confirmó el desfasaje que este documento anticipaba: la pantalla
mostraba 01/10/2026 y se grabó 01/09/2026. La resolución no fue alinear una capa con la otra sino
convertir la regla en una variante más: con `PRJ_HONDURAS`, la primera cuota es la del mes
**siguiente** a `FECHA_INICIO`; sin él, la del mismo mes, que es el comportamiento histórico.

**El SP resuelve la variante leyendo `TABLA_PRECOMPILADORES`, no por parámetro.** Si la variante
viajara como parámetro desde el JS, dos consumidores podrían mandar cosas distintas y el dato
grabado dependería de quién llame. Leyéndola adentro, la regla es una sola por instalación.

*Desviación consciente de la convención*: `convenciones-jkmate:firebird-conventions` prescribe, para
comportamiento que varía por cliente, el patrón proxy — el SP público hace routing y delega en
privados `PRV_*_X`/`PRV_*_Y`. Acá la variante son dos asignaciones de fecha dentro de un SP de ~400
líneas, y este change ya declaró en la Decisión 7 que no reescribe `PROC_INSERT_CONFIG_MANT`.
Partirlo en privados por esto sería desproporcionado, así que el branch va inline con la lectura de
`TABLA_PRECOMPILADORES` en una variable. Si mañana aparece una segunda variante en el mismo SP,
ahí sí conviene el proxy.

Del lado del formulario la regla vive en `CFG_ALTA_CUOTAS.primeraCuotaMesSiguiente`, cuarta clave
del objeto, y `FECHA_PRIMER_CUOTA` se recalcula con cada cambio de `FECHA_INICIO`.

## Risks / Trade-offs

- **La regla de la primera cuota queda escrita en dos lugares** → El SP y el JS calculan el mismo
  mes por separado; si alguien cambia uno y no el otro, vuelve el desfasaje que motivó esta
  decisión, y de nuevo en silencio. Mitigación: la verificación 9.7 contrasta el valor mostrado
  contra la fila real, y el spec lo exige explícitamente ("lo mostrado y lo grabado SHALL coincidir
  siempre"). La alternativa —que el SP devuelva la fecha calculada y el formulario solo la muestre—
  exigiría una llamada previa al confirmar, que es justo lo que el formulario no tiene.

- **Medio de cobro del cliente equivocado** → Es el riesgo funcional central: con cliente separado,
  seguir llamando `FRAME_MODCOBRO_AsignarCliente(seleccionado2.COD_CLIENTE)` daría de alta el
  mantenimiento a nombre de una persona y le debitaría a otra, sin ningún aviso. Mitigación: queda
  como requisito explícito del spec (`alta-cuota-periodica-mantenimiento`, *Medio de cobro del
  cliente efectivo*) y con un ítem de verificación propio (6.3 en `tasks.md`), no como detalle de
  implementación.

- **Parámetros nuevos en un SP de riesgo ALTO por tabla** → Agregar `COD_CAT_CUOTA_PERIODICA` y
  `DESCRIPCION` a `PROC_INSERT_CONFIG_MANT` clasifica ALTO. Mitigación: `JKMT_DONDE_SE_USA` confirmó
  un único consumidor, `BTN_GENERAR_CLICK` de este mismo formulario, que se actualiza en este change.

- **Alta sin propuesta sin ancla contractual** → Nada ata la configuración a un contrato, así que la
  duplicación es más fácil. Mitigación: `PROC_GET_CONFIG_X_CLIENTE` alimenta la grilla con los
  antecedentes del cliente antes de confirmar.

- **Truncamiento de la descripción** → `CONFIG_CUOTAS_PERIODICAS.DESCRIPCION` es `VARCHAR(50)` y
  Firebird aborta con *string truncation* en vez de truncar; el error llegaría crudo al operador por
  el `alert(error)` del evento. Mitigación: fijar longitud 50 en el control `DESCRIPCION_CUOTA`
  (hoy `LONGITUD: 0`) con `modificar_control`.

- **Combo con una categoría marcada "NO USAR"** → `CAT_CUOTAS_PERIODICAS` no tiene campo de
  baja/vigencia, así que `GRAMA SIN DISEÑO (NO USAR)` aparece listada. Se acepta: excluirla exigiría
  cambio de esquema y el nombre ya la señaliza.

- **Categorías con cotitulares** → Ninguna de las 20 tiene `CON_COTITULARES = 1` hoy, pero liberar el
  combo significa que si alguien la marca mañana, el formulario la ofrecería y generaría una
  configuración inválida en silencio (ni el form ni el SP soportan `CONFIG_CUOTA_PER_CLIENTES`). Ver
  Open Questions.

## Migration Plan

Sin migración de datos: no hay registros generados por este formulario.

Orden de despliegue, por la dependencia entre capas:

1. Aplicar los scripts de `db-scripts/alta_cuotas_periodicas_mant/pendientes/` — primero
   `PROC_GET_CONFIG_X_CLIENTE` (objeto nuevo, sin consumidores) y después
   `PROC_INSERT_CONFIG_MANT` (parámetros con default, de modo que la versión vigente del JS sigue
   funcionando entre un paso y el siguiente).
2. Crear y linkear el webservice de `PROC_GET_CONFIG_X_CLIENTE`; linkear los browsers y el
   webservice preexistentes.
3. Cambios estructurales del formulario y JS de eventos, cerrando con `compilar_y_previsualizar`.

Rollback: revertir los eventos y controles del formulario. Los SP conservan compatibilidad con el JS
anterior mientras los parámetros nuevos admitan NULL, así que un rollback de la capa web no exige
revertir la capa de base.

## Open Questions

Las cuatro quedaron resueltas por el desarrollador al arrancar la implementación (tasks 1.1–1.3).
Se conservan acá con su resolución para que el razonamiento no se pierda.

1. **Default de `DESCRIPCION_CUOTA` sin propuesta.** Hoy `PLANTILLA_ONSELECTITEM` precarga
   `Mantenimiento PARC: <legajo parcela>`, que sin propuesta no aplica, y la columna destino es
   `NOT NULL`.
   → **Resuelta**: en el camino sin propuesta el formulario precarga
   `Mantenimiento <nombre del cliente efectivo>`, truncado a 50 caracteres, y el operador puede
   editarlo. El campo no pasa a requerido: siempre llega con un valor.

2. **¿`CONFIG.IMPORTE` y `CUOTAS_PERIODICAS.MONTO` deben coincidir?** Hoy se contradicen:
   `CONFIG.IMPORTE` termina siendo `SUM(CUOTAS_PERIODICAS_SERVICIOS.IMPORTE)` y sobrescribe lo
   enviado, mientras `CUOTAS_PERIODICAS.MONTO` usa `:IMPORTE_CUOTA` del formulario.
   → **Resuelta**: deben coincidir. El `INSERT` en `CUOTAS_PERIODICAS` pasa a usar la variable
   `IMPORTE` ya calculada como `SUM(CUOTAS_PERIODICAS_SERVICIOS.IMPORTE)` en lugar de
   `:IMPORTE_CUOTA`. El parámetro `IMPORTE_CUOTA` se conserva en la firma (compatibilidad) pero deja
   de determinar el monto de la primera cuota. No hay prorrateo de primera cuota.

3. **Fallback de zona de cobranza inexistente.** Cuando `COD_MEDIO_COBRO` llega NULL, el SP llama
   `PROC_INSERT_MEDIOS_COBROS_API(COD_CLIENTE, COALESCE(COD_ZONA_COBRANZA_X_DEFECTO, 10), '')`. La
   zona `10` no existe en Honduras y las 4 plantillas tienen `COD_ZONA_COBRANZA_X_DEFECTO` NULL, así
   que ese camino apunta siempre a una zona inexistente. Hoy queda tapado porque el JS valida medio
   de cobro antes de llamar.
   → **Resuelta: fuera de alcance de este change.** El literal `10` se deja como está y se
   registró como tarea aparte para el desarrollador `100005`. El JS sigue garantizando que no se
   llegue a ese camino (validación de medio de cobro en `BTN_GENERAR_CLICK`).
   Matiz posterior: al adoptar el contrato `RESULTADO`/`MENSAJE_ERROR` (Decisión 7) se agregó una
   validación que corta el alta si no hay medio de cobro y la zona resultante no existe en
   `ZONA_COBRANZA`. No corrige el `COALESCE(..., 10)` — la tarea de `100005` sigue teniendo
   sentido — pero impide que se llegue a crear un medio de cobro contra una zona inexistente.
   Dato corregido respecto de la redacción original de esta pregunta: la
   `COD_ZONA_COBRANZA_X_DEFECTO` que lee el SP sale de `CAT_CUOTAS_PERIODICAS`, no de
   `PLANTILLAS_CUOTAS_PERIODICAS`. Son 5 de las 20 categorías las que la tienen en NULL
   (`PROTECCION INTEGRAL`, `PROTECCION PLENITUD`, `PROTECCION PREFERENCIAL`, `JPC EXORAS (NO USAR)`
   y `GRAMA CON IMAGEN`), y `PROTECCION INTEGRAL` es además la categoría de la plantilla 3.

4. **Validación defensiva de `CON_COTITULARES`.** ¿Se rechaza explícitamente una categoría con
   `CON_COTITULARES = 1` al confirmar, o se acepta el riesgo mientras ninguna esté marcada?
   → **Resuelta**: se valida y se rechaza. Al confirmar, una categoría con `CON_COTITULARES = 1` no
   genera el alta y el operador recibe un mensaje explícito, en vez de producir una configuración
   inválida en silencio.

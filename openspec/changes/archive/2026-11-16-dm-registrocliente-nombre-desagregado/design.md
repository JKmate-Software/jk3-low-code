## Context

Flujo actual del registro (motivación en `proposal.md`):

```
/abm/buscarcliente ── FuncionExterna registroBuscarCliente (4353) arma sesión registro.CLIENTE
        │             (getDatosClienteXDoc → PROC_GET_DATOS_CLIENTE_TELEMED)
        │
/abm/registrocliente  FORM_ONLOAD precarga desde la sesión
        │  bSiguiente → FuncionExterna('registroContinuar', {CLIENTE: JSON})   (C#, guarda en sesión)
        ▼
/abm/condicionesservicio  FuncionExterna('registroFinalizar')
        │  C#: cWebserviceDA.metodo("actClienteTelmed", NameValueCollection{...})
        ▼
webservice actClienteTelmed (DATASET_SQL, 13 params) → PROC_ACT_CLIENTE_TELEMED → UPDATE CLIENTES
        ▼
TR_CLIENTES_NOMBRES (BEFORE INSERT OR UPDATE, POSITION 1) recalcula CLIENTES.NOMBRE
```

Restricciones:
- El formulario no llama webservices JK3 para grabar: todo pasa por el C# `webcliente`, que deserializa a
  una clase tipada (`dataRegistro`). Lo que el formulario mande y la clase no tenga se pierde.
- El webservice tolera parámetros no enviados (el C# hoy manda 7 de 13): llegan `NULL`.
- `actualizar_cliente_loteria` llama al SP con 13 argumentos posicionales en su SSQL.
- Base `ISO8859_1`, Firebird 3.0.11 (admite `DEFAULT` en parámetros de entrada de SP).
- `extract_ddl` de `jk3-*` devuelve mal el encabezado del trigger (dice `BEFORE INSERT POSITION 0` y
  duplica `AS`; en `RDB$TRIGGERS` es tipo 17 = `BEFORE INSERT OR UPDATE`, secuencia 1): el respaldo se
  saca con `isql -x`, no con esa tool.

## Goals / Non-Goals

**Goals:**
- Que las cuatro partes viajen separadas de punta a punta sin cambiar el comportamiento de
  `abm/actualizardatos` ni de `abm/modificarDatos_loteria`.
- Que `CLIENTES.NOMBRE` nunca haga fallar una grabación por largo.

**Non-Goals:**
- Corregir datos históricos o partir automáticamente nombres ya cargados.
- Modificar `PROC_ACT_CLIENTE_TELEMED` para que valide nombre/apellido (la validación queda en el
  formulario; los otros consumidores no la tienen hoy).
- Unificar el estilo de parámetros (`P_`) o el contrato de retorno del SP (ver Decisiones).

## Decisiones

### D1. Bandera `ACTUALIZA_NOMBRES` en vez de `COALESCE(:param, columna)`
Los consumidores existentes no mandan las partes nuevas; si el `UPDATE` las asignara directo, cada
guardado de `abm/actualizardatos` borraría el segundo nombre y el apellido materno. Opciones:
- `COALESCE(:NOMBRE_SOLO_DOS, CL.NOMBRE_SOLO_DOS)`: simple, pero impide vaciar un segundo nombre ya
  cargado desde el registro.
- **Bandera `ACTUALIZA_NOMBRES SMALLINT DEFAULT NULL`** (elegida): solo con `1` se tocan las dos
  columnas, y ahí sí se puede guardar `NULL`. Los consumidores actuales no la mandan → comportamiento
  idéntico al de hoy.

### D2. Parámetros nuevos al final con `DEFAULT NULL`
Mantiene compatibles las llamadas posicionales de 13 argumentos (`actualizar_cliente_loteria`) sin
tocar su SSQL. El webservice `actClienteTelmed` igual se actualiza para pasar los 16 explícitamente.

### D3. Nombres de parámetros sin prefijo `P_`
`firebird-conventions` pide `P_` en parámetros, pero toda la firma actual de `PROC_ACT_CLIENTE_TELEMED`
va sin prefijo y renombrar los existentes rompe consumidores (riesgo ALTO). Los nuevos replican el
nombre de la columna (`NOMBRE_SOLO_DOS`, `APELLIDO_MATERNO_SOLO`) para mantener una firma homogénea y
el mapeo uno a uno formulario ↔ C# ↔ webservice ↔ SP ↔ columna. Tampoco se migra el retorno a
`RESULTADO`/`MENSAJE_ERROR` (hoy `RESULTADO`/`MENSAJE`, con `0` = éxito y `-99` = error): lo leen el
C# y `abm/actualizardatos`. Se agrega el encabezado obligatorio de comentario (Nombre / Descripción /
Última modificación) a los dos SPs tocados.

### D4. El SP deja de asignar `CL.NOMBRE`
El `BEFORE UPDATE` lo recalcula igual, y `:NOMBRE_SOLO || ' ' || :APELLIDO_SOLO` (60+1+40 = 101)
puede fallar por truncamiento al armar el registro nuevo, antes de que el trigger llegue a recortar.

### D5. Trigger: `NULLIF(TRIM(x), '')` por parte y `SUBSTRING(... FROM 1 FOR 100)` sobre el total
El C# manda `""` en vez de omitir (hoy `APELLIDO_SOLO = ""`), y el trigger actual trata `''` como
valor: deja espacios dobles y, con `NOMBRE_SOLO_DOS = ''`, un espacio final (esa última parte está
fuera del `TRIM`). Normalizar cada parte con `NULLIF(TRIM(x), '')` y aplicar `TRIM` + `SUBSTRING` al
total resuelve las dos cosas. Para datos sin partes vacías y de ≤ 100 caracteres el resultado es
byte a byte el mismo. Las dos partes nuevas además se guardan normalizadas en el SP
(`NULLIF(TRIM(:x), '')`), para que "vaciar" deje `NULL` y no `''`.

### D6. Reutilizar el control `NOMBRE` (10001371) como `NOMBRE_SOLO`
Conserva posición y `COD_PROCESO_SISTEMA_CONTROL`. Sus eventos `NOMBRE_KEYDOWN`/`NOMBRE_KEYUP` no se
pueden borrar (no hay tool): se comentan con fecha (convención: no borrar código, comentarlo) y el
comportamiento de teclado pasa a una sola función en `FORM_SCRIPTS` aplicada a los cuatro campos desde
`FORM_ONLOAD`, en vez de crear seis eventos casi iguales. Los tres controles nuevos se crean con
`crear_control` y se ubican con `mover_control` (que deja el control **antes** del indicado).

### D7. Filtrado de teclado por `event.key`, no por `keyCode`
El código actual compara `keyCode` 164/165 (que son códigos ASCII de ñ/Ñ, no keyCodes) y por eso
bloquea ñ, acentos y espacio. La función nueva acepta la tecla si `event.key` tiene longitud 1 y
matchea `/^[A-Za-zÑñÁÉÍÓÚÜáéíóúü ]$/`, y deja pasar siempre las teclas de control (`Backspace`,
`Delete`, `Tab`, flechas, `Home`/`End`, combinaciones con `Ctrl`/`Meta`). Las teclas muertas de los
acentos (`event.key = 'Dead'`) también se dejan pasar para que el acento compuesto llegue al campo. En
`input` se pasa el valor a mayúsculas y se descartan los caracteres fuera del conjunto (cubre pegado
con mouse). El largo máximo lo da `LONGITUD` del control.

### D8. Precarga desde la sesión
La función externa `registroBuscarCliente` (4353) arma `registro.CLIENTE` con `getDatosClienteXDoc`
(`PROC_GET_DATOS_CLIENTE_TELEMED`); ese SP suma las cuatro columnas al final de `RETURNS` (riesgo
BAJO: nadie consume las nuevas, los `SELECT *` solo reciben columnas extra). La función copia cada
columna a la clave del mismo nombre y **conserva `NOMBRE`**. `FORM_ONLOAD` toma `data.NOMBRE_SOLO`,
etc., con `|| ""` para no mostrar `null`.

Alternativa descartada: renombrar `NOMBRE` a `NOMBRE_SOLO`. Vaciaría `#taNombre` en
`abm/buscarPacientePromed`, que lee `data.NOMBRE`, y además pondría el nombre completo en *Primer
Nombre*.

## Risks / Trade-offs

- [El C# no se actualiza a la vez que el formulario] → el formulario deja de mandar `NOMBRE` y el C#
  seguiría leyendo `dataRegistro.NOMBRE` (vacío/nulo). Mitigación: la task del C# se hace y se publica
  junto con la del formulario; la verificación manual recorre el flujo completo hasta
  `condicionesservicio`.
- [Clientes ya registrados ven el nombre completo en *Primer Nombre*] → efecto aceptado; el
  obligatorio de *Apellido Paterno* fuerza a separarlo. Ojo: si el usuario no edita *Primer Nombre*,
  queda `NOMBRE_SOLO = 'JUAN CARLOS PEREZ GOMEZ'` y `APELLIDO_SOLO = 'PEREZ'`, y `NOMBRE` repite el
  apellido. Fuera de alcance corregirlo automáticamente.
- [El trigger corre en toda escritura de `CLIENTES` (303 mil filas, muchos procesos)] → el cambio
  solo difiere de hoy con partes `''` (que hoy dan espacios sobrantes) o con nombres > 100 (que hoy
  fallan). Respaldo byte-exacto en `rollback/` antes de aplicar.
- [Recorte a 100 puede cortar el último nombre a la mitad] → aceptado por el desarrollador.
- [El armado de la sesión se olvida o se hace en otro backend que no es el que corre] → pasó: la task
  6.3 quedó marcada como hecha y la sesión seguía sin las 4 claves. Mitigación: la 6.3 se verifica en
  consola y la 8.1 recorre la precarga.
- [`ACTUALIZA_NOMBRES` olvidada en el C#] → las partes nuevas no se graban, sin error. La verificación
  manual 4.x lo cubre con un `SELECT` sobre `CLIENTES`.

## Migration Plan

1. Respaldos (`rollback/`) de los tres objetos con `isql -ch ISO8859_1 -x`.
2. Scripts de BD en orden: trigger → `PROC_GET_DATOS_CLIENTE_TELEMED` → `PROC_ACT_CLIENTE_TELEMED`
   (todos compatibles hacia atrás: se pueden aplicar antes que el formulario y el C#).
3. Webservice `actClienteTelmed` (tomado en el IDE por el desarrollador).
4. C# y formulario, publicados juntos.

Rollback: aplicar los tres respaldos y volver a dejar el webservice en 13 parámetros; el formulario se
revierte recreando `NOMBRE` (renombrar `NOMBRE_SOLO`, `LONGITUD 100`) y descomentando sus eventos.

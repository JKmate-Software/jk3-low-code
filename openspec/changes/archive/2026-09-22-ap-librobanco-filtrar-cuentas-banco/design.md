## Context

Ver `proposal.md` — Why. Lo que condiciona el diseño:

- El combo `ddlcodcuentabanco` (`10080812`) se puebla por `DATASET` del control, no por una llamada
  JS: `SELECT * FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(@COD_EMPRESA)` (base64 en `form.json`). El
  `DATASET` es SQL estático — no admite condicionales por precompilador.
- `PROC_GET_CUENTA_FONDO_X_COD_EMP` hoy es un único `FOR SELECT` de cuatro líneas sobre
  `CUENTAS_FONDOS`, sin contrato `RESULTADO`/`MENSAJE_ERROR` (es un procedure de catálogo para poblar
  un combo, no un SP público invocado por la app con validación de parámetros).
- Es un objeto **compartido entre clientes**: la variación de conducta tiene que ir condicionada por
  `TABLA_PRECOMPILADORES`, no aplicada de plano. En esta instancia esa tabla tiene una sola fila,
  `PRJ_HONDURAS`.
- `JKMT_DONDE_SE_USA` (2026-09-21) da un único consumidor del procedure: el `DATASET` de este combo.
- Existe ya en `HON64.FDB` un `PROC_GET_CUENTAS_BANCOS_EMPRESA(COD_EMPRESA)` que filtra
  `TIPO_CUENTA = 'Bancos'`, creado el 2026-09-17 por el change
  `ap-librobanco-ajustes-combo-impresion-formato` y dejado sin consumidores al revertirse ese change
  el 2026-09-18. Sigue linkeado como webservice cod `112481` al proceso `1008010179`.

## Goals / Non-Goals

**Goals:**

- Resolver el recorte enteramente del lado del procedure, dejando el formulario (`DATASET`,
  propiedades del control, eventos) sin tocar — y por lo tanto sin necesidad de
  `compilar_y_previsualizar`.
- Que la conducta nueva quede condicionada al precompilador `PRJ_HONDURAS` y la anterior siga intacta
  para el resto de los clientes.
- Mantener la firma del procedure (mismo parámetro de entrada, mismas columnas de salida) para no
  romper el `DATASET` ni ningún consumidor futuro.

**Non-Goals:**

- No se salda la deuda del webservice `PROC_GET_CUENTAS_BANCOS_EMPRESA` (cod `112481`) linkeado sin
  consumidores, ni se da de baja el procedure homónimo. Sigue siendo la deuda conocida del change
  archivado del 2026-09-18 y este change no la toca.
- No se agrega recorte por `CUENTAS_FONDOS_USUARIOS`. Esa decisión ya se tomó explícitamente en
  contra el 2026-09-17 y sigue vigente.
- No se toca `PROC_GET_LIBROBANCOS` ni ningún otro objeto de la consulta: el change es solo sobre qué
  cuentas se pueden elegir, no sobre qué movimientos se traen para la cuenta elegida.

## Decisions

### Decisión 1: Guard por precompilador dentro del `WHERE`, no proxy `PRV_*`

`convenciones-jkmate:firebird-conventions` describe el patrón proxy multi-cliente (SP público que
hace routing por `TABLA_PRECOMPILADORES` delegando en `PRV_*_X`). Se descarta acá: el procedure es un
único `FOR SELECT` sin lógica, y partirlo en un público + dos privados para una diferencia de una
línea de `WHERE` agrega tres objetos de base y una indirección sin ningún beneficio de mantenimiento.

Se usa el patrón que ya está en uso en esta misma base para variaciones chicas por precompilador:
`IF (EXISTS(SELECT 1 FROM TABLA_PRECOMPILADORES T WHERE T.PRECOMPILADOR = 'PRJ_...'))` — ver
`PROC_GET_FORMATO_COMPROBANTE`, que decide el reporte de impresión así.

Forma concreta, resolviendo el precompilador **una sola vez** antes del `FOR SELECT` y aplicándolo
como predicado set-based (sin duplicar la consulta ni abrir dos cursores):

```sql
DECLARE VARIABLE SOLO_BANCOS SMALLINT;
BEGIN
  SOLO_BANCOS = IIF(EXISTS(
    SELECT 1 FROM TABLA_PRECOMPILADORES T WHERE T.PRECOMPILADOR = 'PRJ_HONDURAS'), 1, 0);
  FOR
    SELECT C.CODIGO_DESCRIPCION, C.COD_CUENTA
    FROM CUENTAS_FONDOS C
    WHERE C.COD_EMPRESA = :COD_EMPRESA
      AND (:SOLO_BANCOS = 0 OR C.TIPO_CUENTA = 'Bancos')
    INTO :CODIGO_DESCRIPCION, :COD_CUENTA
  DO
  BEGIN
    SUSPEND;
  END
END
```

**Alternativas consideradas:**

- *Proxy `PROC_GET_CUENTA_FONDO_X_COD_EMP` → `PRV_GET_CTA_FONDO_X_EMP_HN` / `..._GRAL`*: descartada
  por lo anterior. Si en el futuro la variante Honduras acumula lógica propia (más tipos, recorte por
  usuario, orden distinto), ahí sí conviene migrar al proxy.
- *Dos `FOR SELECT` en un `IF/ELSE`*: duplica la consulta y su mantenimiento. El predicado
  `(:SOLO_BANCOS = 0 OR ...)` hace lo mismo en una sola consulta.
- *`EXISTS(...)` inline dentro del `WHERE`*: funcionalmente equivalente, pero evalúa el subselect en
  el contexto de la consulta de cuentas en vez de una vez al entrar. Resolverlo antes en una variable
  deja explícito que es una condición de instalación, no de fila.

### Decisión 2: No reapuntar el `DATASET` a `PROC_GET_CUENTAS_BANCOS_EMPRESA`

Tentador: ese procedure ya existe, ya filtra `TIPO_CUENTA = 'Bancos'`, ya está publicado como
webservice y ya devuelve `COD_CUENTA` + `CODIGO_DESCRIPCION`. Sería un `modificar_control` y cero
cambios de base.

Se descarta porque **el `DATASET` no puede ser condicional por precompilador**: la definición del
control es parte del catálogo compartido del formulario, así que reapuntarlo recortaría el combo para
todos los clientes, no solo Honduras. Es exactamente el camino que se tomó el 2026-09-17 y que hubo
que revertir el 2026-09-18. El pedido explícito del desarrollador (2026-09-21) fue resolverlo en el
procedure.

Efecto colateral aceptado: `PROC_GET_CUENTAS_BANCOS_EMPRESA` queda duplicando en funcionalidad a la
rama Honduras del procedure modificado. Se deja así (ver Non-Goals) en vez de sumar un `DROP` sobre
lo que parece una instancia productiva.

### Decisión 3: `TIPO_CUENTA = 'Bancos'` como literal, no vía `INNER JOIN BANCOS`

`PROC_GET_CUENTAS_BANCOS_EMPRESA` logra el mismo recorte con `INNER JOIN BANCOS`/`ENTIDADES` más
`TIPO_CUENTA = 'Bancos'`. Acá se usa solo el predicado sobre `TIPO_CUENTA`: los joins no aportan al
recorte (están para proyectar el nombre del banco, que este procedure no devuelve) y agregarlos
descartaría en silencio cualquier cuenta marcada como `Bancos` con `COD_BANCO` nulo o apuntando a una
entidad inexistente. El combo debe ofrecer la cuenta igual: si el dato de banco está incompleto, eso
es un problema del maestro de cuentas, no un motivo para ocultarla.

Valores reales de `CUENTAS_FONDOS.TIPO_CUENTA` en `HON64.FDB` (2026-09-21): `Bancos` (30), `Cajas`
(56), `Otras` (1090), `Tarjetas` (2), `Valores` (3). El literal `'Bancos'` es el que ya usan
`PROC_GET_CUENTAS_BANCOS` y `PROC_GET_CUENTAS_BANCOS_EMPRESA`, así que no se introduce una convención
nueva.

## Risks / Trade-offs

- **Un operador de Honduras pierde el acceso a 1150 de las 1180 cuentas de la empresa 5 desde este
  formulario** → Es el efecto buscado y fue confirmado explícitamente el 2026-09-21 ("el cliente de
  Honduras quiere funcione así para ellos"). Los movimientos de esas cuentas siguen consultables en
  `1002011621-movimientosfondos` y `1111210224-ConsultaCaja`. Conviene avisarle al cliente antes de
  aplicarlo, no que lo descubra en producción.
- **El change revierte una decisión del 2026-09-18 tomada sobre los mismos datos** → El spec delta lo
  deja escrito (`REMOVED Requirements` con su `Reason`) para que la próxima lectura del spec no lo
  interprete como una contradicción sin explicación. Si el criterio vuelve a cambiar, el revert es de
  una línea: sacar el predicado del `WHERE`.
- **`TIPO_CUENTA` es un `VARCHAR` con valores libres, no una FK a un maestro de tipos** → una cuenta
  bancaria cargada con otra grafía (`'Banco'`, `'BANCOS'`) no entraría al combo y el operador no
  tendría forma de notar por qué. Mitigación: la verificación contrasta el conteo por `TIPO_CUENTA`
  antes y después; si aparece alguna grafía alternativa, se trata como dato a corregir en el maestro,
  no como caso a cubrir en el `WHERE`.
- **El `DATASET` del control no se toca, así que un `modificar_control` futuro sobre `10080812` puede
  borrarle propiedades de extensión** → `modificar_control` reemplaza (no conserva) las propiedades de
  extensión que no se le pasan; es el hallazgo del 2026-09-18 del change archivado. Este change no
  llama a la tool, pero queda anotado: si alguien lo hace, tiene que mandar `DATASET`,
  `CAMPO_CLAVE_DATASET` y `CAMPO_DESC_DATASET` en la misma llamada.

## Migration Plan

1. Escribir el script `CREATE OR ALTER PROCEDURE` en
   `db-scripts/LibroBanco/pendientes/alterar-proc-get-cuenta-fondo-x-cod-emp-filtro-bancos.sql`, con
   el fuente original completo en el encabezado como comentario (es el rollback).
2. Esperar confirmación explícita del desarrollador. Recién con esa confirmación se ejecuta (vía
   `execute-query` del MCP `firebird-HONDURAS`, o manualmente si el MCP falla) y se mueve el archivo a
   `db-scripts/LibroBanco/aplicados/AAAAMMDD-<nombre>.sql`.
3. Verificar en frío contrastando `PROC_GET_CUENTA_FONDO_X_COD_EMP(5)` antes/después: de 1180 filas a
   30, todas con `TIPO_CUENTA = 'Bancos'`.
4. **Rollback**: `CREATE OR ALTER` con el fuente original (el del encabezado del script, sin el
   predicado). No hay migración de datos ni estado a deshacer, así que el rollback es inmediato y
   total.
5. No se requiere `compilar_y_previsualizar`: el formulario no cambia. El combo toma la conducta nueva
   en la siguiente apertura del formulario.

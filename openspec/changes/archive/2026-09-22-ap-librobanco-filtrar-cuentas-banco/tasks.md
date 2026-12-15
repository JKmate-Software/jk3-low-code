## 1. Línea base antes de tocar nada

- [x] 1.1 Guardar el fuente actual completo de `PROC_GET_CUENTA_FONDO_X_COD_EMP` (con
  `describe-procedure` del MCP `firebird-HONDURAS`) — es el rollback del change y va en el encabezado
  del script del grupo 2.
- [x] 1.2 Registrar la línea base de datos para la verificación del grupo 4:
  `SELECT COUNT(*) FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(5)` (esperado hoy: 1180) y el conteo por
  `TIPO_CUENTA` de `CUENTAS_FONDOS` para `COD_EMPRESA = 5` (esperado hoy: `Bancos` 30, `Cajas` 56,
  `Otras` 1090, `Tarjetas` 2, `Valores` 3).
- [x] 1.3 Confirmar que `TABLA_PRECOMPILADORES` sigue teniendo la fila `PRJ_HONDURAS` en esta
  instancia — es la condición que activa el recorte.
- [x] 1.4 Confirmar que no apareció ninguna grafía alternativa de tipo bancario en
  `CUENTAS_FONDOS.TIPO_CUENTA` (`'Banco'`, `'BANCOS'`, con espacios). Si aparece alguna, **parar y
  avisarle al desarrollador** antes de seguir: es dato a corregir en el maestro, no un caso a cubrir
  en el `WHERE` (ver `design.md` — Decisión 3).

## 2. Cambio de base de datos (spec `librobanco/parametros-de-consulta`)

> **Ningún DDL se ejecuta directo contra la base.** Regla "Seguridad de datos" del `CLAUDE.md` raíz y
> `db-scripts/README.md`: el script se escribe, se muestra, y se ejecuta recién con confirmación
> explícita del desarrollador.

- [x] 2.1 Escribir el script en
  `db-scripts/LibroBanco/pendientes/alterar-proc-get-cuenta-fondo-x-cod-emp-filtro-bancos.sql`:
  `CREATE OR ALTER PROCEDURE PROC_GET_CUENTA_FONDO_X_COD_EMP` con la misma firma actual
  (entrada `COD_EMPRESA INTEGER`; salida `CODIGO_DESCRIPCION`, `COD_CUENTA`) y el cuerpo de
  `design.md` — Decisión 1: variable `SOLO_BANCOS` resuelta una sola vez contra
  `TABLA_PRECOMPILADORES` (`PRJ_HONDURAS`) y el predicado
  `AND (:SOLO_BANCOS = 0 OR C.TIPO_CUENTA = 'Bancos')` en el `WHERE`. Un solo `FOR SELECT`, sin
  `IF/ELSE` duplicado y sin `INNER JOIN` a `BANCOS`/`ENTIDADES`.
- [x] 2.2 Incluir en el encabezado del script, como comentario: el fuente original completo de la
  tarea 1.1 (rollback), el motivo del change, la aclaración de que el recorte aplica solo con
  `PRJ_HONDURAS` presente, y la marca `PENDIENTE DE CONFIRMACIÓN — no ejecutar sin validación
  explícita del desarrollador`.
- [x] 2.3 Mostrarle el script al desarrollador y **esperar su confirmación explícita**. Sin esa
  confirmación el change queda acá: no se ejecuta nada y las tareas siguientes no arrancan.
- [x] 2.4 Con la confirmación dada: ejecutar el script (`execute-query` del MCP `firebird-HONDURAS`;
  si falla, pedirle al desarrollador que lo corra manualmente y esperar que confirme que lo aplicó) y
  mover el archivo a `db-scripts/LibroBanco/aplicados/AAAAMMDD-alterar-proc-get-cuenta-fondo-x-cod-emp-filtro-bancos.sql`
  con el prefijo de fecha del día en que se aplicó.

## 3. Formulario — nada que hacer (verificación, no cambio)

> Este change **no** modifica el formulario: no hay `crear_control`/`modificar_control`, ni tools de
> columnas de grilla, ni eventos nuevos, así que tampoco corresponde `compilar_y_previsualizar`. Las
> tareas de este grupo son de control, para confirmar que efectivamente nada cambió.

- [x] 3.1 Confirmar en `JK3-ADA/Forms/1008010179-LibroBanco/form.json` (lectura fresca, buscando el
  ID puntual) que el control `10080812` / `ddlcodcuentabanco` conserva su `DATASET` decodificando a
  `SELECT * FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(@COD_EMPRESA)`, con `CAMPO_CLAVE_DATASET` =
  `COD_CUENTA`, `CAMPO_DESC_DATASET` = `CODIGO_DESCRIPCION` y `CAMPO_FILTRO` = `COD_EMPRESA`
  intactos.
- [x] 3.2 Confirmar que `CargarCuentasBanco()` en
  `eventos/1008010179-FORM_SCRIPTS.js` sigue siendo solo la lectura de `COD_EMPRESA` y la asignación
  de `JKSelectInstances["ddlcodcuentabanco"].filtros` — sin lógica de tipo de cuenta ni de
  precompilador (lo exige el spec).

## 4. Verificación en frío del cambio de base

- [x] 4.1 `SELECT COUNT(*) FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(5)` → debe dar 30 (contra los 1180 de
  la línea base 1.2).
- [x] 4.2 Confirmar que las 30 filas devueltas corresponden **todas** a cuentas con
  `TIPO_CUENTA = 'Bancos'`, cruzando la salida del procedure contra `CUENTAS_FONDOS` por `COD_CUENTA`.
- [x] 4.3 Confirmar que el conjunto devuelto es exactamente el mismo que devuelve
  `PROC_GET_CUENTAS_BANCOS_EMPRESA(5)` (29-30 cuentas): si difieren, revisar la Decisión 3 de
  `design.md` — la diferencia esperada son las cuentas `Bancos` con `COD_BANCO` nulo o sin entidad,
  que este procedure SÍ devuelve y el otro descarta por sus `INNER JOIN`.
- [x] 4.4 Confirmar que la firma no cambió: `describe-procedure` sobre
  `PROC_GET_CUENTA_FONDO_X_COD_EMP` debe seguir dando 1 parámetro de entrada y 2 columnas de salida.

## 5. Testing automatizado — no aplica en este entorno

> **Decisión del desarrollador (2026-09-21): no se usa Playwright ni Claude in Chrome — en este
> entorno no funcionan.** `playwright/specs/librobanco.spec.js` existe (lo dejó el change archivado
> `2026-09-18-ap-librobanco-ajustes-combo-impresion-formato`) pero nunca se pudo correr: falta
> `playwright/local/HONDURAS.json` y el toolchain no arranca. No se escriben ni se actualizan specs
> de Playwright en este change, y no se ejercita nada con Claude in Chrome.
>
> Lo que cubre la verificación en su lugar: el **grupo 4** (verificación en frío contra `HON64.FDB`,
> que valida el recorte exactamente donde ocurre — dentro del procedure) y el **grupo 6**
> (verificación manual con confirmación del desarrollador, para lo que solo se ve en pantalla).

- [x] 5.1 No tocar `playwright/specs/librobanco.spec.js`. Dejar anotado en el cierre del change que
  sus casos del combo quedan desalineados con la conducta nueva (fueron escritos contra el combo sin
  recorte, ~1180 cuentas) — es deuda a saldar cuando el entorno de Playwright funcione, no parte de
  este change.

## 6. Verificación manual (con confirmación del desarrollador)

> Todos los ítems de este grupo exigen confirmación explícita del desarrollador, preferentemente con
> captura; si no hay captura, descripción explícita de lo que vio. Sin Playwright disponible (grupo
> 5), 6.2 y 6.3 son la única cobertura de esos flujos.

- [x] 6.1 Abrir `abm/LibroBanco` en la instancia real, elegir la empresa y desplegar
  `ddlcodcuentabanco`: confirmar que la lista es manejable, que están todas las cuentas bancarias que
  el operador espera ver, y que no aparece ninguna cuenta de tipo `Cajas`, `Otras`, `Valores` o
  `Tarjetas`. El conteo automático (4.1) dice que son 30, pero que no falte ninguna que el cliente use
  solo lo puede confirmar alguien que conozca el maestro.
- [x] 6.2 Cambiar el valor de `ddlcod_empresa` (`10080897`) y confirmar que `ddlcodcuentabanco` se
  refresca: muestra las cuentas bancarias de la empresa nueva y ya no ofrece las de la anterior.
- [x] 6.3 Confirmar que las validaciones siguen vigentes: presionar "Actualizar" sin cuenta elegida
  avisa "Debe seleccionar una cuenta de banco.", y un rango con fecha desde posterior a fecha hasta
  avisa "La fecha desde no puede superar a la fecha hasta." — en ninguno de los dos casos consulta.
- [x] 6.4 Elegir una cuenta bancaria, consultar un rango de fechas con movimientos y confirmar que el
  libro banco sigue trayendo los datos correctos — el change no toca `PROC_GET_LIBROBANCOS`, pero es
  la regresión que importa si el `COD_CUENTA` del combo cambiara de semántica.
- [x] 6.5 Avisarle al cliente de Honduras que las cuentas de tipo `Cajas`, `Otras`, `Valores` y
  `Tarjetas` dejan de poder consultarse desde este formulario y que esos movimientos siguen
  disponibles en `1002011621-movimientosfondos` y `1111210224-ConsultaCaja`. Confirmar con el
  desarrollador que el aviso se dio antes de dar el change por cerrado.

## Context

Ver proposal.md - Why. El pipeline de importación (Excel → `SEMI_USR_EMP_VEND` staging →
`PROC_VAL_SEMI_USR_EMP_VEND` → `PROC_INS_USR_EMP_VEND`) ya tiene el patrón establecido para
catálogos opcionales (`COD_BANCO_PAGO`, `COD_PERFIL_SEG`, etc.): staging column nullable,
validación condicional en `PROC_VAL_SEMI_USR_EMP_VEND` solo `IF (... IS NOT NULL)`, y persistencia
directa en `PROC_INS_USR_EMP_VEND`. `TIPO_CUENTA` sigue ese mismo patrón, pero valida contra un
dominio Firebird (`T_TIPO_CUENTA_BANCO`) en vez de contra una tabla catálogo, porque ese dominio ya
existe y ya es el mecanismo usado en el resto del sistema para este mismo concepto de negocio
(`PROVEEDORES.TIPO_CUENTA`, `CUENTAS_FONDOS.TIPO_CUENTA_BANCARIA`, etc.).

## Goals / Non-Goals

**Goals:**
- Persistir en `EMPLEADOS` el tipo de cuenta bancaria (`TIPO_CUENTA`) capturado desde el Excel, que
  hoy llega hasta `SEMI_USR_EMP_VEND` pero nunca se usa en el alta.
- Validar el valor contra el dominio `T_TIPO_CUENTA_BANCO`, ampliado con los dos valores nuevos que
  pide el negocio.

**Non-Goals:**
- No se agrega ningún control/combo en el formulario para cargar tipo de cuenta manualmente fila por
  fila — la carga sigue siendo 100% por Excel, igual que el resto de los campos del pipeline.
- No se agrega columna a `grillaDatosImportacion` ni `grillaResultados` — ninguna de las dos muestra
  hoy `COD_BANCO_PAGO`/`NRO_CUENTA` (campos análogos ya existentes), así que `TIPO_CUENTA` sigue el
  mismo precedente y no se muestra en preview.
- No se crea ningún catálogo, tabla ni FK nuevos — se reutiliza el dominio `T_TIPO_CUENTA_BANCO`
  existente.
- No se toca el evento `btnCargarArchivo_CLICK` ni la firma de `PROC_INS_SEMI_USR_EMP_VEND` — el
  mapeo `fila.TIPO_CUENTA` → `TIPO_CUENTA_ENTRA` → `SEMI_USR_EMP_VEND.TIPO_CUENTA` ya existe y
  funciona, el único punto faltante era la persistencia final en `EMPLEADOS`.

## Decisions

**Reutilizar el dominio `T_TIPO_CUENTA_BANCO`, no crear tabla catálogo ni FK.** Se descartó la
alternativa original (tabla `TIPOS_CUENTAS_BANCOS` + FK) a favor de reusar el dominio Firebird
`T_TIPO_CUENTA_BANCO` (`VARCHAR(16)`, `CHECK (VALUE IN ('Cuenta Corriente','Caja de Ahorro',
'Tarjeta de Debito','Cuenta de Cheques','Cuenta clave'))`), que ya es el mecanismo establecido en el
sistema para este mismo concepto de negocio: lo usan `CUENTAS_FONDOS.TIPO_CUENTA_BANCARIA`,
`PROVEEDORES.TIPO_CUENTA`, `SEMI_PROVEEDORES.TIPO_CUENTA`, `MEDIOS_COBROS_BANCOS.TIPO_CUENTA` y
varias vistas. Crear un catálogo nuevo hubiera introducido una segunda forma de modelar "tipo de
cuenta bancaria" en paralelo a la ya existente. Confirmado con el desarrollador (cambio de diseño
posterior a la propuesta original).

**Nombre de columna `EMPLEADOS.TIPO_CUENTA` (no `COD_TIPO_CUENTA`).** Al no haber FK ni código
numérico — el dominio valida directamente el valor de texto — el nombre sigue la convención ya
usada por `PROVEEDORES.TIPO_CUENTA`/`SEMI_PROVEEDORES.TIPO_CUENTA` en vez de un prefijo `COD_`
(reservado a columnas que son códigos/FK numéricos).

**No se toca el pipeline previo a `EMPLEADOS` (Excel, staging, webservice, evento JS).** La columna
`TIPO_CUENTA` ya existe end-to-end desde el Excel hasta `SEMI_USR_EMP_VEND` (confirmado leyendo
`btnCargarArchivo_CLICK.js`: línea 91 ya mapea `fila.TIPO_CUENTA` → `TIPO_CUENTA_ENTRA`). El único
gap real era que `PROC_INS_USR_EMP_VEND` nunca leía ese valor al insertar en `EMPLEADOS`. No hay
rename de parámetro de webservice ni edición de evento en este change.

**Ampliar el dominio compartido a `VARCHAR(20)` y agregar los dos valores nuevos al `CHECK`, en vez
de crear un dominio nuevo específico para empleados.** Pedido explícito del negocio: los valores
`'Cuenta Vista'` y `'Chequera Electrónica'` deben quedar disponibles para el dominio ya existente
(no solo para `EMPLEADOS`), y `VARCHAR(20)` alcanza para ambos strings nuevos. Al ser un dominio
compartido, el `ALTER DOMAIN` afecta a todas las tablas/vistas que ya lo usan — ver Risks.

**Validación en `PROC_VAL_SEMI_USR_EMP_VEND` contra una lista fija de valores (`IN (...)`), no
contra el dominio en tiempo de validación.** Firebird no expone una forma simple de leer el `CHECK`
de un dominio desde PSQL para validarlo dinámicamente; se replica la lista de valores permitidos
como literal `IN (...)` en el SP, igual que el resto de las validaciones "campo opcional, valor
debe pertenecer a un conjunto" de este mismo procedure. Si el dominio se vuelve a ampliar en el
futuro, hay que actualizar este `IN (...)` a mano (trade-off aceptado: no hay mecanismo automático
de sincronización entre un `CHECK` de dominio y la validación de negocio de este SP puntual).

## Risks / Trade-offs

- [`ALTER DOMAIN T_TIPO_CUENTA_BANCO` es un cambio sobre un dominio compartido, no aislado a este
  formulario: lo usan `CUENTAS_FONDOS`, `PROVEEDORES`, `SEMI_PROVEEDORES`, `MEDIOS_COBROS_BANCOS` y
  las vistas `CUENTAS_FONDOS_IMPUTABLES`, `VMOVIMIENTO_FONDO`, `V_CUENTAS_FONDOS_USUARIOS_IMP`,
  `V_CUENTAS_FONDOS_USUARIOS_ASIG`, `VW_PROVEEDORES_ADD`] → Mitigación: el cambio es puramente
  aditivo/expansivo (ampliar longitud, agregar valores al `CHECK`) — no achica el rango de valores
  ni el tamaño de campo, así que no puede romper filas ni comparaciones existentes. Igual, correr el
  script contra un ambiente de prueba antes de aplicarlo en producción, dado el radio de tablas que
  toca.
- [El único consumidor de `PROC_VAL_SEMI_USR_EMP_VEND`/`PROC_INS_USR_EMP_VEND` es este mismo
  formulario (confirmado con `JKMT_DONDE_SE_USA` en la propuesta original)] → Mitigación: no
  aplica riesgo adicional, ninguno de los dos cambia de firma.

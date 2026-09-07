## Why

El formulario `importar_usuarios_empleados_vendedores` (abm/importar_usuarios_empleados_vendedores)
ya captura desde el Excel un campo `TIPO_CUENTA` (texto) que se guarda en el staging
`SEMI_USR_EMP_VEND`, pero `PROC_INS_USR_EMP_VEND` nunca lo persiste en `EMPLEADOS` — es un campo
muerto. `EMPLEADOS` no tiene hoy ningún campo para registrar el tipo de cuenta bancaria del
empleado.

## What Changes

- Ampliar el dominio existente `T_TIPO_CUENTA_BANCO` (`VARCHAR(16)`, ya usado por
  `CUENTAS_FONDOS`, `PROVEEDORES`, `SEMI_PROVEEDORES`, `MEDIOS_COBROS_BANCOS` y varias vistas) a
  `VARCHAR(20)` y agregar al `CHECK` los valores `'Cuenta Vista'` y `'Chequera Electrónica'`.
- Agregar la columna `EMPLEADOS.TIPO_CUENTA` (opcional), tipada con el dominio
  `T_TIPO_CUENTA_BANCO` — sin catálogo ni FK nuevos: la validación de valores permitidos la da el
  propio dominio.
- `PROC_VAL_SEMI_USR_EMP_VEND`: agrega validación de que, si `TIPO_CUENTA` viene informado (es
  opcional), su valor esté entre los permitidos por el dominio.
- `PROC_INS_USR_EMP_VEND`: ahora sí persiste `TIPO_CUENTA` en el `INSERT` de `EMPLEADOS`.
- El resto del pipeline (columna del Excel `TIPO_CUENTA`, `SEMI_USR_EMP_VEND.TIPO_CUENTA`,
  parámetro `TIPO_CUENTA_ENTRA` de `PROC_INS_SEMI_USR_EMP_VEND`, mapeo en el evento
  `btnCargarArchivo_CLICK`) ya existe end-to-end y no se toca — el único punto que faltaba era la
  persistencia final en `EMPLEADOS`.

## Capabilities

### New Capabilities
- `importar_usuarios_empleados_vendedores/tipo-cuenta-bancaria-empleado`: alta y validación del tipo
  de cuenta bancaria (`TIPO_CUENTA`) del empleado durante la importación masiva desde Excel.

### Modified Capabilities
(ninguna — no hay spec previo archivado para este formulario; el comportamiento de importación en
general no tiene delta spec existente que modificar, solo se agrega esta capability nueva)

## Impact

- **Formulario/código afectado**: ninguno. El evento `btnCargarArchivo_CLICK.js` ya mapea
  `fila.TIPO_CUENTA` → `TIPO_CUENTA_ENTRA` (línea 91) desde antes de este change — no requiere
  edición.
- **Tools MCP para el cambio estructural**: ninguna. No hay rename de parámetro de webservice (la
  firma de `PROC_INS_SEMI_USR_EMP_VEND` no cambia) ni cambios de control/columna de grilla.
- **Cambios de BD**:
  - `ALTER DOMAIN T_TIPO_CUENTA_BANCO` (ampliar longitud + agregar valores al `CHECK`) — afecta el
    dominio compartido por `CUENTAS_FONDOS`, `PROVEEDORES`, `SEMI_PROVEEDORES`,
    `MEDIOS_COBROS_BANCOS` y las vistas que lo usan; ver Risks/Trade-offs en design.md.
  - `ALTER TABLE EMPLEADOS ADD TIPO_CUENTA T_TIPO_CUENTA_BANCO` (nullable, sin FK).
  - `CREATE OR ALTER PROCEDURE` sobre `PROC_VAL_SEMI_USR_EMP_VEND` y `PROC_INS_USR_EMP_VEND`.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — los dos procedures tocados ya
  están declarados en `dependencias/dependencias.json` de este formulario.
- **Impacto en otros consumidores** (`JKMT_DONDE_SE_USA` sobre cada procedure modificado):
  `PROC_VAL_SEMI_USR_EMP_VEND` y `PROC_INS_USR_EMP_VEND` solo son invocados por este mismo
  formulario (`abm/importar_usuarios_empleados_vendedores`, eventos `btnValidar_CLICK`,
  `btnGuardar_CLICK`) — riesgo bajo de esos dos procedures. El riesgo real de este change está en
  ampliar el dominio compartido `T_TIPO_CUENTA_BANCO` (ver design.md).

# importacion-masiva-usuarios-empleados-vendedores Specification

## Purpose

Permite cargar un Excel con datos de personas y dar de alta en un solo lote sus registros de Usuario, Empleado y Vendedor, con una etapa de validación previa a la escritura definitiva y una grilla de resultados por fila.

## Requirements

### Requirement: Carga del Excel a la tabla de staging
El control `inputFileToLoad` (INPUT FILE) y el botón `btnCargarArchivo` (evento `BTNCARGARARCHIVO_CLICK`) SHALL parsear, en el navegador, únicamente la primera hoja ("Planilla imp") del archivo `.xlsx` seleccionado, e insertar una fila en `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` por cada fila de datos de esa hoja (a partir de la fila 3, respetando fila 2 como encabezado). Todas las filas insertadas por un mismo click SHALL compartir el mismo `TRANSACCION`: la primera llamada a `PROC_INS_SEMI_USR_EMP_VEND` del click no envía `TRANSACCION` (o envía `NULL`), recibe de vuelta el `TRANSACCION` generado, y las llamadas siguientes del mismo click lo envían.

#### Scenario: Carga de un archivo válido
- **WHEN** el usuario selecciona un `.xlsx` con la estructura de la plantilla y hace click en `btnCargarArchivo`
- **THEN** cada fila de datos de la hoja "Planilla imp" queda insertada como una fila nueva en `SEMI_USUARIOS_EMPLEADOS_VENDEDORES`, con `MENSAJE_ERROR` vacío y el mismo `TRANSACCION` para todas las filas de ese click

#### Scenario: El resto de las hojas del Excel se ignoran
- **WHEN** el archivo `.xlsx` contiene hojas adicionales de catálogo (ej. "Perfiles Seg", "Bancos", "Vendedores")
- **THEN** `btnCargarArchivo` no lee ni procesa ninguna hoja distinta de "Planilla imp"

#### Scenario: Una segunda carga tras corregir errores genera un lote nuevo
- **WHEN** el usuario ya cargó un Excel, corrige el archivo localmente (fuera del formulario) y vuelve a hacer click en `btnCargarArchivo` con el archivo corregido
- **THEN** esa segunda carga genera un `TRANSACCION` distinto al de la primera, y las filas del lote anterior permanecen en `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` sin combinarse con las del lote nuevo

#### Scenario: Fecha en celda con formato de fecha nativo de Excel
- **WHEN** el archivo `.xlsx` tiene `FECHA_NACIMIENTO` o `FECHA_INGRESO` en una celda con formato de fecha nativo de Excel (no de texto)
- **THEN** la fila se inserta en `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` con esa fecha correctamente convertida, sin quedar vacía ni con el número de serie interno de Excel

### Requirement: Grilla de datos a importar
El control `grillaDatosImportacion` (SELGRID) SHALL mostrar un subconjunto representativo de columnas de `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` (`ALIAS`, `APELLIDO_PATERNO`, `NOMBRE_SOLO`, `TIPO_DOCUMENTO`, `NRO_DOCUMENTO`, `COD_PERFIL_SEG`, `FECHA_INGRESO`, `CALLE`, `NRO`, `COD_BARRIO`), siempre incluida la columna `MENSAJE_ERROR`, filtrada al `TRANSACCION` vigente en el formulario, y SHALL refrescarse después de cada carga de archivo y después de cada ejecución de validación. Mismo criterio de columnas representativas ya usado en `abm/importacion_movimientos_fondos` (referencia de `design.md`), en vez de listar las ~41 columnas de staging.

#### Scenario: Refresco tras cargar el archivo
- **WHEN** finaliza la carga del archivo (`BTNCARGARARCHIVO_CLICK`)
- **THEN** `grillaDatosImportacion` muestra todas las filas insertadas en `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` con el `TRANSACCION` del lote recién cargado, todas con `MENSAJE_ERROR` vacío, sin mostrar filas de `TRANSACCION` distintos

### Requirement: Validación previa del lote
El botón `btnValidar` (evento `BTNVALIDAR_CLICK`) SHALL ejecutar el stored procedure `PROC_VAL_SEMI_USR_EMP_VEND` pasando el `TRANSACCION` vigente en el formulario, que SHALL recorrer únicamente las filas de `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` de ese `TRANSACCION` y grabar en `MENSAJE_ERROR` una descripción del primer problema encontrado en la fila (código de catálogo inexistente, o campo obligatorio vacío), dejando `MENSAJE_ERROR` vacío en las filas sin problemas. `PROC_VAL_SEMI_USR_EMP_VEND` SHALL ser de solo lectura sobre `USUARIOS`, `EMPLEADOS`, `VENDEDOR`, `DOMICILIOS` y `USUARIOS_PERFILES_SEGURIDAD` (no debe insertar ni modificar filas en esas tablas), y no debe afectar filas de `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` con un `TRANSACCION` distinto al recibido.

#### Scenario: Fila con código de catálogo inexistente
- **WHEN** una fila de `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` referencia un `COD_PERFIL_SEG`, `COD_CAT_EMPLEADO`, `COD_ESTADO_CIVIL`, `COD_NACIONALIDAD`, `COD_PROFESION`, `COD_NIVEL_EDUCACIONAL`, `COD_ORIGEN`, `COD_FUENTE`, `COD_CAPACITADOR`, `COD_RECLUTADOR`, `COD_PADRINO`, `COD_CATEGORIA` (vendedor) o `COD_EQUIPO` que no existe en su tabla de catálogo, o un `COD_USUARIO_CAJA`/`COD_VENDEDOR_POR_DEFECTO` distinto de `0` y no vacío que no existe en `USUARIOS`/`VENDEDOR`
- **THEN** `PROC_VAL_SEMI_USR_EMP_VEND` graba en `MENSAJE_ERROR` de esa fila una descripción indicando qué código no fue encontrado

#### Scenario: COD_USUARIO_CAJA o COD_VENDEDOR_POR_DEFECTO en 0 o vacío no se valida contra el catálogo
- **WHEN** una fila de `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` tiene `COD_USUARIO_CAJA` y/o `COD_VENDEDOR_POR_DEFECTO` en `0` o vacío
- **THEN** `PROC_VAL_SEMI_USR_EMP_VEND` no lo trata como código de catálogo inexistente — es una autorreferencia al Usuario/Vendedor que se va a crear en esa misma fila (ver `design.md` Decision 12), y no impide que `MENSAJE_ERROR` quede vacío por ese motivo

#### Scenario: Fila con campo obligatorio vacío
- **WHEN** una fila de `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` tiene vacío alguno de `ALIAS`, `CLAVE_ACCESO`, `APELLIDO_PATERNO`, `NOMBRE_SOLO`, `TIPO_DOCUMENTO`, `NRO_DOCUMENTO`, `FECHA_NACIMIENTO`, `FECHA_INGRESO`, `CALLE`, `NRO` o `BARRIO`
- **THEN** `PROC_VAL_SEMI_USR_EMP_VEND` graba en `MENSAJE_ERROR` de esa fila una descripción indicando qué campo obligatorio falta

#### Scenario: Fila sin problemas
- **WHEN** una fila de `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` no presenta ninguno de los problemas anteriores
- **THEN** `PROC_VAL_SEMI_USR_EMP_VEND` deja `MENSAJE_ERROR` vacío en esa fila

### Requirement: Alta masiva de Usuario, Empleado y Vendedor
El botón `btnGuardar` (evento `BTNGUARDAR_CLICK`) SHALL ejecutar el stored procedure `PROC_INS_USR_EMP_VEND` pasando el `TRANSACCION` vigente en el formulario, que SHALL procesar todas las filas de `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` de ese `TRANSACCION` cuyo `MENSAJE_ERROR` esté vacío, salteando sin dar de alta las filas que tengan `MENSAJE_ERROR` no vacío, y sin afectar filas de otro `TRANSACCION`. Para cada fila procesada, `PROC_INS_USR_EMP_VEND` SHALL, en este orden: (1) insertar un `DOMICILIOS` nuevo con los datos de `CALLE`, `NRO` y `COD_BARRIO`; (2) insertar `EMPLEADOS` (sin `COD_USUARIO` todavía) con `LEGAJO` autogenerado a partir del último `LEGAJO` existente en `EMPLEADOS`; (3) insertar `USUARIOS` con `COD_EMPLEADO` ya resuelto; (4) actualizar `EMPLEADOS.COD_USUARIO` con el usuario recién creado; (5) insertar `VENDEDOR` con `COD_EMPLEADO` resuelto y `LEGAJO` autogenerado a partir del último `LEGAJO` existente en `VENDEDOR`; (6) actualizar `USUARIOS.COD_VENDEDOR_POR_DEFECTO` con el vendedor recién creado; (7) insertar en `USUARIOS_PERFILES_SEGURIDAD` la relación entre el usuario recién creado y `COD_PERFIL_SEG`; (8) invocar `PROC_ALTA_PROVEEDOR_VENDEDOR` con el `COD_VENDEDOR` recién creado para dar de alta el Proveedor asociado (usado para liquidar comisiones), sin abortar la fila si esa invocación devuelve `RESULTADO=0`. `PROC_INS_USR_EMP_VEND` SHALL grabar en la propia fila de `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` los códigos generados (`COD_DOMICILIO_GENERADO`, `COD_EMPLEADO_GENERADO`, `COD_USUARIO_GENERADO`, `COD_VENDEDOR_GENERADO`, `COD_PROVEEDOR_GENERADO`). No se realiza ninguna búsqueda de domicilio, usuario, empleado o vendedor existentes antes de insertar: cada fila procesada siempre genera registros nuevos.

#### Scenario: Alta completa de una fila válida
- **WHEN** `PROC_INS_USR_EMP_VEND` procesa una fila de `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` con `MENSAJE_ERROR` vacío
- **THEN** queda creado un `DOMICILIOS`, un `EMPLEADOS` con `COD_USUARIO` apuntando al usuario creado, un `USUARIOS` con `COD_EMPLEADO` y `COD_VENDEDOR_POR_DEFECTO` resueltos, un `VENDEDOR` con `COD_EMPLEADO` resuelto, y una fila en `USUARIOS_PERFILES_SEGURIDAD` para ese usuario y su `COD_PERFIL_SEG`

#### Scenario: Filas con error no se dan de alta
- **WHEN** `PROC_INS_USR_EMP_VEND` se ejecuta y existen filas en `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` con `MENSAJE_ERROR` no vacío
- **THEN** esas filas no generan ningún registro en `DOMICILIOS`, `EMPLEADOS`, `USUARIOS`, `VENDEDOR` ni `USUARIOS_PERFILES_SEGURIDAD`, y permanecen en `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` sin `COD_USUARIO_GENERADO`

#### Scenario: Alta del Proveedor asociado al Vendedor
- **WHEN** `PROC_INS_USR_EMP_VEND` crea el `VENDEDOR` de una fila
- **THEN** invoca `PROC_ALTA_PROVEEDOR_VENDEDOR` con ese `COD_VENDEDOR` y graba el `COD_PROVEEDOR` devuelto en `COD_PROVEEDOR_GENERADO` de la fila

#### Scenario: Falla la alta del Proveedor asociado
- **WHEN** `PROC_ALTA_PROVEEDOR_VENDEDOR` devuelve `RESULTADO=0` para el Vendedor recién creado de una fila
- **THEN** la fila sigue considerada dada de alta (Usuario, Empleado, Vendedor y Perfil de Seguridad ya creados), `COD_PROVEEDOR_GENERADO` queda vacío, y no se modifica el `MENSAJE_ERROR` de validación de la fila

### Requirement: Grilla de resultados de la importación
Después de ejecutar `PROC_INS_USR_EMP_VEND`, `BTNGUARDAR_CLICK` SHALL ejecutar el stored procedure de solo lectura `PROC_LIST_RES_USR_EMP_VEND` pasando el mismo `TRANSACCION`, que SHALL devolver, para cada fila de `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` de ese `TRANSACCION`, los campos representativos del alta (`ALIAS`, `LEGAJO` de Empleado, `LEGAJO` de Vendedor, nombre completo, y el resultado: dado de alta o mensaje de error), para llenar el control `grillaResultados` (SELGRID), sin incluir filas de otro `TRANSACCION`.

#### Scenario: Resultado de una fila dada de alta
- **WHEN** una fila fue procesada exitosamente por `PROC_INS_USR_EMP_VEND`
- **THEN** `grillaResultados` muestra esa fila con sus datos representativos y un resultado que indica alta exitosa

#### Scenario: Resultado de una fila salteada por error
- **WHEN** una fila no fue procesada por tener `MENSAJE_ERROR` no vacío
- **THEN** `grillaResultados` muestra esa fila con el contenido de `MENSAJE_ERROR` como resultado

### Requirement: Limpieza nocturna de la tabla de staging
`SEMI_USUARIOS_EMPLEADOS_VENDEDORES` SHALL estar registrada en `TABLAS_A_BORRAR` (`TABLA='SEMI_USR_EMP_VEND'`, `ORDEN=1000`) para que el proceso nocturno existente que vacía tablas de staging la incluya.

#### Scenario: La tabla de staging se vacía en la limpieza nocturna
- **WHEN** corre el proceso nocturno que recorre `TABLAS_A_BORRAR`
- **THEN** `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` queda vacía, sin importar cuántos `TRANSACCION` distintos tuviera acumulados

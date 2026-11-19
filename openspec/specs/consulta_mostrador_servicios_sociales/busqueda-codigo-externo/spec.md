# busqueda-codigo-externo Specification

## Purpose

Permitir que en la Consulta Mostrador de Servicios Sociales se ubique un contrato por su código del
sistema anterior (`CONFIG_CUOTAS_PERIODICAS.CODIGO` o `CODIGO_EXTERNO_2`) y ver ambos códigos en la
ficha del contrato.

## Requirements

### Requirement: Búsqueda exacta por Código o Código Externo 2
Al hacer click en buscar del control `SEARCH_COD_EXT` (título "Código / Cód. Externo 2") del
formulario `abm/ConsultaMostradorServiciosSociales`, el sistema SHALL buscar mediante
`PROC_LIST_CONFIG_X_COD_EXTERNO` las filas de `CONFIG_CUOTAS_PERIODICAS` cuyo `CODIGO_EXTERNO_2` o
`CODIGO` sea igual al valor ingresado. La comparación MUST ser exacta (sin coincidencias parciales),
MUST ignorar los espacios al inicio y al final, y MUST tener en cuenta mayúsculas y minúsculas tal como
están guardadas. El resultado MUST tener como máximo 100 contratos.

#### Scenario: Coincidencia por Código Externo 2
- **WHEN** el usuario ingresa `MX00068` en `SEARCH_COD_EXT` y un único contrato tiene
  `CODIGO_EXTERNO_2 = 'MX00068'`
- **THEN** `PROC_LIST_CONFIG_X_COD_EXTERNO` devuelve ese contrato con `RESULTADO = 1`

#### Scenario: Coincidencia por Código
- **WHEN** el usuario ingresa `007052` y un contrato tiene `CODIGO = '007052'`
- **THEN** `PROC_LIST_CONFIG_X_COD_EXTERNO` devuelve ese contrato con `RESULTADO = 1`

#### Scenario: Valor parcial
- **WHEN** el usuario ingresa `MX0006` y ningún contrato tiene exactamente ese `CODIGO` ni ese
  `CODIGO_EXTERNO_2`
- **THEN** no se devuelve ningún contrato, aunque exista `MX00068`

#### Scenario: Valor con espacios
- **WHEN** el usuario ingresa ` MX00068 ` (con espacios alrededor)
- **THEN** se encuentra el contrato con `CODIGO_EXTERNO_2 = 'MX00068'`

### Requirement: Respeto del check Sólo Activo
La búsqueda de `SEARCH_COD_EXT` SHALL respetar el check `chkActivo`. Si está marcado, solo se
devuelven contratos con `CONFIG_CUOTAS_PERIODICAS.FECHA_BAJA IS NULL`. Si no está marcado, se
devuelven contratos con y sin baja.

#### Scenario: Contrato dado de baja con Sólo Activo marcado
- **WHEN** `chkActivo` está marcado y el único contrato con ese código tiene `FECHA_BAJA` informada
- **THEN** se muestra "No se encontraron contratos con ese código" y la ficha no se carga

#### Scenario: Contrato dado de baja con Sólo Activo desmarcado
- **WHEN** `chkActivo` no está marcado y el único contrato con ese código tiene `FECHA_BAJA` informada
- **THEN** la ficha se carga con ese contrato

### Requirement: Rechazo de valores de relleno
`PROC_LIST_CONFIG_X_COD_EXTERNO` SHALL rechazar como valor de búsqueda:
- el vacío;
- cualquier valor compuesto solo por ceros (`0`, `0000`);
- `NA`, `N/A` y `S/N`, sin importar mayúsculas o minúsculas.

En esos casos devuelve una única fila con `RESULTADO = 0` y `MENSAJE_ERROR = 'Código no válido para
búsqueda'`, sin consultar contratos. El formulario MUST mostrar ese mensaje con `BSAlert`.

#### Scenario: Búsqueda con valor de relleno
- **WHEN** el usuario ingresa `N/A` (o `0`, `na`, `S/N`, o deja vacío) y hace click en buscar
- **THEN** se muestra "Código no válido para búsqueda" y la ficha no cambia

### Requirement: Sin resultados
Si ningún contrato coincide, `PROC_LIST_CONFIG_X_COD_EXTERNO` SHALL devolver una única fila con
`RESULTADO = 0` y `MENSAJE_ERROR = 'No se encontraron contratos con ese código'`, y el formulario
MUST mostrarla con `BSAlert`.

#### Scenario: Código inexistente
- **WHEN** el usuario ingresa un código que no está en `CODIGO` ni en `CODIGO_EXTERNO_2`
- **THEN** se muestra "No se encontraron contratos con ese código"

### Requirement: Carga del contrato según la cantidad de resultados
Si la búsqueda devuelve un único contrato, el formulario SHALL cargarlo invocando
`BuscaDatos({COD_CONFIGURACION_ING: <COD_CONFIGURACION>})`, igual que la búsqueda por Solicitud
(`TXTCOD_CONFIG`). Si devuelve más de uno, SHALL abrir el browser
`BROW_PROC_LIST_CONFIG_X_COD_EXTERNO` con estas columnas: Contrato Planes (`CODIGO_EXTERNO_2`),
Código ISSSTE (`CODIGO`), Solicitud, Titular, Nro. Doc. y Baja. Al elegir una fila, invoca `BuscaDatos` con el `COD_CONFIGURACION` de esa fila.

#### Scenario: Un solo contrato encontrado
- **WHEN** la búsqueda devuelve una sola fila con `RESULTADO = 1`
- **THEN** se ejecuta `BuscaDatos({COD_CONFIGURACION_ING})` con ese `COD_CONFIGURACION`, sin una
  ventana intermedia de selección por código

#### Scenario: Código repetido en varios contratos
- **WHEN** el valor ingresado coincide con el `CODIGO` de 3 contratos
- **THEN** se abre `BROW_PROC_LIST_CONFIG_X_COD_EXTERNO` con esos 3 contratos y, al elegir uno, la
  ficha se carga con el contrato elegido

### Requirement: Visualización de Código y Código Externo 2 en la ficha
Al cargar un contrato, `llenarcampos` SHALL mostrar en `codigoExterno` ("Código Externo") el
`CONFIG_CUOTAS_PERIODICAS.CODIGO` del contrato y en `codigoExterno2` ("Código Externo 2") su
`CODIGO_EXTERNO_2`, ambos obtenidos con `PROC_GET_CODIGOS_EXT_CONFIG`. Los dos controles son de solo
lectura, van lado a lado (`col-md-6` cada uno) en `CONTROL_FORM_1000148` de la solapa Datos de
Certificado, y quedan vacíos si el campo no tiene valor. Esto vale sea cual sea el buscador usado
para cargar el contrato.

#### Scenario: Contrato migrado con ambos códigos
- **WHEN** se carga un contrato con `CODIGO = '007052'` y `CODIGO_EXTERNO_2 = 'MX00068'`
- **THEN** `codigoExterno` muestra `007052` y `codigoExterno2` muestra `MX00068`

#### Scenario: Contrato cargado desde otro buscador
- **WHEN** el contrato se carga buscando por Cliente (`TXTCLIENTE`)
- **THEN** `codigoExterno` y `codigoExterno2` muestran igual los códigos de ese contrato

#### Scenario: Contrato sin Código Externo 2
- **WHEN** se carga un contrato con `CODIGO_EXTERNO_2` nulo o vacío
- **THEN** `codigoExterno2` queda vacío, sin error visible

### Requirement: Limpieza del buscador
Al limpiar el buscador `SEARCH_COD_EXT` (evento `SEARCH_COD_EXT_CLICKLIMPIAR`) o el formulario
(`limpiarcampos`), el sistema SHALL vaciar `SEARCH_COD_EXT`, `codigoExterno` y `codigoExterno2`.

#### Scenario: Limpiar después de una búsqueda
- **WHEN** hay un contrato cargado y el usuario limpia el buscador `SEARCH_COD_EXT`
- **THEN** `SEARCH_COD_EXT`, `codigoExterno` y `codigoExterno2` quedan vacíos

### Requirement: Textos para México
Con el precompilador `PRJ_MEXICO` activo, `FORM_SCRIPTS` SHALL mostrar la etiqueta del buscador
`SEARCH_COD_EXT` como "Código ISSSTE / Contrato Planes", la de `codigoExterno` como "Código ISSSTE" y
la de `codigoExterno2` como "Contrato Planes". Sin `PRJ_MEXICO`, las etiquetas MUST seguir siendo las
de la estructura: "Código / Cód. Externo 2", "Código Externo" y "Código Externo 2".

#### Scenario: Instalación de México
- **WHEN** se abre la consulta en una instalación con `PRJ_MEXICO`
- **THEN** se ven "Código ISSSTE / Contrato Planes", "Código ISSSTE" y "Contrato Planes"

#### Scenario: Otra instalación
- **WHEN** se abre la consulta en una instalación sin `PRJ_MEXICO`
- **THEN** se ven "Código / Cód. Externo 2", "Código Externo" y "Código Externo 2"

# armado-direccion-domicilio Specification

## Purpose

Garantiza que el nombre de calle mostrado y la dirección completa (en pantalla y persistida en
`DOMICILIOS.DIRECCION`) de un domicilio sean correctos y no dupliquen texto, incluso cuando la
columna de texto libre `CALLE` está vacía pero el domicilio tiene calle/barrio/localidad vinculados.

## Requirements

### Requirement: Fallback al nombre de calle vinculado
En `abm/frame_domicilios`, cuando se carga un domicilio existente (función
`cargarDomicilioExistente`) y `resultados[0].CALLE` (columna de texto libre `DOMICILIOS.CALLE`)
viene vacío o nulo, el campo `FDomicilio_calle` SHALL mostrar `resultados[0].NOMBRE_CALLE` (nombre
resuelto vía `DOMICILIOS.COD_CALLE` -> `CALLES.NOMBRE`, ya devuelto por el webservice
`Get_Domicilio_Completo` / SP `PROC_GET_DOMICILIO_COMP_WEB`).

#### Scenario: Domicilio con COD_CALLE vinculado pero CALLE vacío
- **WHEN** se abre en `abm/clientes` (solapa "Domicilio Personal") un cliente cuyo domicilio tiene
  `COD_CALLE` poblado y `CALLE` (texto libre) en NULL
- **THEN** el campo "Calle" del frame muestra el `NOMBRE_CALLE` resuelto, no queda vacío

#### Scenario: Domicilio con CALLE de texto libre ya cargada
- **WHEN** se abre un domicilio cuyo `CALLE` (texto libre) tiene un valor no vacío
- **THEN** el campo "Calle" sigue mostrando ese valor de `CALLE`, sin cambios de comportamiento

### Requirement: Sin duplicado al armar la dirección en pantalla (rama por defecto)
En `FDOMICILIO_armardireccion`, la rama `else` (caso Argentina/Arevalo, sin precompilador de país
específico) SHALL construir el valor de `FDomicilio_txtdireccion` sin reconcatenar sobre el valor ya
completo cargado en `FDomicilio_txtdireccionAux`.

#### Scenario: Recalcular dirección varias veces en la misma sesión sin recargar
- **WHEN** un usuario edita y guarda un domicilio (rama por defecto) más de una vez en la misma
  sesión de navegador, sin recargar la página
- **THEN** el campo "Direccion" no acumula texto duplicado entre cada guardado

#### Scenario: Guard de carga se resetea por registro
- **WHEN** se carga un nuevo registro de domicilio en el frame
- **THEN** el guard que evita reconstruir la dirección durante la carga (contador de carga) se
  reinicia para ese registro, en vez de continuar decrementado de forma acumulada desde cargas de
  registros anteriores en la misma sesión

### Requirement: Localidad persistida aunque la calle resuelta quede vacía
`PROC_INSERT_DOMICILIO_WEB` y `PROC_MODIF_DOMICILIO_WEB` SHALL incluir barrio, localidad y
provincia en `DOMICILIOS.DIRECCION` también en la rama que corre cuando la calle resuelta
(`CALLE_1_SAL`/`CALLE_2_SAL`) queda vacía, igual que ya hace la rama hermana cuando hay calle
resuelta.

#### Scenario: Alta o modificación de domicilio con calle vacía y barrio asignado
- **WHEN** se inserta o modifica un domicilio a través de `Insertar_Domicilio_Web` /
  `Actualizar_Domicilio_Web` (u otro consumidor de `PROC_INSERT_DOMICILIO_WEB` /
  `PROC_MODIF_DOMICILIO_WEB`) sin calle resuelta, pero con `COD_BARRIO`/`COD_LOCALIDAD` asignados
- **THEN** `DOMICILIOS.DIRECCION` resultante incluye el nombre de barrio, localidad y provincia,
  no solo altura/piso/manzana/casa/observaciones

#### Scenario: Alta o modificación de domicilio con calle resuelta (comportamiento existente)
- **WHEN** se inserta o modifica un domicilio con calle resuelta (no vacía)
- **THEN** `DOMICILIOS.DIRECCION` se sigue armando igual que hoy (sin cambios de comportamiento en
  esa rama)

### Requirement: Calle de texto libre persistida en la rama Argentina/Arévalo
En `abm/frame_domicilios`, cuando el frame se inicializa por la rama Argentina/Arévalo
(`inicializarCamposArevalo` o `inicializarCamposArgentina`: precompilador `PRJ_AREVALO`,
`PRJ_ARGENTINA` o sin precompilador de país), el selector del nomenclador `FDomicilio_ddlcalle` SHALL
quedar fuera de la página, de modo que al grabar (`Insertar_Domicilio_Web` /
`Actualizar_Domicilio_Web`) no se envíe `COD_CALLE` y la calle escrita en `FDomicilio_calle` se
persista en `DOMICILIOS.CALLE` sin ser reemplazada por `CALLES.NOMBRE` en
`PROC_MODIF_DOMICILIO_WEB`.

#### Scenario: Modificar la calle de un domicilio con COD_CALLE cargado
- **WHEN** en `abm/clientes` (rama Argentina/Arévalo) se abre un domicilio con `DOMICILIOS.COD_CALLE`
  poblado, se cambia el texto de `FDomicilio_calle` (ej. "POETA LUGONES") y se graba
- **THEN** al reabrir el domicilio `FDomicilio_calle` muestra la calle nueva, `DOMICILIOS.CALLE` y
  `DOMICILIOS.DIRECCION` la contienen y `DOMICILIOS.COD_CALLE` queda en NULL

#### Scenario: Modificar un domicilio sin COD_CALLE
- **WHEN** en la rama Argentina/Arévalo se modifica la calle de un domicilio con `COD_CALLE` en NULL
- **THEN** la calle escrita se persiste igual que hoy, sin cambios de comportamiento

#### Scenario: Domicilio con COD_CALLE y CALLE vacío se sigue mostrando
- **WHEN** en la rama Argentina/Arévalo se abre un domicilio con `COD_CALLE` poblado y `CALLE` vacío
- **THEN** `FDomicilio_calle` sigue mostrando `NOMBRE_CALLE` (requisito "Fallback al nombre de calle
  vinculado") y, si se graba sin tocarla, `DOMICILIOS.CALLE` queda con ese nombre

#### Scenario: Países con selector del nomenclador visible sin cambios
- **WHEN** el frame se inicializa con `PRJ_PARAGUAY` (selector `FDomicilio_ddlcalle` visible) y se
  elige otra calle del nomenclador
- **THEN** se sigue grabando `COD_CALLE` y `DOMICILIOS.CALLE` toma el nombre del nomenclador, igual
  que hoy

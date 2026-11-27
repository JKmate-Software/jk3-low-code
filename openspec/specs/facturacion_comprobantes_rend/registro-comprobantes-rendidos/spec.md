# registro-comprobantes-rendidos Specification

## Purpose

Define cómo se buscan y se facturan (Registrar) las cuotas de créditos y de cuotas periódicas ya
rendidas en `abm/facturacion_comprobantes_rend`, en las solapas Créditos y Cuotas Periódicas.

## Requirements

### Requirement: Usuario Imputa solo filtra la búsqueda
Los combos `ddlUsuCre` (Créditos) y `ddlUsuCuo` (Cuotas Periódicas) SHALL usarse solo como filtro
de búsqueda (`PCOD_USUARIO` de `Get_Rend_Cuotas_Credito` / `Get_Rend_Cuotas_Periodicas`). Registrar
SHALL enviar siempre `_cod_usuario` como `COD_USUARIO` a `Get_Fac_Comp_Rend_Cred` /
`Get_Fac_Comp_Rend_Cuo_per`, haya o no un usuario elegido en el combo.

#### Scenario: Registrar Créditos sin usuario elegido
- **WHEN** el usuario tiene resultados en `GRILLA_RESUL_CRE`, `ddlUsuCre` vacío, `IN_CHECK` tildado con `ddlTipComCre` y `ddlTalCre` elegidos, y presiona Registrar (`CONTROL_FORM_100383290`)
- **THEN** no aparece el mensaje "Debe seleccionar Usuario Imputa." y se llama a `Get_Fac_Comp_Rend_Cred` con `COD_USUARIO` = `_cod_usuario`

#### Scenario: Registrar con otro usuario elegido en el combo
- **WHEN** el usuario buscó con `ddlUsuCre` o `ddlUsuCuo` en un usuario distinto del logueado y presiona Registrar
- **THEN** `COD_USUARIO` enviado es `_cod_usuario`, no el valor del combo

#### Scenario: Buscar filtrando por usuario
- **WHEN** el usuario elige un usuario en `ddlUsuCuo` y presiona Actualizar (`CONTROL_FORM_100383291`)
- **THEN** `Get_Rend_Cuotas_Periodicas` recibe ese usuario en `PCOD_USUARIO` y la grilla muestra solo las cuotas imputadas por él

### Requirement: Check de tipo de comprobante y talonario controla su visibilidad
En cada solapa, el check "Usar Tipo Comprobante y Talonario seleccionado" (`IN_CHECK` en Créditos,
`IN_CHECK_CUO_PER` en Cuotas Periódicas) SHALL mostrar los combos de tipo de comprobante y talonario
de esa misma solapa (`ddlTipComCre`/`ddlTalCre`, `ddlTipComCuo`/`ddlTalCuo`) cuando está tildado, y
SHALL ocultarlos cuando está destildado. El estado SHALL aplicarse al cargar el formulario y en cada
cambio del check. Ocultar un combo no borra su valor.

#### Scenario: Formulario recién abierto
- **WHEN** se abre el formulario y los checks `IN_CHECK` / `IN_CHECK_CUO_PER` están destildados
- **THEN** `ddlTipComCre`, `ddlTalCre`, `ddlTipComCuo` y `ddlTalCuo` no se ven

#### Scenario: Tildar el check en una solapa
- **WHEN** el usuario tilda `IN_CHECK_CUO_PER`
- **THEN** se ven `ddlTipComCuo` y `ddlTalCuo`, y los combos de la solapa Créditos no cambian

#### Scenario: Destildar el check
- **WHEN** el usuario destilda `IN_CHECK`
- **THEN** `ddlTipComCre` y `ddlTalCre` dejan de verse

### Requirement: Buscar en Cuotas Periódicas sin tipo de comprobante ni talonario obligatorios
Actualizar en Cuotas Periódicas (`CONTROL_FORM_100383291`) SHALL buscar sin exigir el check
`IN_CHECK_CUO_PER`, el tipo de comprobante `ddlTipComCuo` ni el talonario `ddlTalCuo`. SHALL enviar
`PCOD_TALONARIO` a `Get_Rend_Cuotas_Periodicas` solo si `IN_CHECK_CUO_PER` está tildado y `ddlTalCuo`
tiene valor; en cualquier otro caso SHALL omitirlo. Qué devuelve `REND_CUOTAS_PERIODICAS_JK3` con
`PCOD_TALONARIO` nulo queda fuera de este change: lo resuelve una actualización del SP a cargo de otra
persona.

#### Scenario: Buscar con el check destildado
- **WHEN** `IN_CHECK_CUO_PER` está destildado y se presiona Actualizar
- **THEN** no aparece ningún aviso de validación y se llama a `Get_Rend_Cuotas_Periodicas` sin `PCOD_TALONARIO`, aunque `ddlTalCuo` (oculto) conserve un valor

#### Scenario: Buscar con check tildado y talonario elegido
- **WHEN** `IN_CHECK_CUO_PER` está tildado, `ddlTalCuo` tiene valor y se presiona Actualizar
- **THEN** se llama a `Get_Rend_Cuotas_Periodicas` con `PCOD_TALONARIO` = `ddlTalCuo` y se llena `GRILLA_RESUL_CUO`

#### Scenario: Buscar con check tildado y sin talonario
- **WHEN** `IN_CHECK_CUO_PER` está tildado, `ddlTalCuo` está vacío y se presiona Actualizar
- **THEN** no aparece ningún aviso de validación y se llama a `Get_Rend_Cuotas_Periodicas` sin `PCOD_TALONARIO`

### Requirement: Validaciones de Registrar
Registrar en ambas solapas (`CONTROL_FORM_100383290` Créditos, `CONTROL_FORM_100383292` Cuotas)
SHALL exigir, antes de llamar a cualquier webservice:
- que haya resultados (`FILTRO_CREDITO` / `FILTRO_CUOTA` con valor);
- al menos una fila seleccionada en la grilla de la solapa;
- el check de la solapa tildado;
- el tipo de comprobante y el talonario elegidos;
- una fecha válida (`txtFecCre` / `txtFecCuo`).

#### Scenario: Registrar con el check destildado
- **WHEN** hay resultados, `IN_CHECK` está destildado y se presiona Registrar en Créditos
- **THEN** aparece un aviso pidiendo tildar el check y elegir tipo de comprobante y talonario, y no se llama a `Insertar_Sel_Semi_Rend_Cre` ni a `Get_Fac_Comp_Rend_Cred`

#### Scenario: Registrar sin filas seleccionadas
- **WHEN** hay resultados en `GRILLA_RESUL_CUO` pero ninguna fila seleccionada y se presiona Registrar
- **THEN** aparece un aviso pidiendo seleccionar al menos una fila y no se llama a ningún webservice

#### Scenario: Registrar Cuotas sin tipo de comprobante
- **WHEN** hay resultados, `IN_CHECK_CUO_PER` está tildado, `ddlTalCuo` tiene valor, `ddlTipComCuo` está vacío y se presiona Registrar
- **THEN** aparece "Debe seleccionar Comprobante y Talonario." y no se llama a `Insertar_Sel_Semi_Rend_Cuo`

### Requirement: Indicador de proceso al registrar
Registrar en ambas solapas SHALL mostrar `#spinner` antes de empezar a procesar, de modo que se vea
mientras corren las llamadas a `Insertar_Sel_Semi_Rend_*` y a la generación. SHALL ocultarlo al
terminar, tanto si sale bien como si falla. El botón Registrar SHALL quedar deshabilitado mientras
se procesa, para evitar un doble envío. Si la generación informa un error o falla, el botón SHALL
seguir deshabilitado hasta una nueva búsqueda: las filas que sí se facturaron siguen seleccionadas en
la tabla semi y un segundo Registrar las facturaría de nuevo.

#### Scenario: Spinner durante el registro
- **WHEN** se presiona Registrar con todas las validaciones cumplidas
- **THEN** `#spinner` se ve antes de que termine la primera llamada a `Insertar_Sel_Semi_Rend_*` y se oculta al volver `Get_Fac_Comp_Rend_Cred` / `Get_Fac_Comp_Rend_Cuo_per` (éxito o error)

### Requirement: Resultado de Registrar
Al terminar Registrar sin errores, el formulario SHALL mostrar un mensaje de éxito, vaciar la grilla
de la solapa (`GRILLA_RESUL_CRE` / `GRILLA_RESUL_CUO`) y limpiar su filtro (`FILTRO_CREDITO` /
`FILTRO_CUOTA`). Si la generación informa que alguna fila no se facturó, SHALL mostrar el mensaje
recibido y dejar la grilla con el resultado de cada fila (`RESULTADO`). En Créditos, una respuesta
sin filas de `Get_Fac_Comp_Rend_Cred` SHALL tratarse como éxito, sin error de JavaScript.

#### Scenario: Cuotas facturadas sin errores
- **WHEN** `Get_Fac_Comp_Rend_Cuo_per` devuelve `RESULTADO` = 1 y `MENSAJE_ERROR` vacío
- **THEN** se ve un mensaje de éxito, `GRILLA_RESUL_CUO` queda vacía y `FILTRO_CUOTA` sin valor

#### Scenario: Cuotas con filas no facturadas
- **WHEN** `Get_Fac_Comp_Rend_Cuo_per` devuelve `MENSAJE_ERROR` con texto (p. ej. "Algunas cuotas no se facturaron")
- **THEN** se ve ese mensaje y `GRILLA_RESUL_CUO` se recarga con `PROC_GET_COMP_REND_CUO_PER`, mostrando el `RESULTADO` de cada fila

#### Scenario: Créditos sin filas de respuesta
- **WHEN** `Get_Fac_Comp_Rend_Cred` devuelve un arreglo vacío
- **THEN** se ve un mensaje de éxito, `GRILLA_RESUL_CRE` queda vacía, `FILTRO_CREDITO` sin valor y no hay error en la consola

### Requirement: Fecha inicial
Al cargar el formulario, `txtFecCre` y `txtFecCuo` SHALL tener la fecha del día en formato
DD/MM/YYYY. Toda fecha que se manda a un webservice de este proceso SHALL ir en YYYY-MM-DD.

#### Scenario: Apertura del formulario
- **WHEN** se abre `abm/facturacion_comprobantes_rend`
- **THEN** `txtFecCre` y `txtFecCuo` muestran la fecha del día

#### Scenario: Fecha enviada al registrar Créditos
- **WHEN** se registra en Créditos con `txtFecCre` = 05/11/2026
- **THEN** `Get_Fac_Comp_Rend_Cred` recibe `FECHA` = `2026-11-05`

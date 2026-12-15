## ADDED Requirements

### Requirement: Orden generada respeta la autorización automática de la estación
Cuando **Guardar Cambios** (`CONTROL_FORM_100381505`) genera órdenes vía `Insertar_Orden_Serv_Sep`
(`PROC_GENE_ORDENES_SERV_SEP_JK3`), si en `ESTACIONES_PROCESO_EJECUTA` la estación del usuario que operó
(`COD_USUARIO`) para el proceso inicial del circuito elegido (`CIRCUITOS_MODELOS.COD_PROCESO_INICIAL`) y
la sucursal del servicio (`SERVICIO_SEPELIO.COD_SUCURSAL`) tiene `AUTORIZA_AUTOMATICO = 1`, cada renglón
de la orden en `DET_COMPROBANTES_PROVEEDORES` SHALL quedar con `COD_USUARIO_AUTORIZO` igual a ese
usuario y `FECHA_HORA_AUTORIZO` con la fecha y hora de la generación. Si además el paso siguiente al
proceso inicial en `DET_CIRCUITOS_MODELOS` es un proceso con `PROCESOS.ES_PROCESO_AUTORIZACION = 1`, ese
paso SHALL registrarse en `CIRCUITO_PROCESO_HISTORIAL` para la orden, con el mismo usuario. Sin esa marca
(estación inexistente o `AUTORIZA_AUTOMATICO = 0`), los renglones SHALL quedar con
`COD_USUARIO_AUTORIZO` y `FECHA_HORA_AUTORIZO` nulos y el historial solo con el proceso inicial.

#### Scenario: Circuito sin paso de autorización, usuario con autorización automática
- **WHEN** un usuario con `AUTORIZA_AUTOMATICO = 1` en el proceso 63 y la sucursal del servicio genera una orden eligiendo el circuito 27 (63 → 32)
- **THEN** todos los renglones de la orden quedan con `COD_USUARIO_AUTORIZO` = ese usuario y `FECHA_HORA_AUTORIZO` no nula, el historial tiene solo el paso 63, y `PROC_DET_REM_CIRCUITOS_COMPRAS` la carga en la remisión (proceso 32)

#### Scenario: Circuito con paso de autorización, usuario con autorización automática
- **WHEN** un usuario con `AUTORIZA_AUTOMATICO = 1` en el proceso 30 y la sucursal del servicio genera una orden eligiendo el circuito 37 (30 → 31 → 32)
- **THEN** los renglones quedan autorizados por ese usuario y `CIRCUITO_PROCESO_HISTORIAL` de la orden tiene los pasos 30 y 31, ambos con ese `COD_USUARIO`

#### Scenario: Usuario sin autorización automática
- **WHEN** el usuario que genera la orden no tiene estación en el proceso inicial y la sucursal, o la tiene con `AUTORIZA_AUTOMATICO = 0`
- **THEN** los renglones quedan con `COD_USUARIO_AUTORIZO` y `FECHA_HORA_AUTORIZO` nulos y el historial solo tiene el proceso inicial, como antes del cambio

#### Scenario: Varias órdenes en un mismo guardado
- **WHEN** el guardado genera dos órdenes por haber dos proveedores y el usuario tiene `AUTORIZA_AUTOMATICO = 1`
- **THEN** las dos órdenes quedan con todos sus renglones autorizados por ese usuario

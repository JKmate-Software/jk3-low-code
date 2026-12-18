# Spec Delta

## Purpose

Evita que se modifiquen los datos generales de un servicio de sepelio ya terminado en la instalación
de Futuro, sin afectar su consulta ni el comportamiento de las demás instalaciones.

## ADDED Requirements

### Requirement: Datos generales en solo lectura con servicio terminado en PRJ_FUTURO
El formulario `funeraria_datos_generales` SHALL impedir modificar `ddlTipSer`, `ddlVendedor`, `ddlSuc`
y `obsservsep`, y SHALL deshabilitar `BTN_CONTINUAR`, cuando `existePrecompilador("PRJ_FUTURO")` sea
verdadero y `Get_Serv_Sep_Fecha` devuelva `FECHA_HORA_FINALIZO` con valor.

#### Scenario: Servicio terminado en PRJ_FUTURO
- **WHEN** se abre `funeraria_datos_generales` con `PRJ_FUTURO` activo y un servicio con
  `FECHA_HORA_FINALIZO` con valor
- **THEN** `ddlTipSer`, `ddlVendedor` y `ddlSuc` no permiten abrir el desplegable ni limpiar la
  selección, `obsservsep` no admite escritura y `BTN_CONTINUAR` está deshabilitado

#### Scenario: Los datos cargados se siguen viendo
- **WHEN** el formulario está bloqueado por servicio terminado
- **THEN** los controles muestran los valores cargados y `BTN_CONSULTA_SERV` sigue habilitado

### Requirement: Empresas que comparten el servicio bloqueadas con servicio terminado
Con `PRJ_FUTURO` activo y el servicio terminado, el formulario SHALL ocultar las acciones de alta
(`#plus`) y baja (`#minus`) de `GRILLA_ENTIDAD_PREST`, y SHALL mantener visible la grilla.

#### Scenario: Grilla de empresas en servicio terminado
- **WHEN** se abre un servicio terminado con `PRJ_FUTURO` activo
- **THEN** `GRILLA_ENTIDAD_PREST` muestra sus registros y `#plus` y `#minus` no están visibles

### Requirement: Rechazo de grabaciones con servicio terminado
Con `PRJ_FUTURO` activo y el servicio terminado, el formulario SHALL avisar al usuario y SHALL NOT
invocar `UPD_DATOS_GENERALES_SERV_SEP`, `PROC_INS_ENTID_PRES_X_SERV` ni `PROC_DEL_ENTID_PRES_X_SERV`.

#### Scenario: Intento de grabar en servicio terminado
- **WHEN** se ejecuta `guardarContinuar()`, `agregarEntidadPrest()` o `eliminarEntidadPres()` con el
  formulario bloqueado
- **THEN** se muestra un aviso con `BSAlert` y no se llama a ningún webservice de grabación

### Requirement: Edición habilitada fuera de la condición de bloqueo
El formulario SHALL conservar su comportamiento de edición actual cuando el servicio no esté terminado
o `PRJ_FUTURO` no esté activo.

#### Scenario: Servicio no terminado en PRJ_FUTURO
- **WHEN** se abre con `PRJ_FUTURO` activo un servicio con `FECHA_HORA_FINALIZO` nulo
- **THEN** los controles, `BTN_CONTINUAR`, `#plus` y `#minus` están habilitados

#### Scenario: Servicio terminado en otra instalación
- **WHEN** se abre un servicio terminado sin `PRJ_FUTURO` activo
- **THEN** el formulario se comporta igual que antes de este cambio

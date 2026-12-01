**Tarea JKmate:** #6506 -- Talonarios - Fecha baja

## Why

En el ABM Talonarios los usuarios cargan una fecha futura en "Fecha de Baja" pensando que programan la baja, pero
el sistema trata cualquier `FECHA_BAJA` cargada como "dado de baja" (unos 50 procedimientos que leen
`TALONARIOS.FECHA_BAJA` solo distinguen nulo / no nulo). La tarea pide avisarlo con la propiedad Ayuda del control,
pero el tipo de control de la fecha (27, INPUT DATE2) no muestra la Ayuda en pantalla, así que hace falta otro
camino para que el aviso se vea, y conviene además impedir el error al grabar.

## What Changes

- Mostrar debajo del control "Fecha de Baja" el texto: "Solo ingresar fecha si está dado de baja, el sistema no
  reconoce fechas futuras".
- Cargar el mismo texto en la propiedad `AYUDA` del control, para que quede documentado (hoy no se renderiza).
- Al grabar (alta y modificación), rechazar una `FECHA_BAJA` posterior a la fecha actual con un mensaje al usuario
  y sin grabar. Fecha vacía, de hoy o anterior se graba como hasta ahora.

## Capabilities

### New Capabilities
- `talonarios/fecha-baja-sin-fechas-futuras`: aviso visible en "Fecha de Baja" y rechazo al grabar de una fecha de
  baja futura en el ABM Talonarios.

### Modified Capabilities
<!-- Ninguna: `talonarios/validacion-prenumerado-control-impresion` no cambia sus requisitos. -->

## Impact

- **Formulario**: `JK3-ADA/Forms/1111111672-talonarios/` (`abm/talonarios`), control `CONTROL_FORM_10021`
  (`COD_PROCESO_SISTEMA_CONTROL` 10020, campo `FECHA_BAJA`).
- **Eventos (edición de existentes)**: `eventos/1111111672-FORM_SCRIPTS.js` (aviso y función de validación),
  `eventos/1111111672-FORM_ONBEFOREINSERTRECORD.js` y `eventos/1111111672-FORM_ONBEFOREUPDATERECORD.js` (llaman
  a la validación además de `validarPrenumeradoControlImpresion`).
- **Tools MCP**: `modificar_control` (propiedad `AYUDA`), `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema ni scripts.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`.
- **Datos existentes**: en DESARROLLO no hay talonarios con baja futura (0 de 275 con baja). En una base de
  cliente que tenga alguno, modificarlo va a exigir corregir la fecha antes de grabar.
- **Fuera de alcance**: cambiar la plantilla del tipo 27 en `TIPOS_CONTROLES` para que muestre `:AYUDA` (afecta
  2064 controles; pedido aparte a plataforma) y que los procedimientos interpreten bajas programadas.

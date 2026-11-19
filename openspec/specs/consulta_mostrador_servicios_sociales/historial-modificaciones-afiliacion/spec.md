# historial-modificaciones-afiliacion Specification

## Purpose

Mostrar, para el cliente Plenitud, en la sección Contactos (subpestaña "Titular actual") de Consulta Mostrador, las modificaciones registradas de una afiliación con fecha-hora, usuario, causa y número de pedido.

## Requirements

### Requirement: Grilla de modificaciones registradas en Contactos solo para Plenitud
La subpestaña "Titular actual" (`TAB_CONTACTOS_ACTUAL`) de la sección Contactos del formulario Consulta Mostrador Servicios Sociales (1000010134) SHALL mostrar, debajo de los mensajes del titular y del campo para cargarlos, el panel "Modificaciones registradas" (`PANEL_MODIF_AFI`) con la grilla `GRILLA_MODIF_AFI` y las columnas Fecha-Hora, Usuario, Causa y N° Pedido, únicamente cuando el precompilador `PRJ_PLENITUD` está activo. En otros clientes MUST NOT ser visible. La pestaña "Cambios en la afiliación" (`CONTROL_FORM_111747183`) MUST NOT contener ese panel y SHALL comportarse como antes del change.

#### Scenario: Cliente distinto de Plenitud
- **WHEN** la sección Contactos se abre en una instalación sin `PRJ_PLENITUD`
- **THEN** no se ve el panel "Modificaciones registradas" y la sección funciona igual que antes del change

#### Scenario: Plenitud
- **WHEN** la sección Contactos se abre en Plenitud
- **THEN** en "Titular actual" se ve el panel "Modificaciones registradas", con su título como encabezado y `GRILLA_MODIF_AFI` adentro, debajo de los mensajes

#### Scenario: Pestaña Cambios
- **WHEN** en cualquier cliente el usuario abre "Cambios en la afiliación" y presiona Obtener
- **THEN** solo se carga `GRILLA_AFI`, no aparece el panel de modificaciones y no se invoca `PROC_GET_LOG_MODIF_CONFIG`

### Requirement: Carga automática de la grilla al entrar a Contactos
En Plenitud, al entrar a la sección Contactos con una afiliación efectivamente cargada (cliente y afiliación presentes), el sistema SHALL limpiar `GRILLA_MODIF_AFI` y cargarla con `PROC_GET_LOG_MODIF_CONFIG`, con todas las filas de `LOG_MODIF_CONFIGS` de esa afiliación, sin filtro de fechas, ordenadas de la más reciente a la más antigua. La Fecha-Hora se muestra como `DD/MM/YYYY HH:mm`, el Usuario por su nombre y la Causa por la descripción de la categoría de `CAT_MENSAJE`.

#### Scenario: Hay modificaciones
- **WHEN** la afiliación tiene filas en `LOG_MODIF_CONFIGS` y el usuario entra a Contactos
- **THEN** `GRILLA_MODIF_AFI` muestra una fila por modificación con Fecha-Hora, Usuario, Causa (nombre de la categoría) y N° Pedido, la más reciente primero

#### Scenario: Sin modificaciones
- **WHEN** la afiliación no tiene filas en `LOG_MODIF_CONFIGS`
- **THEN** `GRILLA_MODIF_AFI` queda vacía y los mensajes del titular se cargan normalmente

#### Scenario: Sin afiliación cargada
- **WHEN** el usuario entra a Contactos sin una afiliación cargada
- **THEN** `GRILLA_MODIF_AFI` queda vacía y no se invoca `PROC_GET_LOG_MODIF_CONFIG`

#### Scenario: Cambio de afiliación
- **WHEN** el usuario carga otra afiliación y vuelve a entrar a Contactos
- **THEN** la grilla se limpia y muestra solo las modificaciones de la afiliación nueva

#### Scenario: Otro cliente entra a Contactos
- **WHEN** en una instalación sin `PRJ_PLENITUD` el usuario entra a Contactos
- **THEN** no se invoca `PROC_GET_LOG_MODIF_CONFIG`

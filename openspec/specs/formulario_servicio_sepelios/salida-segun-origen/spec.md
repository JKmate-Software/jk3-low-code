# salida-segun-origen Specification

## Purpose

Define a dónde vuelve el formulario de checklist de un servicio de sepelio al guardar o cancelar,
según desde qué pantalla se abrió, para no sacar al operador del circuito en el que estaba trabajando.

## Requirements

### Requirement: Salida por defecto al checklist del servicio
Sin el parámetro de URL `ORIGEN`, o con un valor distinto de `encuestasConfSerFut`, Guardar
(`GUARDAR_CLICK`) y Cancelar (`CANCELAR_CLICK`) de `abm/formulario_servicio_sepelios` SHALL navegar
a `/abm/funeraria_formularios_checklist`, como hasta ahora.

#### Scenario: Guardar desde el circuito de Funeraria
- **WHEN** el formulario se abrió desde `abm/funeraria_formularios_checklist` (sin `ORIGEN`) y el
  usuario guarda y acepta el aviso "Datos del formulario registrado, gracias."
- **THEN** el navegador va a `/abm/funeraria_formularios_checklist` en la misma pestaña

#### Scenario: Cancelar desde el circuito de Funeraria
- **WHEN** el formulario se abrió sin `ORIGEN` y el usuario presiona Cancelar
- **THEN** el navegador va a `/abm/funeraria_formularios_checklist` en la misma pestaña

### Requirement: Cierre de la pestaña cuando se abrió desde encuestas
Con `ORIGEN=encuestasConfSerFut` en la URL, Guardar (después del aviso de registro) y Cancelar SHALL
cerrar la pestaña, dejando al operador en `abm/encuestasConfSerFut`. Si el navegador no permite
cerrarla, SHALL navegar a `/abm/funeraria_formularios_checklist` como salida de respaldo.

#### Scenario: Guardar la encuesta abierta desde encuestas
- **WHEN** el formulario se abrió con `ORIGEN=encuestasConfSerFut` y el usuario guarda y acepta el
  aviso "Datos del formulario registrado, gracias."
- **THEN** la pestaña se cierra y las respuestas quedan guardadas en `HIST_FORM_TEMAS_ITEMS_TEMAS` para
  ese `COD_FORM_HIST_SERV_SEP`

#### Scenario: Cancelar la encuesta abierta desde encuestas
- **WHEN** el formulario se abrió con `ORIGEN=encuestasConfSerFut` y el usuario presiona Cancelar
- **THEN** la pestaña se cierra sin guardar respuestas

### Requirement: Encuesta existente sin respuestas en un servicio sin contrato
Al abrir una instancia existente (`COD_FORM_HIST_SERV_SEP` distinto de 0) que todavía no tiene
respuestas, `cargarDataAnt()` SHALL precargar las variables del servicio aunque
`Get_Contrato_Ser_Sep_Prenecesidad` no devuelva filas, sin errores de JS.

#### Scenario: Servicio sin contrato de prenecesidad
- **WHEN** se abre una instancia sin respuestas de un servicio sin filas en
  `SERVICIOS_SEPELIOS_CONTRATOS`
- **THEN** el formulario llama a `PROC_GET_VALORES_VARIABLE` con las variables del servicio y no hay
  `TypeError` en la consola

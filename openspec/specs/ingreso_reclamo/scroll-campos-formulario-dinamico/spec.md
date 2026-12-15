# scroll-campos-formulario-dinamico Specification

## Purpose

Garantiza que, al mostrarse los campos generados dinámicamente para una subcategoría de reclamo con
`MACRO_FORMULARIO`, el usuario en mobile vea automáticamente el inicio de esos campos sin tener que
scrollear manualmente para encontrarlos.

## Requirements

### Requirement: Scroll automático al mostrar campos dinámicos en mobile
En viewport mobile, cuando `mostrarOpcionesCatMensaje` muestra `#info_reclamos` con los campos
generados por `FRAMEFORMGEN_cargarItemsFormulario` para una subcategoría con `MACRO_FORMULARIO`
configurado, el sistema DEBE desplazar la vista suavemente hasta el inicio de `#info_reclamos` una
vez que los campos ya están insertados en el DOM.

#### Scenario: Subcategoría con formulario dinámico en mobile
- **WHEN** en viewport mobile el usuario selecciona una subcategoría de reclamo cuya categoría
  (`getDatosCatMensajeWeb`) tiene `MACRO_FORMULARIO` configurado, y `FRAMEFORMGEN_cargarItemsFormulario`
  termina de insertar los campos generados dentro de `#info_reclamos`
- **THEN** la vista se desplaza automáticamente (scroll suave) hasta el inicio de `#info_reclamos`,
  dejando visibles esos campos sin scroll manual del usuario

#### Scenario: Subcategoría con formulario dinámico en desktop no cambia
- **WHEN** en viewport desktop el usuario selecciona una subcategoría de reclamo con `MACRO_FORMULARIO`
  configurado y se muestran los campos generados
- **THEN** el comportamiento de scroll no cambia respecto al actual (sin desplazamiento automático)

#### Scenario: Subcategoría sin formulario dinámico no dispara scroll
- **WHEN** el usuario selecciona una subcategoría cuya categoría no tiene `MACRO_FORMULARIO`
  configurado (rama `ES_AYUDA`/texto de ayuda sin macro, o reclamo directo)
- **THEN** no se dispara ningún desplazamiento automático de scroll asociado a `#info_reclamos`

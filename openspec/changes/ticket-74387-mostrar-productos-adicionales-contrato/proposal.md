## Why

En `100841137-modificarcontratos`, al agregar un **plan/producto adicional individual** (ej.
"Cremación") a una persona que ya es adherente, el monto del contrato (`span#montocotizacion`) no
siempre queda actualizado, y el mensaje de confirmación no indica qué producto se agregó ni a
quién — se ve genérico e indistinguible de cualquier otra acción. Revisando
`100841137-FORM_SCRIPTS.js` se confirmó la causa concreta: `clickPlanAdicInd()` (el handler de los
checkboxes de `panelPlanesIndividuales`) omite la llamada a `sincronizarContrato()` que sí hacen
sus dos flujos hermanos (`agregarPlanAdicGrupal()` para planes adicionales grupales, y el guardado
de `GRILLABENEFICIARIOS` para adherentes) antes de recalcular el total con `servicioExpresiones()`
— por eso el recálculo puede correr contra datos temporales todavía no sincronizados. Además,
tanto el mensaje de `clickPlanAdicInd()` como el de `agregarPlanAdicGrupal()` son genéricos aunque
ambos ya tienen en scope los datos (descripción del plan, nombre del beneficiario) para armar un
mensaje específico.

## What Changes

- En `clickPlanAdicInd()` (checkboxes de `panelPlanesIndividuales`, alta/baja de plan adicional
  individual vía `ws_crm_agregar_plan_grupal_a_contrato` / `ws_crm_quitar_plan_grupal_a_contrato`):
  agregar la llamada a `sincronizarContrato(cod_config)` **antes** de `servicioExpresiones()`, igual
  que ya hacen `agregarPlanAdicGrupal()` y el guardado de beneficiario — para que
  `span#montocotizacion` refleje el monto correcto tras el alta o la baja.
- Propagar la descripción del plan (`PLAN_SERVICIOS_SOCIALES.DESCRIPCION`, ya disponible en
  `llenarGrillaPlanesAdicionalesPersonal()` vía `getPlanesIndividualesServSociales`) y el nombre del
  beneficiario (`NOMBRE_COMPLETO`, ya disponible en `datos[i]` desde `getDatosClientesCrmXConfig`)
  hasta `clickPlanAdicInd()`, para reemplazar los mensajes genéricos "Plan adicional agregado para
  el cliente" / "Plan adicional eliminado para el cliente" por uno que nombre el producto y el
  beneficiario (ej. "Se agregó el producto adicional \"Cremación\" para Juan Pérez").
- En `agregarPlanAdicGrupal()` (dropdown "Agregar Plan Grupal" de `panelPlanesGrupales`): usar el
  `NOMBRE_PLAN` que ya trae `datos` (`$("#opcionPlanGrupal"+index).data("plan")`) para reemplazar el
  mensaje genérico "Plan grupal asociado correctamente" por uno que nombre el plan agregado.
- No requiere llamada nueva a ningún webservice: toda la información para los mensajes ya está
  disponible en el cliente al momento del alta (confirma y cierra el punto 3 de la exploración
  `docs/explorations/74387-mostrar_productos_adicionales_contrato.md`).

## Capabilities

### New Capabilities
- `modificarcontratos/planes-adicionales-contrato`: comportamiento correcto al agregar o quitar un
  plan/producto adicional (individual o grupal) sobre un contrato con adherentes ya cargados —
  refresco del monto total y mensaje de confirmación que identifica el producto y, para el caso
  individual, el beneficiario.

### Modified Capabilities
(ninguna — no existe spec previo para este formulario en `openspec/specs/`)

## Impact

- **Código/formulario afectado**: `DESARROLLO/Forms/100841137-modificarcontratos/eventos/100841137-FORM_SCRIPTS.js`,
  funciones `clickPlanAdicInd()` (líneas ~782-824) y `agregarPlanAdicGrupal()` (líneas ~638-659); y
  `llenarGrillaPlanesAdicionalesPersonal()` (líneas ~721-776) para propagar la descripción del plan
  y el nombre del beneficiario hasta el `onclick` de cada checkbox (tanto en el render inicial como
  en la reasignación que hace `verificarPlanIndividual()`, línea ~705).
- **Tools MCP para el cambio estructural**: ninguna — es edición de lógica dentro de un evento de
  formulario ya existente (`FORM_SCRIPTS.js`), no se crean/modifican controles, columnas de grilla
  ni eventos nuevos.
- **Cambios de BD**: sin cambios de esquema para el alcance funcional de este change. No se
  agregan columnas ni tablas; se reutilizan `PLAN_SERVICIOS_SOCIALES.DESCRIPCION` y
  `GRILLABENEFICIARIOS`/`NOMBRE_COMPLETO`, ya expuestos por los webservices existentes
  (`getPlanesIndividualesServSociales`, `getDatosClientesCrmXConfig`).
  Aparte, el testing manual (tasks.md, 4.5) encontró un bug preexistente y no relacionado en
  `PROC_DELETE_ADIC_IND` (la baja de un plan adicional individual no persistía). Corregido y
  validado por Diego — script en
  `db-scripts/100841137-modificarcontratos/aplicados/20260827-fix-proc-delete-adic-ind.sql`,
  fuera del alcance funcional de este change.
- **Dependencias nuevas**: ninguna — no se agregan webservices/browsers/reportes nuevos a
  `dependencias/dependencias.json`.

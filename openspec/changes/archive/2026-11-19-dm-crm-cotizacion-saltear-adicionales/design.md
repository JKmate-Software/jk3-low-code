## Context

- `seleccionarPlan` (FORM_SCRIPTS de `crm_cotizacion_productos`, versión vigente en la BD:
  `COD_PROCESO_SISTEMA_EVENTO` 172896) solo tiene la rama `if (requisitos.CRMPLNADI[0].VALOR_BOOLEANO)`.
- `crm_cotizacion_adicionales` llega a paso3 con `guardarSesiones()`: `PROC_GET_DATOS_CONFIG_CRM` →
  `Sesion.guardar('planSeleccionado')` → `Sesion.guardar('grupoFamiliarDatos')` → `/abm/crm_paso3`. Tiene un
  comentario `MEJORAR ESTA LOGICA EN CONJUNTO CON EL PASO 3`.
- `crm_paso3` también lee otras variables de sesión (`responsableDePago`, `CRM_datos_personas_cotizadas`,
  `comentarioParaVendedor`), pero adicionales tampoco las carga, así que el camino nuevo queda igual que el actual.
- `requisitos.CRMPLNADI` ya está declarada como requisito en productos: no hace falta otra consulta para leerla.
- Las dos versiones (productos y adicionales) se guardaron el 2026-11-18: hay trabajo en curso sobre estos
  formularios.

## Goals / Non-Goals

**Goals:**
- Que con `CRMPLNADI` apagada el usuario llegue a paso3 con los mismos datos de sesión que si hubiera pasado por
  adicionales.

**Non-Goals:**
- Refactorizar `guardarSesiones()` de adicionales ni la carga de sesión de paso3.
- Cambiar el stepper (`crearStepperConfigurado`) de paso3 para ocultar el paso de adicionales.
- Cambiar el botón "Anterior" de paso3, que hoy vuelve a `crm_paso2`.

## Decisions

- **Replicar la lógica de `guardarSesiones()` en productos** (función nueva, por ejemplo
  `guardarSesionesPlanSeleccionado(cod_configuracion)`), en vez de compartirla. Alternativa descartada: una función
  externa o un refactor común con adicionales/paso3. Ensancha el alcance y toca dos formularios con cambios en
  curso. La duplicación queda anotada con un comentario que apunta a `guardarSesiones()` de adicionales.
- **Mismas claves y formatos que adicionales** (incluido `nacimiento` en `MM-DD-YYYY` y `cod_Plantilla` con esa
  capitalización), porque paso3 los lee así.
- **Navegar solo en el callback del último `Sesion.guardar`**, como adicionales, para no llegar a paso3 con la
  sesión a medio guardar.
- **Validar la respuesta**: si `PROC_GET_DATOS_CONFIG_CRM` devuelve vacío, `BSAlert` y no navegar (convención:
  chequear el array antes de indexar `[0]`; usar `BSAlert`, no `alert`).
- **Linkear `PROC_GET_DATOS_CONFIG_CRM`** (ya existe, DATASET_SQL, parámetro `COD_CONFIGURACION`) con
  `linkear_webservice_formulario`. No se crea un webservice nuevo.

## Risks / Trade-offs

- [La lógica duplicada puede divergir de adicionales] → comentario cruzado en el código. Si adicionales cambia la
  estructura de sesión, hay que actualizar ambos.
- [El stepper de paso3 sigue mostrando el paso de adicionales] → queda fuera de alcance. Se revisa en la
  verificación y, si molesta, va en un change aparte.
- [Productos tiene cambios guardados hoy por otra persona] → al tomar el formulario, editar sobre el `.js` montado
  vigente y releer en frío contra la versión de la BD.

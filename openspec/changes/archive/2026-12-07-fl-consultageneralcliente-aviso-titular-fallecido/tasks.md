# Tasks

## 1. Formulario y base al día con la central

- [x] 1.1 Traer `abm/consultageneralcliente` (1002011519) de la central con `jkmate-form-checkout` (estado actual en la central: SOLICITUD APROBADA, sin tomar). Verificar que el `FORM_SCRIPTS.js` montado contiene `MANTENCION_LIBERADA` en `cargarContratosClientes()` (cambio del change `dm-consultageneralcliente-mantencion-liberada`).
- [x] 1.2 Pedirle al desarrollador que aplique en PLENITEST las migraciones centrales 75 y 82 (las dos de `consultageneralcliente`) desde la GUI de ClienteFlutterMigraciones ("Aplicar a esta base"); el agente no las aplica. Verificar con `RDB$PROCEDURE_PARAMETERS` que `PROC_CONTRATOS_CLIENTES_PAR` devuelve `FECHA_FALLECIMIENTO`, `MANTENCION_LIBERADA` y `FECHA_LIBERACION`.

## 2. Control del aviso

- [x] 2.1 `crear_control` HTMLBOX (`COD_TIPO_CONTROL` 29) con ID `AVISO_TITULAR_FALLECIDO`, padre `CONTROL_FORM_10020273` ("Propuesta, Parcelas"), `RESPONSIVE` `col-md-12`, `TEXTO` vacío. Antes, confirmar en la BD (incluidos inactivos) que no exista un control con ese ID.
- [x] 2.2 Renumerar con `modificar_control` el `ORDEN` de los hijos de `CONTROL_FORM_10020273` para que quede `AVISO_TITULAR_FALLECIDO` = 1, `GRILLAHOJA2` = 2 y los demás detrás en su orden actual.
- [x] 2.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificación en frío: buscar `AVISO_TITULAR_FALLECIDO` en `form.json` (padre, `ORDEN`, `RESPONSIVE`) y en `form.html` (nodo antes de `GRILLAHOJA2`).

## 3. Lógica del aviso en FORM_SCRIPTS

- [x] 3.1 En `eventos/1002011519-FORM_SCRIPTS.js` agregar `mostrarAvisoTitularFallecido(resultados)` y `ocultarAvisoTitularFallecido()` según design.md: filtrar `TIPO_CARACTER` === 'Titular' (exacto: dominio `T_CARACTER_TITULAR`; 'Co-Titular' no cuenta) con `FECHA_FALLECIMIENTO` no nula, agrupar por `PROPUESTA` sin repetir, una línea "La propuesta [PROPUESTA] tiene el titular fallecido ([FECHA])" con fecha `DD/MM/YYYY`, dentro de `<div class="alert alert-danger">`; sin filas, vaciar y ocultar el control. Solo jQuery, plantilla con `.replace()`, sin estilos en línea.
- [x] 3.2 En `cargarContratosClientes()` llamar a `mostrarAvisoTitularFallecido(resultados)` antes del `forEach` que formatea `FECHA_FALLECIMIENTO`; en su `callbackError` reemplazar `alert(error)` por `BSAlert(error)` y llamar a `ocultarAvisoTitularFallecido()`. En `limpiarGrillas()` llamar a `ocultarAvisoTitularFallecido()`. Escribir el archivo completo y releerlo en frío contra el original (sin perder código, incluido lo de mantención liberada).
- [x] 3.3 `compilar_y_previsualizar` (`exitoso: true`) y verificar en `form.html` que las dos funciones nuevas y sus llamadas están en el JS compilado.

## 4. Testing

- [x] 4.1 Cargar el fixture `db-scripts/consultageneralcliente/datos-prueba/titular-fallecido-con-beneficiarios.sql` en DESARROLLO (descartable, fuera del flujo de `pendientes/`; el inverso está en su encabezado).
- [x] 4.2 Testing automatizado (Playwright): ampliar `playwright/specs/consultageneralcliente.spec.js` con los escenarios del spec: cliente 6627231 → aviso "La propuesta 14922 tiene el titular fallecido (06/07/2026)"; cliente 6637573 → aviso con 2 líneas (propuestas 14935 y 14936) y sin las 11 donde es beneficiario; cliente 7438411 (beneficiario) → aviso con la propuesta 14936; cliente 4792238 → aviso no visible; búsqueda 6627231 y luego 4792238 → el aviso desaparece. Correr con `npm test -- -g "consultageneralcliente"` y que pasen todos, incluidos los dos tests existentes de la columna Fallecimiento.
- [x] 4.3 Testing con Claude in Chrome: antes de fijar los selectores del spec, recorrer los mismos casos en la instancia PLENITEST y confirmar el texto exacto de `PROPUESTA` que muestra el aviso (el SP lo devuelve como el número de propuesta, ej. `14935`).
- [x] 4.4 Verificación manual: el desarrollador confirma con captura que el aviso se ve arriba de la grilla, en rojo y a todo el ancho del panel "Propuesta, Parcelas", sin romper el layout.

## Workflow follow-up

- Revertir el fixture de 4.1 si no se quiere dejar el dato en PLENITEST (inverso en su encabezado).
- Enviar el formulario a la central con `jkmate-form-checkout` al archivar.
- Instalación en Tepic: ver design.md - Migration Plan (`PROC_CONTRATOS_CLIENTES_PAR` en la versión de la migración 82, no la del script 20260908).

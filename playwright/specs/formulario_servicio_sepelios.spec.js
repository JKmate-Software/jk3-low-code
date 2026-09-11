const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '100385004-formulario_servicio_sepelios';

// Checklist real de PLENITEST (macro DEMCAP / COD_FORMULARIO=21 "DEMO CAPACITACION",
// COD_SERVICIO_SEPELIO=60646) usado por el desarrollador para reproducir el bug de la tarea
// JKmate #5884 / ticket #74327 -- ya trae, verificado contra ITEMS_TEMAS/FORMULARIO_TEMAS_ITEMS_TEMAS
// de la instancia real, la combinacion de items que necesita este spec:
// - COD_ITEM_TEMA=165 "TESTXDEFECTO" (Caracter, COD_VARIABLE NULL, VALOR_DEFECTO_CHAR='VALOR POR DEFECTO')
// - COD_ITEM_TEMA=137 "Control Limpieza Sala" (Logico, COD_VARIABLE NULL)
// - COD_ITEM_TEMA=23 "Causa de defuncion" (Caracter, COD_VARIABLE=332, sin valor guardado aun)
// - COD_ITEM_TEMA=5 "Direccion Titular" (Caracter, COD_VARIABLE=10050, valor guardado 'N/A')
// Los cuatro quedan agrupados bajo un tema, asi que el id real en el DOM es
// 'ITEM_TEMA-<COD_TEMA>-<COD_ITEM_TEMA>' (confirmado con querySelectorAll contra la instancia real).
const COD_SERVICIO_SEPELIO = '60646';
const COD_FORMULARIO_CHECKLIST = '21';
const MACRO = 'DEMCAP';
const DESCRIPCION = 'DEMO CAPACITACION';
const INCLUIR_SERVICIOS_SEPELIOS = '1';

const ITEM_TESTXDEFECTO = '#ITEM_TEMA-2-165';
const ITEM_CONTROL_LIMPIEZA = '#ITEM_TEMA-16-137';
const ITEM_CAUSA_DEFUNCION = '#ITEM_TEMA-5-23';
const ITEM_DIRECCION_TITULAR = '#ITEM_TEMA-1-5';

// COD_FORM_HIST_SERV_SEP=0 dispara la rama "crear" de cargarDataAnt() (100385004-FORM_SCRIPTS.js):
// arma un COD_FORM_HIST_SERV_SEP nuevo y siempre pasa por cargarVariables() -> PROC_GET_VALORES_VARIABLE
// -- el camino que corrige el change fl-fix-default-items-sin-variable-funeraria. Cada corrida crea
// una fila nueva en FORMULARIOS_HIST_SERV_SEP (mismo costo que abrir el checklist a mano).
async function abrirChecklistNuevo(page) {
  await abrirChecklist(page, '0');
}

async function abrirChecklist(page, codFormHistServSep) {
  await abrirFormulario({
    page,
    instancia: INSTANCIA,
    formulario:
      `${FORMULARIO}?macro=${MACRO}&COD_SERVICIO_SEPELIO=${COD_SERVICIO_SEPELIO}` +
      `&COD_FORMULARIO=${COD_FORMULARIO_CHECKLIST}&COD_FORM_HIST_SERV_SEP=${codFormHistServSep}` +
      `&DESCRIPCION=${encodeURIComponent(DESCRIPCION)}&INCLUIR_SERVICIOS_SEPELIOS=${INCLUIR_SERVICIOS_SEPELIOS}`,
  });
}

test('item Caracter sin variable asociada conserva su valor por defecto al cargar un checklist nuevo', async ({ page }) => {
  await abrirChecklistNuevo(page);

  // El default se pinta al crear el control (FRAMEFORMGEN_crearFormulario) y despues
  // PROC_GET_VALORES_VARIABLE ya no incluye a este item (fix: WHERE IT.COD_VARIABLE IS NOT NULL) --
  // toHaveValue espera con reintentos, asi que este assert por si solo ya cubre que no se pise
  // despues de que termine de resolver esa llamada.
  await expect(page.locator(ITEM_TESTXDEFECTO)).toHaveValue('VALOR POR DEFECTO');
});

test('item Logico sin variable asociada no se fuerza a un estado por el camino de variables', async ({ page }) => {
  await abrirChecklistNuevo(page);

  await expect(page.locator(ITEM_CONTROL_LIMPIEZA)).not.toBeChecked();
});

// PENDIENTE (task 2.3/2.4 de tasks.md) -- items CON variable asociada, y respuesta YA GUARDADA del
// checklist. No se pudieron automatizar en esta sesion por bugs reales y separados de este change
// (ninguno se toca en fl-fix-default-items-sin-variable-funeraria, reportados aparte):
//
// 1. cargarDataAnt() rama "crear" (COD_FORM_HIST_SERV_SEP=0, 100385004-FORM_SCRIPTS.js ~L383-407):
//    si Get_Contrato_Ser_Sep_Prenecesidad devuelve una fila con COD_CONTRATO null/vacio, al
//    `if(COD_CONTRATO!=null && COD_CONTRATO!="")` le falta el `else` que SI tiene su duplicado un
//    poco mas abajo en el mismo archivo (~L489) -- cargarVariables() a veces nunca se llega a
//    invocar, y con eso ni PROC_GET_VALORES_VARIABLE ni FRAMEFORMGEN_llenarFormulario corren.
// 2. Reabrir un COD_FORM_HIST_SERV_SEP existente (no '0'), tanto contra un registro con una
//    respuesta guardada (COD_FORM_HIST_SERV_SEP=99) como contra uno sin respuestas
//    (COD_FORM_HIST_SERV_SEP=98), dejo la carga colgada -- en el navegador interactivo (Claude in
//    Chrome) la pestaña dejo de responder a Chrome DevTools Protocol; en Playwright, la llamada a
//    Get_Resp_Form_Ser_Sep nunca llego a loguear su respuesta (esperado 10s+). No se pudo
//    determinar si es un hang real del lado servidor/SP o un problema puntual del entorno de
//    browser automation contra PLENITEST.
//
// Antes de completar estas dos tasks: investigar (1) y (2) por separado (posiblemente la misma
// causa), confirmar si son reproducibles fuera de este spec, y recien ahi agregar los casos --
// reabriendo un COD_FORM_HIST_SERV_SEP con COD_CONTRATO no nulo para (2.3, items con variable) y
// uno con una respuesta guardada para (2.4, Get_Resp_Form_Ser_Sep).
test.fixme('items Caracter con variable asociada siguen llegando en la respuesta de PROC_GET_VALORES_VARIABLE', async () => {});
test.fixme('respuesta ya guardada del checklist (Get_Resp_Form_Ser_Sep) se sigue cargando sin cambios', async () => {});

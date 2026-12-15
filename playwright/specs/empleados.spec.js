const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '100924739-empleados';

// COD_EMPLEADO de un empleado real ya existente en la instancia PLENITEST -- completar antes de
// correr este spec (ver nota de abrirEmpleadoExistente debajo sobre por que no se pudo confirmar
// un valor real desde este checkout).
const COD_EMPLEADO_TEST = 'COMPLETAR_COD_EMPLEADO';

// CONTROL_FORM_11258238 (name=CONTROLAR_HORARIO) confirmado contra form.html compilado del
// change fl-campo-controlar-horario-empleados.
const CHECK_CONTROLAR_HORARIO = '#CONTROL_FORM_11258238';

// TODO: confirmar el id real del boton que guarda el formulario completo de Empleados contra una
// instancia real antes de correr este spec. CONTROL_FORM_10039596 ("Guardar") que aparece en
// form.html NO es ese boton -- su evento (eventos/100924739-10039596-CONTROL_FORM_10039596_CLICK.js)
// guarda unicamente la sub-seccion "Aptitud" (Insertar_Certificado_Salud), no el empleado.
const BTN_GUARDAR_EMPLEADO = '#TODO_BOTON_GUARDAR_EMPLEADO';

// NOTA (abrir un empleado existente): a diferencia de los demas specs de este repo (formularios de
// "consulta" con buscador propio, o con el registro sembrado por sesion/querystring puntual ya
// usado en el formulario), Empleados es un ABM clasico (`<FORM id="form-abm">`, hidden
// `abm-clave`) y no hay en este repo ningun ejemplo de como el listado/busqueda generico del
// framework carga un registro existente en ese tipo de ABM -- tampoco hay
// `playwright/local/PLENITEST.json` montado en este checkout para explorarlo en vivo.
//
// La pista mas fuerte encontrada: el evento de "Guardar" de Aptitud de este mismo formulario lee
// `RequestJKMT.Query.get("clave")` como COD_EMPLEADO, lo que sugiere que un registro existente se
// abre navegando a `${baseUrl}/abm/empleados?clave=<COD_EMPLEADO>`. Es una hipotesis, no un hecho
// confirmado. Antes de correr este spec, validar contra una instancia real que esa URL efectivamente
// carga el empleado (LEGAJO/NOMBRE pintados en el formulario).
async function abrirEmpleadoExistente(page, codEmpleado) {
  const { baseUrl } = loadConfig(INSTANCIA);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await page.goto(`${baseUrl}/abm/empleados?clave=${codEmpleado}`, { waitUntil: 'networkidle' });
}

test.describe('Empleados - check "Controlar Horario"', () => {
  test('aparece tildado por default al abrir un empleado existente', async ({ page }) => {
    await abrirEmpleadoExistente(page, COD_EMPLEADO_TEST);
    await expect(page.locator(CHECK_CONTROLAR_HORARIO)).toBeChecked();
  });

  test('destildarlo y guardar persiste el nuevo estado al reabrir el registro', async ({ page }) => {
    await abrirEmpleadoExistente(page, COD_EMPLEADO_TEST);
    await expect(page.locator(CHECK_CONTROLAR_HORARIO)).toBeChecked();

    await page.locator(CHECK_CONTROLAR_HORARIO).uncheck();
    await page.locator(BTN_GUARDAR_EMPLEADO).click();

    await abrirEmpleadoExistente(page, COD_EMPLEADO_TEST);
    await expect(page.locator(CHECK_CONTROLAR_HORARIO)).not.toBeChecked();
  });
});

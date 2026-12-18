const { test, expect } = require('@playwright/test');
const { abrirFormulario, entornoActivo } = require('../helpers/login');

const FORMULARIO = '1118515015-funeraria_datos_generales';

// Cualquier servicio existente sirve: el estado (terminado o no) y el precompilador se simulan en
// cada test. Si el entorno no tiene este servicio, el test se omite con motivo.
const COD_SERVICIO_SEPELIO = '20772';

const WS_GRABACION = [
  'UPD_DATOS_GENERALES_SERV_SEP',
  'PROC_INS_ENTID_PRES_X_SERV',
  'PROC_DEL_ENTID_PRES_X_SERV',
];

const SELECTS = ['ddlTipSer', 'ddlVendedor', 'ddlSuc'];

// existePrecompilador() solo llama a _PRECOMPILADORES.indexOf(index) (api/apiJKMT.js): se reemplaza
// para simular la instalación sin depender de otro entorno.
async function forzarPrecompiladores(page, lista) {
  await page.addInitScript((valores) => {
    const proxy = new Proxy([], {
      get(target, prop, receiver) {
        if (prop === 'indexOf') {
          return (needle) => (valores.includes(needle) ? 0 : -1);
        }
        return Reflect.get(target, prop, receiver);
      },
    });
    Object.defineProperty(window, '_PRECOMPILADORES', {
      value: proxy,
      writable: false,
      configurable: false,
    });
  }, lista);
}

// Abre el servicio con los precompiladores y la fecha de finalización indicados. Los webservices de
// grabación se cortan siempre: el test nunca escribe en la base. Devuelve los que se intentaron.
async function abrirServicio(page, { precompiladores, fechaFinalizo = null }) {
  const grabaciones = [];
  let sinDatos = false;

  await forzarPrecompiladores(page, precompiladores);
  await page.route('**/webservice/wsmetodo**', async (route) => {
    const cuerpo = route.request().postData() || '';
    const grabacion = WS_GRABACION.find((ws) => cuerpo.includes(`_nombreMetodo_=${ws}`));
    if (grabacion) {
      grabaciones.push(grabacion);
      await route.abort();
      return;
    }
    if (!cuerpo.includes('_nombreMetodo_=Get_Serv_Sep_Fecha')) {
      await route.continue();
      return;
    }
    const respuesta = await route.fetch();
    const datos = await respuesta.json();
    const filas = (datos.resultado && datos.resultado.Table) || [];
    sinDatos = filas.length === 0;
    filas.forEach((fila) => {
      fila.FECHA_HORA_FINALIZO = fechaFinalizo;
    });
    await route.fulfill({ response: respuesta, json: datos });
  });

  // FORM_ONLOAD lee el servicio de la sesión del servidor, no del querystring. La primera apertura
  // garantiza la sesión iniciada; recién después se siembra el servicio.
  await abrirFormulario({ page, formulario: FORMULARIO });
  await page.request.post(`${entornoActivo().baseUrl}/sesiones/guardarSesion`, {
    form: { index: 'PCOD_SERVICIO_SEPELIO', data: COD_SERVICIO_SEPELIO, _external_: '0' },
  });
  await page.reload({ waitUntil: 'networkidle' });

  test.skip(sinDatos, `El entorno no tiene el servicio ${COD_SERVICIO_SEPELIO}`);
  await expect(page.locator('#nroregis')).toHaveValue(COD_SERVICIO_SEPELIO);
  await expect(page.locator('#FECHA_HORA_FINALIZO')).toHaveValue(
    fechaFinalizo ? /\d{2}\/\d{2}\/\d{4}/ : 'Sin fecha'
  );
  return grabaciones;
}

async function esperarEditable(page) {
  for (const id of SELECTS) {
    await expect(page.locator(`#${id}_JKBTNCARET`)).toBeEnabled();
    await expect(page.locator(`#${id}_JKBTNCLEAN`)).toBeEnabled();
  }
  await expect(page.locator('#obsservsep')).toBeEditable();
  await expect(page.locator('#BTN_CONTINUAR')).toBeEnabled();
  await expect(page.locator('#plus')).toBeVisible();
  await expect(page.locator('#minus')).toBeVisible();
}

// El input `#<ID>_JKSEARCH` de un select ajax con valor siempre está disabled, con o sin bloqueo: la
// señal real son los botones de abrir (CARET) y limpiar (CLEAN).
test.describe('funeraria_datos_generales - bloqueo de Tipo de Servicio en PRJ_PLENITUD', () => {
  test('con PRJ_PLENITUD queda bloqueado y muestra el valor cargado', async ({ page }) => {
    await abrirServicio(page, { precompiladores: ['PRJ_PLENITUD'] });

    await expect(page.locator('#ddlTipSer_JKBTNCARET')).toBeDisabled();
    await expect(page.locator('#ddlTipSer_JKBTNCLEAN')).toBeDisabled();
    await expect(page.locator('#ddlTipSer_JKSEARCH')).not.toHaveValue('');
    await expect(page.locator('#ddlVendedor_JKBTNCARET')).toBeEnabled();
  });
});

test.describe('funeraria_datos_generales - bloqueo por servicio terminado en PRJ_FUTURO', () => {
  test('terminado con PRJ_FUTURO: solo lectura y sin grabaciones', async ({ page }) => {
    const grabaciones = await abrirServicio(page, {
      precompiladores: ['PRJ_FUTURO'],
      fechaFinalizo: '2026-12-06T11:36:00',
    });

    for (const id of SELECTS) {
      await expect(page.locator(`#${id}_JKBTNCARET`)).toBeDisabled();
      await expect(page.locator(`#${id}_JKBTNCLEAN`)).toBeDisabled();
    }
    await expect(page.locator('#ddlTipSer_JKSEARCH')).not.toHaveValue('');
    await expect(page.locator('#obsservsep')).not.toBeEditable();
    await expect(page.locator('#BTN_CONTINUAR')).toBeDisabled();
    await expect(page.locator('#BTN_CONSULTA_SERV')).toBeEnabled();
    await expect(page.locator('#plus')).toBeHidden();
    await expect(page.locator('#minus')).toBeHidden();
    await expect(page.locator('#GRILLA_ENTIDAD_PREST')).toBeVisible();

    // Segunda barrera: aunque se llame a las funciones, avisan y no graban.
    await page.evaluate(() => {
      window.avisos = [];
      window.BSAlert = (mensaje) => window.avisos.push(mensaje);
      guardarContinuar();
      agregarEntidadPrest();
      eliminarEntidadPres();
      insertarEntidadPres();
    });
    const avisos = await page.evaluate(() => window.avisos);
    expect(avisos).toHaveLength(4);
    expect(avisos.every((aviso) => aviso.includes('terminado'))).toBe(true);
    expect(grabaciones).toEqual([]);
  });

  test('no terminado con PRJ_FUTURO: editable', async ({ page }) => {
    await abrirServicio(page, { precompiladores: ['PRJ_FUTURO'] });
    await esperarEditable(page);
  });

  test('terminado sin PRJ_FUTURO: editable', async ({ page }) => {
    await abrirServicio(page, { precompiladores: [], fechaFinalizo: '2026-12-06T11:36:00' });
    await esperarEditable(page);
  });
});

// Spec puntual (escape hatch, design D5) para fl-pesificar-articulos-sepelio-uf (task 7.3).
//
// El flujo real a smoke-testear es "facturar una cobertura": boton #FACTURAR (evento
// FACTURAR_CLICK.js) -> facturar() (FORM_SCRIPTS.js) -> si los totales de Cobertura y Articulos
// coinciden -> generarComprobante() -> webservice crearFacturaCoberturaFormFactSepelio (o variante
// ...ART/...Futuro segun precompilador) -> PROC_CREAR_FACT_DE_COBERTURA, que ahora invoca
// PROC_RECOTIZAR_ART_COBERTURA antes de validar/facturar (design.md Decision 5).
//
// El onload de este formulario encadena ~8 webservices de solo lectura (Get_Serv_Sep_Fecha,
// Get_Condicion_Venta, Get_Coberturas, getServicioSepelioXCodServicio, getClienteXCod,
// getPerfilFactXUsuario, getPerfilXCodImputFormFactServSep, getTotalServFormFactServSepelio,
// validarPermisosEfectivosProceso) antes de poder clickear FACTURAR -- mockear ese encadenado
// completo de forma consistente (mismos totales en ambos lados de la comparacion
// SUM(NETO)===total_servicio que hace facturar()) es mas fragil que dejarlo pegar contra un
// registro real de DESARROLLO con una sola cobertura pendiente (asi los totales cuadran por
// construccion, sin tener que replicar a mano el calculo de getTotalServFormFactServSepelio).
// Por eso este spec usa un COD_SERVICIO_SEPELIO real y solo mockea las llamadas que MUTAN datos o
// abren un reporte real (nunca se ejecutan contra DESARROLLO en una corrida de smoke):
// Actualizar_Domicilio_Cliente, PROC_GET_COND_VENTA_X_CODIGO (fuerza la rama no-Contado, mas
// simple), crearFacturaCoberturaFormFactSepelio(/ART/Futuro), Actualizar_Ser_Sep_Fact y
// PROC_GET_FORMATO_COMPROBANTE (evita que imprimirCob() abra un reporte Stimulsoft real).
//
// A nivel SMOKE: solo se verifica que aparezca el dialogo de exito ("El Nro de comprobante
// generado fue...") sin error de consola ni 5xx -- NUNCA se verifica aca que el monto facturado
// o la moneda/cotizacion persistida por PROC_RECOTIZAR_ART_COBERTURA sean correctos (eso sigue
// siendo verificacion manual, ver tasks.md 8.2).
//
// Riesgo residual (no verificado en vivo, ver tasks.md 7.3): si getTotalServFormFactServSepelio
// calcula el total del servicio incluyendo algo mas alla de la suma de coberturas facturables
// (ej. articulos "agregados a entidad" fuera de cobertura), el chequeo de totales de facturar()
// podria no coincidir para este registro puntual y el test fallaria con el BSAlert "Los valores
// de Cobertura y Articulos deben coincidir para poder facturar" en vez del de exito -- en ese
// caso, elegir otro COD_SERVICIO_SEPELIO con la misma consulta de abajo.

const { test, expect } = require('@playwright/test');
const { abrirFormulario, entornoActivo } = require('../helpers/login');
const { observarErrores } = require('../helpers/smoke');

const FORMULARIO = '1000110353-facturacion_serv_sepelio';

// COD_SERVICIO_SEPELIO real de DESARROLLO: una sola cobertura facturable y sin comprobante
// (NO_FACTURABLE=0, NRO_COMPROBANTE IS NULL), cliente con domicilio ya cargado (requisito de
// facturar(), ver generarComprobante()). Elegido con:
//   SELECT FIRST 5 S.COD_SERVICIO_SEPELIO, S.COD_CLIENTE, C.COD_DOMICILIO,
//     (SELECT COUNT(*) FROM SERVICIO_SEPELIO_ENTIDADES E
//        INNER JOIN COBERTURA COB ON COB.COD_COBERTURA = E.COD_COBERTURA
//        WHERE E.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO) AS CANT_COB,
//     (SELECT COUNT(*) FROM SERVICIO_SEPELIO_ENTIDADES E
//        INNER JOIN COBERTURA COB ON COB.COD_COBERTURA = E.COD_COBERTURA
//        WHERE E.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO AND COALESCE(COB.NO_FACTURABLE,0)=0
//          AND E.NRO_COMPROBANTE IS NULL) AS CANT_FACTURABLE_PEND
//   FROM SERVICIO_SEPELIO S INNER JOIN CLIENTES C ON C.COD_CLIENTE = S.COD_CLIENTE
//   WHERE C.COD_DOMICILIO IS NOT NULL
//     AND EXISTS (SELECT 1 FROM SERVICIO_SEPELIO_ENTIDADES E2
//        INNER JOIN COBERTURA COB2 ON COB2.COD_COBERTURA = E2.COD_COBERTURA
//        WHERE E2.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO AND COALESCE(COB2.NO_FACTURABLE,0)=0
//          AND E2.NRO_COMPROBANTE IS NULL)
//   ORDER BY S.COD_SERVICIO_SEPELIO DESC
// (CANT_COB=1, CANT_FACTURABLE_PEND=1 para este registro).
const COD_SERVICIO_SEPELIO = '60649';

function respuestaDataset(filas) {
  return {
    status: 200,
    contentType: 'application/json',
    body: JSON.stringify({ resultado: { Table: filas }, codError: 0, error: '', tipo: 'dataset' }),
  };
}

async function sembrarSesion(page, baseUrl, index, valor) {
  await page.request.post(`${baseUrl}/sesiones/guardarSesion`, {
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    data: `index=${index}&data=${encodeURIComponent(typeof valor === 'string' ? valor : JSON.stringify(valor))}&_external_=0`,
  });
}

async function abrirFacturacionServSepelio(page) {
  const { baseUrl } = entornoActivo();
  // FORM_ONLOAD.js resuelve el servicio con WebserviceJKMT.Sesion.obtener("PCOD_SERVICIO_SEPELIO", ...)
  // cuando no llega COD_SERVICIO_SEPELIO_ENTRA por querystring.
  await sembrarSesion(page, baseUrl, 'PCOD_SERVICIO_SEPELIO', COD_SERVICIO_SEPELIO);
  await abrirFormulario({ page, formulario: FORMULARIO });
}

test('Facturar cobertura responde sin error de consola ni 5xx (smoke)', async ({ page }) => {
  const { erroresConsola, respuestas500 } = observarErrores(page);

  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';
    const esMetodo = (nombre) => postData.includes(`_nombreMetodo_=${nombre}`);

    if (esMetodo('Actualizar_Domicilio_Cliente')) {
      await route.fulfill(respuestaDataset([{ RESULTADO: 0 }]));
      return;
    }
    if (esMetodo('PROC_GET_COND_VENTA_X_CODIGO')) {
      // Fuerza la rama no-Contado de facturar(): va directo a generarComprobante(), sin el modal
      // de movimiento de fondos (otro flujo de UI, fuera del alcance de este smoke puntual).
      await route.fulfill(respuestaDataset([{ MODALIDAD_PAGO: 'Cuenta Corriente' }]));
      return;
    }
    if (
      esMetodo('crearFacturaCoberturaFormFactSepelio') ||
      esMetodo('crearFacturaCoberturaFormFactSepelioART') ||
      esMetodo('crearFacturaCoberturaFormFactSepelioFuturo')
    ) {
      await route.fulfill(
        respuestaDataset([{ NRO_COMPROBANTE_FAC: 'SMOKE-0000-00000000', MENSAJE_ERROR: '' }])
      );
      return;
    }
    if (esMetodo('Actualizar_Ser_Sep_Fact')) {
      await route.fulfill(respuestaDataset([{ RESULTADO: 0 }]));
      return;
    }
    if (esMetodo('PROC_GET_FORMATO_COMPROBANTE')) {
      // RESULTADO=0 corta temprano en imprimirCob() con un BSAlert propio, sin abrir un reporte
      // Stimulsoft real.
      await route.fulfill(
        respuestaDataset([{ RESULTADO: '0', MENSAJE_ERROR: 'smoke: reporte no generado' }])
      );
      return;
    }
    await route.continue();
  });

  await abrirFacturacionServSepelio(page);

  // Seleccionar la primera (unica) fila de la grilla COBERTURAS -- dispara
  // COBERTURAS_SELECCIONFILA.js, que habilita #FACTURAR.
  await page.locator('#COBERTURAS table.dataTable tbody tr').first().click();

  await page.locator('#FACTURAR').click();

  const alerta = page.locator('#bsmsg-alert');
  await expect(alerta).toBeVisible({ timeout: 15000 });
  await expect(alerta.locator('.bsmsg-mensaje')).toContainText('El Nro de comprobante generado fue');

  expect(respuestas500).toEqual([]);
  expect(erroresConsola).toEqual([]);
});

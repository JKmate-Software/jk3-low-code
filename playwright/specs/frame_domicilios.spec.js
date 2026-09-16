const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '1111111486-clientes';

// El ABM identifica modo Consulta con estado=1 (confirmado contra la URL real que arma la app al
// abrir un cliente existente) -- mismo patron que proveedores.spec.js.
async function abrirClienteEnConsulta(page, codCliente, codDomicilioEsperado) {
  const config = loadConfig(INSTANCIA);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  // cargarDomicilioExistente (FORM_ONLOADRECORD) dispara Get_Domicilio_Completo para el
  // domicilio personal apenas carga el registro, sin esperar a que se abra la solapa.
  const esperaDomicilio = page.waitForResponse((res) => {
    const body = res.request().postData() || '';
    return body.includes('Get_Domicilio_Completo') && body.includes(String(codDomicilioEsperado));
  });

  await page.goto(
    `${config.baseUrl}/abm/clientes?estado=1&clave=${codCliente}` +
      `&_external_=&browser-sel=${codCliente}`,
    { waitUntil: 'networkidle' },
  );
  await esperaDomicilio;

  await page.locator('#TAB_tpDatosAdicionales').click();
}

test.describe('frame_domicilios - armado de direccion (tk 5997)', () => {
  // Cliente real de DESARROLLO (relevado via query_database antes de escribir este spec: COD_CLIENTE
  // 40971, COD_DOMICILIO personal 39588 -- DOMICILIOS.COD_CALLE=1073746969 vinculado a CALLES.NOMBRE=
  // "COMISARIA", pero DOMICILIOS.CALLE (texto libre) en NULL). Caso real y de solo lectura, no hace
  // falta un cliente de prueba dedicado para este test.
  //
  // NOTA: el frame se embebe dos veces en abm/clientes (Personal + Laboral) y el HTML compilado
  // termina con dos elementos #FDomicilio_calle duplicados (uno por instancia) -- el selector con
  // el contenedor #FRAME_DOMI_PERSONAL como ancestro es necesario para apuntar al correcto.
  const COD_CLIENTE = 40971;
  const COD_DOMICILIO_PERSONAL = 39588;
  const NOMBRE_CALLE_ESPERADO = 'COMISARIA';

  test('campo Calle muestra el nombre de calle vinculado cuando CALLE (texto libre) esta vacio', async ({ page }) => {
    await abrirClienteEnConsulta(page, COD_CLIENTE, COD_DOMICILIO_PERSONAL);

    const campoCalle = page.locator('#FRAME_DOMI_PERSONAL #FDomicilio_calle');
    await expect(campoCalle).toHaveValue(NOMBRE_CALLE_ESPERADO);
  });

  // Causa 2: FDOMICILIO_armardireccion (rama "else", Argentina/Arevalo) recalcula el preview de
  // "Direccion" en el cliente cada vez que cambia un campo (altura, barrio, etc.) -- es puramente
  // de pantalla, `grabarDomicilioExistente` nunca envia `FDomicilio_txtdireccion` al webservice
  // (el DIRECCION real lo arma el SP del lado del servidor, eso es la Causa 3, ya validada aparte).
  // Por eso este test no guarda nada: solo dispara cambios de campo y lee el preview -- no hay
  // riesgo de persistir un valor sobre el cliente real 40971.
  test('preview de Direccion no duplica el valor original al recalcularse varias veces sin recargar', async ({ page }) => {
    // Edicion (estado=3) para que los campos esten habilitados -- en Consulta (estado=1) el frame
    // completo queda con disabled="disabled".
    const config = loadConfig(INSTANCIA);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
    const esperaDomicilio = page.waitForResponse((res) => {
      const body = res.request().postData() || '';
      return body.includes('Get_Domicilio_Completo') && body.includes(String(COD_DOMICILIO_PERSONAL));
    });
    await page.goto(
      `${config.baseUrl}/abm/clientes?estado=3&clave=${COD_CLIENTE}` +
        `&_external_=&browser-sel=${COD_CLIENTE}`,
      { waitUntil: 'networkidle' },
    );
    await esperaDomicilio;
    await page.locator('#TAB_tpDatosAdicionales').click();

    const txtDireccion = page.locator('#FRAME_DOMI_PERSONAL #FDomicilio_txtdireccion');
    const txtAltura = page.locator('#FRAME_DOMI_PERSONAL #FDomicilio_txtAltExc');

    // DIRECCION persistida en DOMICILIOS al momento de escribir este spec (relevada via
    // query_database): "SIN DATOS S/N". Con el bug original, cualquier recalculo del preview
    // reconcatenaba sobre este valor cargado una sola vez al abrir el registro -- con el fix, el
    // preview nunca lo vuelve a referenciar.
    const DIRECCION_ORIGINAL_PERSISTIDA = 'SIN DATOS S/N';

    const alturaOriginal = await txtAltura.inputValue();

    // El guard FDomicilio_contadorCargaDomicilio arranca en 10 en cada carga de registro (task
    // 1.3) y se decrementa en cada llamada a FDOMICILIO_armardireccion disparada por los
    // JKSelectInstances.selectItem(...) que corren durante la carga -- para asegurar que el guard
    // ya esta agotado y el cambio de verdad ejecuta el armado, se dispara de sobra (12 cambios).
    for (let i = 1; i <= 12; i++) {
      await txtAltura.fill(String(1000 + i));
      await txtAltura.dispatchEvent('change');
    }

    const direccionFinal = await txtDireccion.inputValue();
    expect(direccionFinal).not.toContain(DIRECCION_ORIGINAL_PERSISTIDA);
    expect(direccionFinal).toContain(NOMBRE_CALLE_ESPERADO);
    expect(direccionFinal).toContain('1012');

    // Restaurar el campo a su valor original -- no se guarda nada (no se clickea Guardar), asi que
    // ademas de esto no hace falta ninguna otra reversion: el POST real de Actualizar_Domicilio_Web
    // nunca se disparo durante el test.
    await txtAltura.fill(alturaOriginal);
    await txtAltura.dispatchEvent('change');
  });
});

// TODO (tk 5997 / rg-corregir-calle-vacia-domicilio-duplicado, task 5.3): agregar el caso de
// alta/modificacion con calle vacia y barrio asignado verificando que DIRECCION (persistida)
// incluye barrio/localidad/provincia. La Causa 3 (el dato en si) ya esta validada directamente a
// nivel SP (ver db-scripts/frame_domicilios/aplicados/), pero verificarla por UI implica un save
// real -- a diferencia de 5.2 (Causa 2, solo de pantalla), este caso si persiste datos, asi que
// sigue haciendo falta un cliente/domicilio de prueba dedicado (no el cliente real 40971, que
// ademas tiene la calle resuelta -- no calle vacia -- asi que no ejercitaria la rama corregida del
// SP de todos modos).

$("#lblTitulo").html("Cotizaciones");

var busquedaTimer;
var cotizaciones;
// Numero de la ultima carga de cotizaciones disparada: las respuestas de cargas anteriores se descartan
let ultimaCargaCotizaciones = 0;

$("#selVendedores").parent().hide();

function cargarFiltros() {
    $("#FILTRARCOTIZACION").append(`<option value='todos'>Todos</option>`);
    $("#FILTRARCOTIZACION").append(`<option value='vigente'>Vigente</option>`);
    $("#FILTRARCOTIZACION").append(`<option value='expirado'>Expirado</option>`);
    $("#FILTRARCOTIZACION").append(`<option value='rechazado'>Rechazado</option>`);
}

function cargarResumenPrecios() {
    $("#divResumenPrecios").html(`
        <div>
            <label style="font-size: 20px">Comisiones potenciales:</label><span style="color: var(--empresa-bg-color); font-size: 20px"> ${formatearMonto(89500)}</span>
        </div>
        <div>
            <label style="font-size: 20px">Ventas potenciales:</label><span style="color: var(--empresa-bg-color); font-size: 20px"> ${formatearMonto(422189)}</span>
        </div>`
    );
}

function obtenerColorPorFecha(fechaStr) {
    const fechaBase = moment(fechaStr, 'YYYY-MM-DD');
    const fechaLimite = fechaBase.clone().add(30, 'days');
    const hoy = moment();

    if (fechaLimite.isBefore(hoy, 'day')) {
        return 'gray';
    }

    const diferenciaDias = fechaLimite.diff(hoy, 'days');
    if (diferenciaDias <= 5) {
        return 'red';
    }

    return 'green';
}

function cargarVendedores() {
    if (_usuario.COD_VENDEDOR_POR_DEFECTO != "" && _usuario.COD_VENDEDOR_POR_DEFECTO != null) {
        WebserviceJKMT.Ejecutar("PROC_GET_EQUIPOS_VEND_X_JEFE", {
            COD_VENDEDOR: _usuario.COD_VENDEDOR_POR_DEFECTO
        }, function (resultados) {
            if (resultados.length > 0) {
                JKSelectInstances["selVendedores"].filtros = {
                    COD_JEFE_EQUIPO: _usuario.COD_VENDEDOR_POR_DEFECTO
                };
                //$("#selVendedores").parent().show();
            } else {
                JKSelectInstances["selVendedores"].filtros = {};
            }

            JKSelectInstances["selVendedores"].selectItem(_usuario.COD_VENDEDOR_POR_DEFECTO, "TODOS");
            //cargarCotizaciones();
        }, function (error) {
            BSAlert(error);
        }, true);
    }
}

function cargarCotizaciones() {

    // NO MODIFICAR SIN CONSULTAR A JONNATHAN GUTIERREZ
    // FUNCION DE LISTAR DEBE SOPORTAR COTIZACION DE PRECONTRATOS Y DE SERVICIOS SOCIALES

    // 2026-11-17 - DM: carga asincronica con #spinner; solo se pinta la respuesta de la ultima carga
    ultimaCargaCotizaciones++;
    let numeroCarga = ultimaCargaCotizaciones;

    let codVendedor = $("#selVendedores").val();

    let filtro = $("#BUSCARCOTIZACION").val();
    let estado = $("#FILTRARCOTIZACION").val();

    let plantillaCotizacion = `                    
    <div class="contenedor-agenda-det col-12">
        <div class="row p-4">
            <div class="col-md-3 mb-3 mb-md-0">
                <div class="d-flex align-items-start gap-2">
                    <span class="status-bullet status-[COLOR] mt-1 flex-shrink-0"></span>
                    <div>
                        <div class="pl-1">[CLIENTE]</div>
                        <div class="pb-3 pl-1">[TELEFONO]</div>
                        <div><span class="pl-1" style="color: var(--empresa-bg-color);">Venta:</span> [MONTO_VENTA]</div>
                        <div><span class="pl-1" style="color: var(--empresa-bg-color);">Comision:</span> [MONTO_COMISION]</div>                        
                    </div>
                </div>                    
            </div>
            <div class="col-md-4 mb-3 mb-md-0">
                <h5 class="mb-0 validacion-[COLOR] pb-3 pl-3">[PLAN_MOV]</h5>
                <div><span class="pl-3" style="color: var(--empresa-bg-color);">N° Cotización:&nbsp;</span> [NRO_COTIZACION]</div>
                <div><span class="pl-3" style="color: var(--empresa-bg-color);">N° Pre contrato:&nbsp;</span>[NRO_PRE_CONTRATO]</div>
            </div>
            <div class="col-md-3 mb-3 mb-md-0 mt-auto">
                <div><span class="pl-3" style="color: var(--empresa-bg-color);">Vendedor:&nbsp;</span> [VENDEDOR]</div>
                <div class="pt-md-3"><span class="pl-3" style="color: var(--empresa-bg-color);">Expira:&nbsp;</span> [FECHA_VENCIMIENTO]</div>
            </div>
            <div class="col-md-2 text-center my-auto" style="[HIDE]">
                <button type='button' class='btn btn-secondary' onclick="cerrarVenta([COD_COTIZACION_MOV], [COD_CONTRATO])">[TEXTO_BOTON]</button>
            </div>            
        </div>
    </div>
    `;

    let plantillaCotizacionSS = `                    
    <div class="contenedor-agenda-det col-12">
        <div class="row p-4">
            <div class="col-md-3 mb-3 mb-md-0">
                <div class="d-flex align-items-start gap-2">
                    <span class="status-bullet status-[COLOR] mt-1 flex-shrink-0"></span>
                    <div>
                        <div class="pl-1">[CLIENTE]</div>
                        <div class="pb-3 pl-1">Tlf. [TELEFONO]</div>
                        <div><span class="pl-1" style="color: var(--empresa-bg-color);">Venta:&nbsp;</span> [MONTO_VENTA]</div>
                        <div><span class="pl-1" style="color: var(--empresa-bg-color);">Comision:&nbsp;</span> [MONTO_COMISION]</div>                        
                    </div>
                </div>                    
            </div>
            <div class="col-md-4 mb-3 mb-md-0">
                <h5 class="mb-0 validacion-[COLOR] pb-3 pl-3">[PLAN_MOV]</h5>
                <div class="">&nbsp;</div>
                <div class="">&nbsp;</div>
                <div><span class="pl-3" style="color: var(--empresa-bg-color);">N° Cotización:&nbsp;</span> [COD_CONTRATO]</div>
            </div>
            <div class="col-md-3 mb-3 mb-md-0 mt-auto">
                <div><span class="pl-3" style="color: var(--empresa-bg-color);">Vendedor:&nbsp;</span> [VENDEDOR]</div>
                <div class="pt-md-3"><span class="pl-3" style="color: var(--empresa-bg-color);">Expira:&nbsp;</span> [FECHA_VENCIMIENTO]</div>
            </div>
            <div class="col-md-2 text-center my-auto" style="[HIDE]">
                <button type='button' class='btn btn-secondary' onclick="cerrarVentaSS([COD_CONTRATO])">Cerrar Venta</button>
            </div>            
        </div>
    </div>
    `;

    $("#contenedor-agenda").html("");
    $("#spinner").show();

    WebserviceJKMT.Ejecutar("PROC_GET_COTIZACIONES_VEND_CRM", {
        COD_VENDEDOR: codVendedor,
        /*ESTADO: estado, */
        FILTRO: (filtro != "" ? filtro : undefined)
    }, function (resultados) {
        // Respuesta de una carga anterior: se descarta
        if (numeroCarga != ultimaCargaCotizaciones)
            return;

        let shtml = "";
        cotizaciones = [];
        if (resultados.length > 0) {
            cotizaciones = resultados;
            for (let idx in resultados) {

                cotizaciones[resultados[idx].COD_COTIZACION_MOV] = resultados[idx];
                let htmlCotizacion = plantillaCotizacion;

                let fechaLimite = moment(resultados[idx].FECHA_CREACION, "YYYY-MM-DD").add(1, 'month').format("DD/MM/YYYY");

                let color = obtenerColorPorFecha(resultados[idx].FECHA_CREACION);
                let textoBoton;

                // 2026-11-19 - DM: solo 'ss' usa la tarjeta de servicios sociales; 'producto' y 'pre contrato'
                // van a la de pre contrato, cuyo cerrarVenta() crea el precontrato si no existe
                // if (resultados[idx].TIPO_COTIZACION == 'pre contrato') {
                if (resultados[idx].TIPO_COTIZACION != 'ss') {

                    if (resultados[idx].COD_CONTRATO != "" && resultados[idx].COD_CONTRATO != null)
                        textoBoton = "Continuar venta";
                    else
                        textoBoton = "Cerrar venta";

                    htmlCotizacion = htmlCotizacion.replaceAll("[PLAN_MOV]", resultados[idx].PLAN_MOV)
                        .replaceAll("[VENDEDOR]", (resultados[idx].VENDEDOR || ""))
                        .replaceAll("[CLIENTE]", (resultados[idx].PROSPECTO || ""))
                        .replaceAll("[TELEFONO]", (resultados[idx].TELEFONO || ""))
                        .replaceAll("[NRO_COTIZACION]", (resultados[idx].COD_COTIZACION_MOV ?? ""))
                        .replaceAll("[NRO_PRE_CONTRATO]", (resultados[idx].COD_CONTRATO ?? ""))
                        .replaceAll("[COD_CONTRATO]", resultados[idx].COD_CONTRATO)
                        .replaceAll("[COD_PROSPECTO]", resultados[idx].COD_PROSPECTO)
                        .replaceAll("[MONTO_VENTA]", formatearMonto(resultados[idx].TOTAL))
                        .replaceAll("[MONTO_COMISION]", formatearMonto(1456))
                        .replaceAll("[FECHA_VENCIMIENTO]", fechaLimite)
                        .replaceAll("[COLOR]", color)
                        .replaceAll("[TEXTO_BOTON]", textoBoton)
                        .replaceAll("[HIDE]", (color == "gray" ? 'display: none;' : ''))
                        .replaceAll("[COD_COTIZACION_MOV]", resultados[idx].COD_COTIZACION_MOV);
                    shtml = shtml + htmlCotizacion;

                } else {
                    if (resultados[idx].COD_CONTRATO != "" && resultados[idx].COD_CONTRATO != null)
                        textoBoton = "Continuar venta";
                    else
                        textoBoton = "Cerrar venta";

                    htmlCotizacion = plantillaCotizacionSS.replaceAll("[PLAN_MOV]", resultados[idx].PLAN_MOV)
                        .replaceAll("[VENDEDOR]", (resultados[idx].VENDEDOR || ""))
                        .replaceAll("[CLIENTE]", (resultados[idx].PROSPECTO || ""))
                        .replaceAll("[TELEFONO]", (resultados[idx].TELEFONO || ""))
                        .replaceAll("[COD_CONTRATO]", resultados[idx].COD_CONTRATO)
                        .replaceAll("[COD_PROSPECTO]", resultados[idx].COD_PROSPECTO)
                        .replaceAll("[MONTO_VENTA]", formatearMonto(resultados[idx].TOTAL))
                        .replaceAll("[MONTO_COMISION]", formatearMonto(0))
                        .replaceAll("[FECHA_VENCIMIENTO]", fechaLimite)
                        .replaceAll("[COLOR]", color)
                        .replaceAll("[TEXTO_BOTON]", textoBoton)
                        .replaceAll("[HIDE]", (color == "gray" ? 'display: none;' : ''))
                        .replaceAll("[COD_COTIZACION_MOV]", resultados[idx].COD_COTIZACION_MOV);
                    shtml = shtml + htmlCotizacion;
                }

            }


        } else {
            shtml = "<br /><br /><p>No tiene cotizaciones pendientes</>";
        }

        $("#contenedor-agenda").html(shtml);
        $("#spinner").hide();

    }, function (error) {
        // Error de una carga anterior: se descarta
        if (numeroCarga != ultimaCargaCotizaciones)
            return;

        $("#spinner").hide();
        BSAlert(error);
    }, true);

}

var busquedaTimer;


// 2026-11-17 - DM: comentado porque duplica el evento de control BUSCARCOTIZACION (keyup, 300 ms),
// que es el que dispara la busqueda.
// $("#BUSCARCOTIZACION").on("keyup", function(){
//
//     clearTimeout(busquedaTimer);
//
//
//     busquedaTimer = setTimeout(function(){
//
//         cargarCotizaciones();
//
//     },500);
//
//
// });



$("#FILTRARCOTIZACION").on("change", function(){

    cargarCotizaciones();

});


function cerrarVenta(COD_COTIZACION_MOV, COD_PRE_CONTRATO) {
    if (COD_COTIZACION_MOV == null && COD_PRE_CONTRATO != null) {
        let cotiz = cotizaciones.filter(el => el.COD_CONTRATO == COD_PRE_CONTRATO);

        let codProspecto = cotiz[0].COD_PROSPECTO;
        if (codProspecto != null)
            location.href = `/abm/crm_carga_titular?cod_prospecto=${codProspecto}&cod_pre_contrato=${COD_PRE_CONTRATO}`;
        else
            location.href = `/abm/crm_carga_titular?cod_pre_contrato=${COD_PRE_CONTRATO}`;

        return;
    }

    cotizacion = cotizaciones[COD_COTIZACION_MOV];
    codProspecto = cotizacion.COD_PROSPECTO;
    codContrato = cotizacion.COD_CONTRATO;

    if (codContrato == "" || codContrato == "null" || codContrato == null) {
        WebserviceJKMT.Ejecutar("ws_crm_crear_precontrato_2",
            {
                //@PCOD_PRE_CONTRATO,
                COD_PLAN_MOV: cotizacion.COD_PLAN_MOV,
                CANT_BENEFICIARIOS: 1,
                COD_CONDICION_VENTA: cotizacion.COD_CONDICION_VENTA,
                // 2026-11-19 - DM: el precontrato va al vendedor duenio de la cotizacion (si la base no
                // devuelve COD_VENDEDOR_COTIZACION, al del usuario, como antes)
                //COD_VENDEDOR: _usuario.COD_VENDEDOR_POR_DEFECTO,
                COD_VENDEDOR: (cotizacion.COD_VENDEDOR_COTIZACION || _usuario.COD_VENDEDOR_POR_DEFECTO),
                //DESCRIPCION: cotizacion.PLAN_MOV_DESCRIPCION,
                OBSERVACIONES: "",
                ANTICIPO: cotizacion.ANTICIPO,
                VALOR_CUOTA: cotizacion.MONTO_CUOTA,
                TASA_INTERES: cotizacion.INTERES_CUOTA,
                TIPO_INTERES: cotizacion.TIPO_INTERES,
                TIEMPO_INTERES: cotizacion.TIEMPO_INTERES_CUOTA,
                CANT_CUOTAS: cotizacion.CANT_MESES,
                //FECHA_PRIMER_CUOTA: cotizacion.FECHA_PRIMER_PAGO,
                //PCOD_PLAN_VENTA_MODELO: cotizacion.COD_CONDICION_VENTA,
                //@FECHA_PROMESA_PAGO: cotizacion.COD_CONDICION_VENTA,
                DESCUENTO_LISTA: 0,
                //@PCOD_SUCURSAL,
                //@PCOD_CAT_CLIENTE_DESCUENTO,
                TOTAL: cotizacion.TOTAL,
                DESCUENTO_MONTO: cotizacion.DESCUENTO,
                RECONOCIMIENTO: cotizacion.RECONOCIMIENTO
            },
            function (resultados) {
                if (resultados.length > 0) {
                    codContrato = resultados[0].COD_CONTRATO;
                } else {
                    BSAlert("No se puede crear el precontrato");
                }
            },
            function (error) {
                BSAlert("No se puede crear  el precontrato: " + error);
            }, false
        );
    }

    if (codContrato != "" && codContrato != "null" && codContrato != null) {
        WebserviceJKMT.Ejecutar("PROC_SET_CODPRECONT_COTIZ",
            {
                COD_COTIZACION_MOV: COD_COTIZACION_MOV,
                COD_CONTRATO: codContrato
            },
            function (resultados) { },
            function (error) {
                alert(error);
            }, false
        );
        location.href = `/abm/crm_carga_titular?cod_prospecto=${codProspecto}&cod_pre_contrato=${codContrato}`;
    }

}

function cerrarVentaSS(codConfig) {
    location.href = '/abm/crm_cotizacion_adicionales?cod_configuracion=' + codConfig;
}

// 2026-11-25 - DM: seccion "Prospecciones" (tarea #6941, change dm-crm-cotizaciones-prospecciones-csv).
// Descarga en CSV las prospecciones del vendedor del usuario y, si es jefe de equipo, las de su equipo.

// Columnas del CSV, en el orden que devuelve PROC_LIST_PROSPECCIONES_VEND
let columnasCsvProspecciones = [
    "COD_PROSPECTACION_MOVIL", "FECHA_HORA", "FECHA_HORA_AGENDA", "CATEGORIA_MENSAJE",
    "RESULTADO_RECLAMO", "MENSAJE", "NRO_DOCUMENTO", "NOMBRE_PROSPECTO", "EMAIL",
    "FECHA_NACIMIENTO", "EDAD", "DOMICILIO", "TELEFONO", "TELEFONO_MOVIL",
    "COD_PROSPECTO", "COD_CLIENTE", "COD_VENDEDOR", "NOMBRE_VENDEDOR",
    "CATEGORIA_VENDEDOR", "EQUIPO_VENDEDOR", "GERENCIA_VENTA", "SUCURSAL"
];

// Indicador de plegado del panel: alterna la flecha nativa segun el estado
function prepararPanelProspecciones() {
    $("#PANEL_PROSPECCIONES").on("shown.bs.collapse hidden.bs.collapse", function () {
        actualizarIndicadorProspecciones();
    });

    // La seccion arranca desplegada
    if (!$("#PANEL_PROSPECCIONES").hasClass("show"))
        $("#PANEL_PROSPECCIONES").collapse("show");

    actualizarIndicadorProspecciones();
}

function actualizarIndicadorProspecciones() {
    let abierto = $("#PANEL_PROSPECCIONES").hasClass("show");
    let botonEncabezado = $("#PANEL_PROSPECCIONES-HEADER button");

    botonEncabezado.toggleClass("collapsed", !abierto).attr("aria-expanded", abierto ? "true" : "false");
    botonEncabezado.find("i.fas").toggleClass("fa-caret-down", abierto).toggleClass("fa-caret-right", !abierto);
}

// Las fechas son INPUT DATE (input type="date" nativo): su valor siempre es YYYY-MM-DD
function inicializarFechasProspecciones() {
    $("#FECHA_DESDE_PROSP").val(moment().subtract(1, "month").format("YYYY-MM-DD"));
    $("#FECHA_HASTA_PROSP").val(moment().format("YYYY-MM-DD"));
}

function descargarProspecciones() {
    let codVendedor = _usuario.COD_VENDEDOR_POR_DEFECTO;
    let textoDesde = $("#FECHA_DESDE_PROSP").val();
    let textoHasta = $("#FECHA_HASTA_PROSP").val();
    let fechaDesde = moment(textoDesde, "YYYY-MM-DD", true);
    let fechaHasta = moment(textoHasta, "YYYY-MM-DD", true);

    if (codVendedor == "" || codVendedor == null) {
        BSAlert("El usuario no tiene vendedor asignado");
        return;
    }

    if (!textoDesde || !textoHasta || !fechaDesde.isValid() || !fechaHasta.isValid()) {
        BSAlert("Complete la fecha desde y la fecha hasta");
        return;
    }

    if (fechaDesde.isAfter(fechaHasta, "day")) {
        BSAlert("La fecha desde no puede ser posterior a la fecha hasta");
        return;
    }

    let parametrosProspecciones = {
        P_COD_VENDEDOR: codVendedor,
        P_FECHA_DESDE: fechaDesde.format("YYYY-MM-DD"),
        P_FECHA_HASTA: fechaHasta.format("YYYY-MM-DD")
    };

    $("#spinner").show();

    WebserviceJKMT.Ejecutar("PROC_LIST_PROSPECCIONES_VEND", parametrosProspecciones, function (resultados) {
        $("#spinner").hide();

        if (resultados == null || resultados.length == 0) {
            BSAlert("No hay prospecciones en el período");
            return;
        }

        let nombreArchivo = "Prospecciones_" + fechaDesde.format("YYYYMMDD") + "-"
            + fechaHasta.format("YYYYMMDD") + ".csv";

        bajarArchivoCsv(armarCsvProspecciones(resultados), nombreArchivo);
    }, function (error) {
        $("#spinner").hide();
        BSAlert(error);
    }, true);
}

// Valor de una celda: fechas DD/MM/YYYY (con hora en las de fecha y hora), nulos como vacio
function valorCsvProspeccion(columna, valor) {
    if (valor === null || valor === undefined)
        return "";

    if (columna == "FECHA_HORA" || columna == "FECHA_HORA_AGENDA")
        return moment(valor).isValid() ? moment(valor).format("DD/MM/YYYY HH:mm") : "";

    if (columna == "FECHA_NACIMIENTO")
        return moment(valor).isValid() ? moment(valor).format("DD/MM/YYYY") : "";

    return String(valor);
}

// Encierra el valor entre comillas y duplica las comillas internas
function campoCsv(texto) {
    return '"' + String(texto).replace(/"/g, '""') + '"';
}

// Arma el CSV con separador ";" y BOM UTF-8 (Excel en espanol). No modifica "filas".
function armarCsvProspecciones(filas) {
    let lineas = [columnasCsvProspecciones.map(campoCsv).join(";")];

    filas.forEach(function (fila) {
        lineas.push(columnasCsvProspecciones.map(function (columna) {
            return campoCsv(valorCsvProspeccion(columna, fila[columna]));
        }).join(";"));
    });

    // BOM UTF-8 (0xFEFF) armado por codigo: el texto del evento se guarda en ISO-8859-1
    return String.fromCharCode(0xFEFF) + lineas.join("\r\n") + "\r\n";
}

function bajarArchivoCsv(contenido, nombreArchivo) {
    let archivo = new Blob([contenido], { type: "text/csv;charset=utf-8;" });
    let url = URL.createObjectURL(archivo);
    let enlace = $("<a>").attr({ href: url, download: nombreArchivo }).hide().appendTo("body");

    enlace.get(0).click();
    enlace.remove();

    setTimeout(function () {
        URL.revokeObjectURL(url);
    }, 1000);
}
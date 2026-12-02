// var cod_cat_iva ;  
var Talonario_SinJS;
var ComprobantesTalonarios;
var _nroComprobanteEmisionFactura;
var TipoCompUrl;
var Es_Articulo_Fraccion = false;
var codEmpresa;
var Cod_Usuario = _cod_usuario;
var cod_Reclamo;
var cod_Servicio;
var urlRetorno; // URL del formulario anterior, se carga solo cuando el servicio vino por URL
var movFondo = {};
hayNuevoPres = 0;

if (!existePrecompilador("PRJ_MEXICO")) {
    $("#selFormaPago").parent().hide();
    $("#selFacturaMx").parent().hide();
}

$("input .numerico").keyup(function () {
    $(this).val($(this).val());
});

$("input .numerico").keypress(function () {
    validaNumericos(event);
});

function CargarDatosSistemaActual() {
    TipoCompUrl = TipoCompUrl || RequestJKMT.Query.get("TipoCompUrl");
    cod_Reclamo = RequestJKMT.Query.get("cod_reclamo");
    cod_Servicio = RequestJKMT.Query.get("cod_servicio");
    Session("nomostrar", 1)
    AgregarBotonToggleTab();
    $('.container').css("max-width", "95%");
    $("#TAB_CONTAINER").hide();

    if (existePrecompilador("PRJ_FUTURO")){
        $("#CONTROL_FORM_1117412035").hide();
        // En PRJ_FUTURO el documento es Cédula/RUC en vez de Nro. Documento
        $("#TXTNRO_DOCU").siblings("label").text("Nro. Cédula / RUC");
    }

    if (TipoCompUrl) {
        CargarDatosProcesos();
    } else
        MostrarTipoCompModal();
    AgregarArticulo();
    if (cod_Reclamo) {
        const dtTicket = CallWebService("PROC_GET_INFO_TICKET_PORTAL", { P_COD_RECLAMO: cod_Reclamo });
        if (dtTicket?.length > 0) {
            let cliente = dtTicket[0].COD_CLIENTE_TICKET;
            if (cliente) {
                cargarClientePorCodigo(cliente);
            }
        }
    }
    if (cod_Servicio) {
        cargarServicioPorCodigo(cod_Servicio);
        urlRetorno = document.referrer;
    }
}

// Precarga un servicio por código (via URL, ?cod_servicio=...), reproduciendo
// exactamente lo que pasa cuando se selecciona un servicio desde el buscador
// (buscarServicio -> asignarServicio), sin pasar por búsqueda de cliente.
function cargarServicioPorCodigo(codigoServicio) {
    const dsServicio = CallWebService("PROC_GET_CONSULTA_SERV", { COND_CODIGO: codigoServicio });
    if (dsServicio?.length > 0) {
        asignarServicio(dsServicio[0]);
    }
}

function cargarClientePorCodigo(codigoCliente) {
    const dscliente = CallWebService("PROC_GET_CLIENTES_X_CODIGO", { COD_CLIENTE_ENTRADA: codigoCliente });
    if (dscliente?.length > 0) {
        $("#txtCodigoCliente").val(dscliente[0].COD_CLIENTE);
        $("#TXTCLIENTE").val(dscliente[0].NOMBRE);
        $("#TXTNRO_DOCU").val(dscliente[0].NRO_DOCUMENTO);
        $("#TXTEMAIL").val(dscliente[0].EMAIL);
        cargarCategoriaIvaCliente();
    }
}

function cargarMovFondosModelos() {
    WebserviceJKMT.Ejecutar("getMovFondosModelos", {},
        function (resultados) {
            $("#selMovFondoModelo").append("<option value='0' selected>Seleccione una opcion</option>");
            for (let i in resultados) {
                var options = '<option value="' + resultados[i].COD_MOVIMIENTO_FONDO_MODELO + '">' + resultados[i].DESCRIPCION + '</option>';
            }
            $("#selMovFondoModelo").append(options);
        },
        function (error) {
            alert(error)
        }, true
    );

}

function AgregarBotonToggleTab() {
    let ids = [
        "tabDatosTalonario",
        "tadDatosGral .CONTROL_CONTAINER",
        "tabDetalleComprobante"
    ];

    ids.forEach(id => {
        let panelSelector = `#${id}`;
        let cardHeader = $(panelSelector).find('.card-header');

        // Añadir el ícono de toggle dinámicamente
        cardHeader.append('<i class="fas fa-chevron-down toggle-icon" style="float: right; cursor: pointer;"></i>');

        // Añadir el evento de click para hacer el toggle
        cardHeader.on('click', function () {
            let icon = $(this).find('.toggle-icon');
            let panelBody = $(this).siblings(); // Contenido del panel (después del header)

            // Toggle del panel con animación
            panelBody.slideToggle(300); // Duración de 300ms

            // Cambiar el ícono dinámicamente
            if (icon.hasClass('fa-chevron-down')) {
                icon.removeClass('fa-chevron-down').addClass('fa-chevron-up');
            } else {
                icon.removeClass('fa-chevron-up').addClass('fa-chevron-down');
            }
        });
    });
    $('#CONTROL_FORM_112661571')
        .removeClass('btn-primary')
        .addClass('btn btn-outline-primary');
    $('#CONTROL_FORM_112661568')
        .removeClass('btn-primary')
        .addClass('btn btn-outline-primary');

}

function buscarEmpresaPrincipal() {
    codEmpresa = -1;
    WebserviceJKMT.Ejecutar('getEmpresaPrincipal',
        {
            COD_USUARIO_ENTRA: _usuario.COD_USUARIO_CAJA
        },
        function (resultados) {
            if (resultados.length > 0) {
                codEmpresa = resultados[0].COD_EMPRESA
            } else {
                codEmpresaPrincipal = _usuario.COD_EMPRESA;
            }
        },
        function (error) {
            BSAlert(error);
        }, false);
    return codEmpresa;
}

function CargarDatosProcesos() {
    ValidarTipoComprobante();
    Talonario_SinJS = new ucTalonario_SinJS();
    ComprobantesTalonarios = new ucComprobantesTalonarios();
    Talonario_SinJS.DespuesDeSeleccionarTipoDeComprobante = "DespuesDeSeleccionarTipoDeComprobante";
    $("#ucFechaEmision").val(moment().format("DD/MM/YYYY"));
    $("#ML_LOTE").prop("disabled", true);

    CargarGral();
    AgregarClasesFormatoNumerico();
}

function AgregarClasesFormatoNumerico() {
    // Agregar clase jk_Moneda a campos de totales principales con símbolo de moneda
    $("#display-subtotal, #display-descuento, #display-recargo, #display-total").addClass("jk_Moneda");
    $("#IMPORTE_TOTAL").addClass("jk_Moneda");

    // Agregar clase jk_Numero a campos de desglose (sin símbolo de moneda)
    $("#detalle-neto, #detalle-nogravado, #detalle-exento, #detalle-iva, #detalle-impuesto, #detalle-total").addClass("jk_Numero");
    $("#detalle-desc-neto, #detalle-desc-nogravado, #detalle-desc-exento, #detalle-desc-iva, #detalle-desc-impuesto, #detalle-desc-total").addClass("jk_Numero");
    $("#detalle-recargo-neto, #detalle-recargo-nogravado, #detalle-recargo-exento, #detalle-recargo-iva, #detalle-recargo-impuesto, #detalle-recargo-total").addClass("jk_Numero");
    $("#detalle-final-neto, #detalle-final-nogravado, #detalle-final-exento, #detalle-final-iva, #detalle-final-impuesto, #detalle-final-total").addClass("jk_Numero");
}

function DespuesDeSeleccionarTipoDeComprobante() {
    if ($('#DDListTiposComprobantes').val()) {
        mostrarPanel("tabDatosTalonario");
        mostrarPanel("tabDetalleComprobante");
        if (!$("#tadDatosGral .CONTROL_CONTAINER ").is(":visible"))
            $("#tadDatosGral .card-header").click();
    }

}

function MostrarTipoCompModal() {
    datos = { K_MODULO: _modulo };

    let ds = CallWebService("PROC_GET_TIPOS_COMPRO_MODULOS", datos);
    if (ds.length == 1) {
        let select = document.getElementById('ddtipoComp');
        let option = document.createElement("option");
        option.value = ds[0].TIPO_COMPROBANTE;
        option.text = ds[0].DESCRIPCION;
        select.appendChild(option);
    } else {
        CargarDdl('ddtipoComp', 'TIPO_COMPROBANTE', 'DESCRIPCION', ds);
    }

    if (RequestJKMT.Query.get("modalidad") == "nota_de_credito") {
        $("#ddtipoComp").val("Nota de crédito");
        $("#CONTROL_FORM_111121541").click();
        return;
    }

    $('#modaltipocomp').modal({
        backdrop: 'static',
        keyboard: false
    });
}

function ValidarTipoComprobante() {

    switch (TipoCompUrl) {
        case 'Factura':
            $(".ddlDepositoIngeso").hide();
            $(".Chk_dialogolote").hide();
            Cod_Usuario = _usuario.COD_USUARIO_CAJA;
        case "TIPO_COMPROBANTE":
            break;
        case "Ajuste de stock":
            break;
        case "Armado":
            break;
        case "Aviso de vencimiento":
            break;
        case "Cotización":
            break;
        case "Cobro":
            break;
        case "Depósito":
            break;
        case "Egreso de stock":
            $(".ddlDepositoIngeso").hide();
            $(".ddlCondVenta").hide();
            $(".ddlVendedor").hide();
            $(".ddlCampania").hide();
            $(".ddlComercializa").hide();
            $(".cliente").hide();
            $('#COD_COBERTURA').hide();
            Cod_Usuario = _cod_usuario;
            if (existePrecompilador("PRJ_AMSA") && existePrecompilador("PRJ_PARAGUAY")) {
                $("#Chk_dialogolote").prop("checked", true);
                $(".lblPrecio label").html("Precio de Compra");
            }

            break;
        case "Liquidación Haberes":
            break;
        case "Remito Presentación Fac.":
            break;
        case "Remito Pres. Rechazada":
            break;
        case "Ingreso de stock":
            $(".ddlDepositoEgreso").hide();
            $(".ddlCondVenta").hide();
            $(".ddlVendedor").hide();
            $(".ddlCampania").hide();
            $('#COD_COBERTURA').hide();
            $(".ddlComercializa").hide();
            $(".Chk_dialogolote").hide();
            $("#Chk_dialogolote").prop("checked", false);
            $(".cliente").hide();
            Cod_Usuario = _cod_usuario;
            break;
        case "Interno":
            break;
        case "Listado de cobranza":
            break;
        case "Movimientos varios":
            break;
        case "Nota de crédito":
            break;
        case "Nota de débito":
            break;
        case "Nota de devolución":
            break;
        case "Orden de compra":
            break;
        case "Otros":
            break;
        case "Pago":
            break;
        case "Plan de venta":
            break;
        case "Amortizaciones":
            break;
        case "Baja Amortizaciones":
            break;
        case "Anulación Plan de venta":
            break;
        case "Remito":
            break;
        case "Rendición":
            break;
        case "Solicitud de cotización":
            break;
        case "Transferencia":
            $(".ddlCondVenta").hide();
            $(".ddlVendedor").hide();
            $(".ddlCampania").hide();
            $('#COD_COBERTURA').hide();
            $(".ddlComercializa").hide();
            $(".cliente").hide();
            Cod_Usuario = _cod_usuario
            if (existePrecompilador("PRJ_AMSA") || existePrecompilador("PRJ_PARAGUAY") || existePrecompilador("PRJ_MEXICO"))
                $("#Chk_dialogolote").prop("checked", true);
            break;
        case "Rechazo de cheque":
            break;
        case "Acreditación de tarjeta":
            break;
        case "Reversión de fondos":
            break;
        case "Transferencia de fondos":
            break;
        case "Despacho":
            break;
        case "Anulación":
            break;
        case "Nota de pedido":
            break;
        case "Débito Cheque":
            break;
        case "Presupuesto":
            break;
        case "Ordenes":
            break;

    }
}

function CargarGral() {
    CargarPerfilxUsuario();
    CargarCampanias();
    CargarCobertura();
    CargarSucursales();
    buscarEmpresaPrincipal()
    cargarMovFondosModelos();
}

function CargarPerfilxUsuario() {
    datos = {
        TIPO_COMPROBANTE: TipoCompUrl,
        COD_USUARIO: User_Data.COD_USUARIO
    }
    ds = CallWebService("PROC_GET_PERFILFACT_XTIPO_COMP", datos);
    if (ds.length == 1) {
        let select = document.getElementById('ddlPerfiles');
        let option = document.createElement("option");
        option.value = ds[0].COD_PERFIL_FACTURACION;
        option.text = ds[0].DESCRIPCION;
        select.appendChild(option);
        ddlPerfiles_SelectedIndexChanged();

    } else {
        CargarDdl('ddlPerfiles', 'COD_PERFIL_FACTURACION', 'DESCRIPCION', ds);
    }
}

function CargarSucursales() {
    if (User_Data.COD_USUARIO_CAJA) {
        datos = {
            COD_USUARIO_CAJA: User_Data.COD_USUARIO_CAJA
        }
        ds = CallWebService("PROC_GET_SUC_X_USU_CAJA", datos);
        CargarDdl('ddlSucursales', 'COD_SUCURSAL', 'SUCURSAL', ds);
        if (ds.length == 1)
            $('#ddlSucursales').val(ds[0].COD_SUCURSAL);
    } else {
        BSAlert("El usuario no tiene Caja asignada");
    }

}

function CargarTransportes() {
    ds = CallWebService("PROC_GET_TRANSPORTES", {});
    CargarDdl('ddlTransp', 'COD_TRANSPORTE', 'NOMBRE', ds);
}

function CargarSectores() {
    ds = CallWebService("PROC_GET_SECTORES", {});
    CargarDdl('ddlSector', 'COD_SECTOR', 'DESCRIPCION', ds);
}

function CargarCampanias() {
    ds = CallWebService("PROC_GET_CAMPANIAS_VENTAS_VIG", {});
    CargarDdl('ddlCampania', 'COD_CAMPANIA_VENTA', 'CAMPANIAS_VENTAS', ds);
    if (ds.length == 1) {
        $('#ddlCampania').val(ds[0].COD_CAMPANIA_VENTA);
    }
}

function CargarCobertura() {
    ds = CallWebService("GET_COBERTURA_FACTURA", {});
    CargarDdl('COD_COBERTURA', 'COD_COBERTURA', 'DESCRIPCION', ds);
    if (ds.length == 1) {
        $('#COD_COBERTURA').val(ds[0].COD_COBERTURA);
    }
}

function CargarDdl(id, valor, texto, datos) {
    try {
        select = document.getElementById(id);
        while (select.options.length > 0) {
            select.remove(0);
        }
        option = document.createElement("option");
        option.value = '';
        option.text = "Seleccionar...";
        select.appendChild(option);
        for (var x = 0; x < datos.length; x++) {
            option = document.createElement("option");
            option.value = datos[x][valor];
            option.text = datos[x][texto];
            select.appendChild(option);
        }
    } catch (error) {
        console.error(error);
    }
}

function BuscarCliente() {
    if (!$("#ddlPerfiles").val()) {
        BSAlert("Debe seleccionar el Perfil");
        return;
    }

    if (!$("#TXTCLIENTE").val()) {
        BSAlert("Debe ingresar un criterio de búsqueda de clientes");
        return;
    }

    parambusqueda = {};
    if (isNaN($("#TXTCLIENTE").val()))
        parambusqueda.CONDICION_NOMBRE = $("#TXTCLIENTE").val();
    else
        parambusqueda.CONDICION_NRO_DOC = $("#TXTCLIENTE").val();

    BrowsersJKMT.Iniciar("GET_CLIE_X_NOM_O_DOC", parambusqueda,
        function (fila) {
            $("#txtCodigoCliente").val(fila.COD_CLIENTE);
            $("#TXTCLIENTE").val(fila.NOMBRE);
            $("#TXTNRO_DOCU").val(fila.NRO_DOCUMENTO);
            $("#TXTEMAIL").val(fila.EMAIL);
            cargarCategoriaIvaCliente();
            mostrarCliente({ nombre: fila.NOMBRE, nrodocu: fila.NRO_DOCUMENTO });
            mostrarPanel("tabDatosTalonario");
            mostrarPanel("tabDetalleComprobante");
            if (TipoCompUrl != "Factura") {
                $("#tadDatosGral").show();
                mostrarPanel("tadDatosGral");
            }

        },
        function () {
            limpiarCliente();
        }
    );
}

function limpiarCliente() {
    $("#txtCodigoCliente").val('');
    $("#TXTCLIENTE").val('');
    $("#TXTNRO_DOCU").val('');
    $("#TXTEMAIL").val('');
}

function mostrarCliente(cliente) {
    // Extinto, servicio y cliente coexisten en el header (igual que el badge de servicio)
    let $header = $("#tabDatosTalonario.card.card-default");
    let $info = $header.find(".info-cliente");

    let html = `
        <strong>Cliente:</strong> ${cliente.nombre} 
        <span style="margin-left: 10px;"><strong>Nro. Documento:</strong> ${cliente.nrodocu}</span>
    `;

    if ($info.length) {
        $info.html(html);
    } else {
        $header.find(".toggle-icon").first().before(`<span class="info-cliente ms-3">${html}</span>`);
        // $header.find(".toggle-icon").before(`<span class="info-cliente ms-3">${html}</span>`);
    }
}


function ddlPerfiles_SelectedIndexChanged() {
    ddlPerfiles = $("#ddlPerfiles").val();
    if (ddlPerfiles) {
        return withSpinner(async () => {

            let ds = await CallWebServiceLocal("PROC_GET_PERFIL_X_COD_IMPUT", {
                COD_PERFIL_ENTRA: ddlPerfiles
            });
            if (ds) {
                if (ds[0].COD_CLIENTE_POR_DEFECTO) {
                    $("#txtCodigoCliente").val(ds[0].COD_CLIENTE_POR_DEFECTO);
                    let dscliente = await CallWebServiceLocal("PROC_GET_CLIENTES_X_CODIGO", {
                        COD_CLIENTE_ENTRADA: $("#txtCodigoCliente").val()
                    });
                    $("#TXTCLIENTE").val(dscliente[0].NOMBRE);
                    mostrarPanel("tabDatosTalonario");
                }
                ContinuarCargaDeCliente();
            }

            //Carga Automatica
            Talonario_SinJS.CargarTipodeComprobantexPerfildeFacturacion($("#ddlPerfiles").val(), Cod_Usuario, _modulo, '', TipoCompUrl)
            CargarListaPrecioxPerfilFacturacion();
            CargarCondicionVenta();
            CargarSucursales();
            CargarDepositoEgreso();
            CargarDepositoIngreso();
            CargarAsiento();
            CargarComercializadora();
            CargarCampanias();
            CargarVendedoresxPerfil();
            CargarCobertura();
        }, "Error");

    } else {
        $("#TAB_CONTAINER").hide();
        if ($("#tabDetalleComprobante .CONTROL_CONTAINER ").is(":visible"))
            $("#tabDetalleComprobante .card-header").click();
        if ($("#tadDatosGral .CONTROL_CONTAINER ").is(":visible"))
            $("#tadDatosGral .card-header").click();
    }
}

function ContinuarCargaDeCliente() {
    if ($("#txtCodigoCliente").val() && $("#TXTCLIENTE").val()) {
        cargarCategoriaIvaCliente();
    }
}

async function cargarCategoriaIvaCliente() {
    cod_cat_iva = 0;
    observaciones = "";
    let dscliente = await CallWebServiceLocal("PROC_GET_CLIENTES_X_CODIGO", {
        COD_CLIENTE_ENTRADA: $("#txtCodigoCliente").val()
    });
    if (dscliente) {
        if (dscliente.length > 0) {
            cod_cat_iva = dscliente[0].COD_CAT_IVA;
            observaciones = dscliente[0].OBSERVACIONES;
        }
    }

    $("#_ses_CodCatIva").val(cod_cat_iva);
    if (cod_cat_iva > 0) {
        ds = await CallWebServiceLocal("PROC_GET_CATEGORIAS_IVA_X_COD", {
            COD_CAT_IVA_ENTRA: cod_cat_iva
        });
        if (ds) {
            $("#txtCatIva").val(ds[0].CATEGORIA_IVA);
        } else {
            $("#txtCatIva").val('');
        }
        if (TipoCompUrl != "Presupuesto")
            Talonario_SinJS.CargarTipodeComprobantexPerfildeFacturacionYCatIva($("#ddlPerfiles").val(), Cod_Usuario, _modulo, '', TipoCompUrl, cod_cat_iva);
    }
    const dtsClientejk3 = await CallWebServiceLocal("PROC_GET_CLIENTE_X_COD_JK3", {
        COD_CLIENTE: $("#txtCodigoCliente").val()
    });
    if (dtsClientejk3?.length > 0) {
        if (dtsClientejk3[0].COD_USO_CFDI33) {
            JKSelectInstances["selFacturaMx"].selectItem(dtsClientejk3[0].COD_USO_CFDI33, dtsClientejk3[0].USO_CFDI33);
        }
    }

    if (observaciones) {
        //06-06-2025 - jgutierrez - removido por pedido explicito, sin excepcion, de Alejandro Costa
        //$("#txtObservaciones").val(observaciones);
    }
}

async function CargarVendedoresxPerfil() {
    if (existePrecompilador("PRJ_FUTURO")) {
        const dtsvendedor = await CallWebServiceLocal("getVendedorXCodUsuario", {
            COD_USUARIO: _cod_usuario
        });
        CargarDdl('ddlVendedor', 'COD_VENDEDOR', 'NOMBRE', dtsvendedor);
        if (dtsvendedor.length == 1) {
            $("#ddlVendedor").val(dtsvendedor[0].COD_VENDEDOR);
        }
        return;
    }
    ddlPerfiles = $("#ddlPerfiles").val();
    datos = await CallWebServiceLocal("PROC_GET_VENDEDOR_X_PERFILFACT", {
        COD_PERFIL: ddlPerfiles
    });
    CargarDdl('ddlVendedor', 'COD_VENDEDOR', 'DESCRIPCION', datos);
    if (datos.length == 1) {
        $("#ddlVendedor").val(datos[0].COD_VENDEDOR);
    }

}

async function CargarListaPrecioxPerfilFacturacion() {
    ddlPerfiles = $("#ddlPerfiles").val();
    datos = await await CallWebServiceLocal("PROC_GET_LISTAPRE_X_PERFILFACT", {
        COD_PERFIL: ddlPerfiles
    });
    CargarDdl('ddlListaPrecios', 'COD_LISTA_PRECIO_ARTICULO', 'DESCRIPCION', datos);
    if (datos.length == 1) {
        $("#ddlListaPrecios").val(datos[0].COD_LISTA_PRECIO_ARTICULO);
    }
}

async function CargarDepositoEgreso() {
    ddlPerfiles = $("#ddlPerfiles").val();
    datos = await CallWebServiceLocal("PROC_GET_DEPOSITO_X_PERFILFACT", {
        COD_PERFIL: ddlPerfiles
    });
    CargarDdl('ddlDepositoEgreso', 'COD_DEPOSITO', 'DESCRIPCION', datos);
    // CargarDdl('ddlDepositoIngeso', 'COD_DEPOSITO', 'DESCRIPCION', datos);
    if (datos.length == 1) {
        $("#ddlDepositoEgreso").val(datos[0].COD_DEPOSITO);
    }
}

async function CargarDepositoIngreso() {
    datos = await CallWebServiceLocal("PROC_GET_DEPOSITOS", {});
    CargarDdl('ddlDepositoIngeso', 'COD_DEPOSITO', 'DESCRIPCION', datos);
    if (datos.length == 1) {
        $("#ddlDepositoIngeso").val(datos[0].COD_DEPOSITO);
    }
}

async function CargarAsiento() {
    ddlPerfiles = $("#ddlPerfiles").val();

    datos = await CallWebServiceLocal("PROC_GET_ASIENTO_X_PERFILFACT", {
        COD_PERFIL: ddlPerfiles
    });

    CargarDdl('ddlAsiento', 'COD_ASIENTO_MODELO', 'DESCRIPCION', datos);

    if (datos.length == 1) {
        $("#ddlAsiento").val(datos[0].COD_ASIENTO_MODELO);
    }
}

async function CargarCondicionVenta() {
    ddlPerfiles = $("#ddlPerfiles").val();
    datos = await CallWebServiceLocal("PROC_GET_CONDVTA_X_PERFILFACT_T", {
        COD_PERFIL: ddlPerfiles
    });
    CargarDdl('ddlCondVenta', 'COD_CONDICION_VENTA', 'DESCRIPCION', datos);
    if (datos.length == 1) {
        $("#ddlCondVenta").val(datos[0].COD_CONDICION_VENTA);
        mostrarPanel("tabDetalleComprobante");
    }
}

async function CargarComercializadora() {
    ddlPerfiles = $("#ddlPerfiles").val();
    datos = await CallWebServiceLocal("PROC_GET_COMERCIAL_X_PERFILFACT", {
        COD_PERFIL: ddlPerfiles
    });
    CargarDdl('ddlComercializa', 'COD_COMERCIALIZADORA', 'DESCRIPCION', datos);
    if (datos.length == 1) {
        $("#ddlComercializa").val(datos[0].COD_COMERCIALIZADORA);
    }
}

async function AgregarArticulo() {
    //let datos = FuncionesGrillas.data('TABDETALLE').filas;
    //datos.push(ParamAgrDtsGrilla());
    FuncionesGrillas.agregarFilaInline('TABDETALLE', ParamAgrDtsGrilla())
}

function ParamAgrDtsGrilla() {
    let datagrid = FuncionesGrillas.data('TABDETALLE').filas.length;
    if (datagrid == 0) {
        return rowprimerregistro();
    } else if (datagrid > 0) {
        ocultarPanel("tabDatosTalonario")
    }

    DATOS = {};
    DATOS.BORRAR = ``;
    DATOS.COD_ARTICULO = "";
    DATOS.COD_BARRA_PROVEEDOR = "";
    DATOS.DESCRIPCION = "";
    DATOS.CANTIDAD = "1";
    DATOS.CANTIDAD_ENTREGADA = "1";
    DATOS.CANTIDAD_DEVUELTA = "1";
    DATOS.PRECIO_LISTA = "0";
    DATOS.IMPORTE = "0";
    DATOS.IVA_DISCRIMINADO = "";
    DATOS.IMPUESTO_DISCRIMINADO = 0;
    DATOS.SUBTOTAL = 0;
    DATOS.DESC_REC_TEXTO = "Descuento";
    DATOS.TIPO = 0;
    DATOS.DESC_REC_IMPORTE = 0;
    DATOS.TOTAL = "0";
    DATOS.COD_DEPOSITO_INGRESO = $("#ddlDepositoIngeso").val() ? $("#ddlDepositoIngeso").val() : 0;
    DATOS.COD_DEPOSITO_EGRESO = $("#ddlDepositoEgreso").val();
    DATOS.CONDICION_IMPUESTO = "No gravado";
    DATOS.ORDEN = datagrid + 1;
    DATOS.NETO = "0";
    DATOS.IVA_NO_DISCRIMINADO = "0";
    DATOS.IMPUESTO_NO_DISCRIMINADO = "0";
    DATOS.COMPUESTO = "";
    DATOS.ORDEN_ASOCIADO_COMPUESTO = "";
    DATOS.ORDEN_ASOCIADO = "";
    DATOS.IMPORTE_MODIFICADO = "0";
    DATOS.IMPRESO = "";
    DATOS.LECTURA = "";
    DATOS.OBSERVACIONES = "";
    DATOS.LOTE = "";
    DATOS.FECHA_VENCIMIENTO = "";
    DATOS.COD_UNIDAD_FRACCION = "";
    return DATOS;
}

function rowprimerregistro() {
    // En proyectos PRJ_FUTURO, la búsqueda rápida arranca en modo "descripción"
    // (el botón permite pasar a "código"); en el resto arranca en "código" como siempre.
    const modoInicialBusqueda = existePrecompilador("PRJ_FUTURO") ? "descripcion" : "codigo";
    const esModoInicialDescripcion = modoInicialBusqueda === "descripcion";

    const iconoInicial = esModoInicialDescripcion ? "fa-align-left" : "fa-barcode";
    const claseBtnInicial = esModoInicialDescripcion ? "btn-outline-primary" : "btn-outline-secondary";
    const tituloBtnInicial = esModoInicialDescripcion
        ? "Buscando por descripción. Click para buscar por código"
        : "Buscando por código. Click para buscar por descripción";
    const placeholderInicial = esModoInicialDescripcion
        ? "Escribir descripción y buscar..."
        : "Escanear o escribir código...";

    return {
        BORRAR:
            `
                <a style="padding: 0px 10px 0px 10px !important;cursor: pointer;" onclick = "AgregarArticuloBuscador(); return false;" class="btn btn-outline-primary" data-toggle="tooltip" data-placement="top" title="Borrar"><i class="fas fa-plus"></i> Agregar</a> 
            `
        ,
        COD_ARTICULO: `<span class="badge text-secondary  px-3 py-2 fs-6 fw-semibold">
                            Entrada Rápida
                            </span>
                        `,
        COD_BARRA_PROVEEDOR: "",
        DESCRIPCION: `<div class="input-group  buscar_ articulo" style="max-width: 350px;">
                      <span class="input-group-text bg-white border-danger text-muted">
                        <i class="fa fa-qrcode"></i>
                      </span>
                      <input id="txtCodigo" type="text" class="form-control border-danger" placeholder="${placeholderInicial}">
                      <button id="btnTipoBusquedaArticulo" type="button" class="btn ${claseBtnInicial}" data-modo="${modoInicialBusqueda}" title="${tituloBtnInicial}">
                        <i class="fas ${iconoInicial}"></i>
                      </button>
                    </div>`,
        CANTIDAD: "",
        CANTIDAD_ENTREGADA: "",
        CANTIDAD_DEVUELTA: "",
        PRECIO_LISTA: "",
        IMPORTE: "",
        IVA_DISCRIMINADO: "",
        IMPUESTO_DISCRIMINADO: "",
        SUBTOTAL: "",
        DESC_REC_TEXTO: "",
        TIPO: "",
        DESC_REC_IMPORTE: "",
        TOTAL: "",
        COD_DEPOSITO_INGRESO: "",
        COD_DEPOSITO_EGRESO: "",
        CONDICION_IMPUESTO: "",
        ORDEN: "",
        NETO: "",
        IVA_NO_DISCRIMINADO: "",
        IMPUESTO_NO_DISCRIMINADO: "",
        COMPUESTO: "",
        ORDEN_ASOCIADO_COMPUESTO: "",
        ORDEN_ASOCIADO: "",
        IMPORTE_MODIFICADO: "",
        IMPRESO: "",
        LECTURA: "",
        OBSERVACIONES: "",
        LOTE: "",
        FECHA_VENCIMIENTO: "",
        COD_UNIDAD_FRACCION: "",
    };
}

function AgregarArticuloBuscador() {

    if ($("#Chk_dialogolote").prop("checked")) {
        // Validaciones solo cuando ya existe al menos una fila (la segunda fila en adelante)
        let datagrid = FuncionesGrillas.data('TABDETALLE').filas;
        if (datagrid.length > 0) {
            //FuncionesGrillas.modoEdicionCompleta("TABDETALLE",0);
            LimpiarModalLote();
            FuncionesGrillas.limpiarGrilla('GRID_LOTE');
            $('#Modal_Detalle_Lote').modal({
                backdrop: 'static',
                keyboard: false
            });
            $("#md_cod_articulo").focus();
            return;
        }
    }

    if (TipoCompUrl == "Ingreso de stock" || TipoCompUrl == "Egreso de stock" || TipoCompUrl == "Transferencia") {
        // Validar depósito según el tipo de operación
        if (TipoCompUrl == "Ingreso de stock") {
            if (!$("#ddlDepositoIngeso").val()) {
                BSAlert("Favor seleccione un deposito de ingreso");
                return;
            }
        } else {
            if (!$("#ddlDepositoEgreso").val()) {
                BSAlert("Favor seleccione un deposito de egreso");
                return;
            }
        }
        if (!$("#DDListTiposComprobantes").val()) {
            BSAlert("Favor seleccione un comprobante");
            return;
        }
        // Usar búsqueda específica para Ingreso, Egreso de stock o Transferencia
        buscarArticuloGrillaNombre();
        return;
    }

    AbrirBrowserArticulos(0, { ARTICULO: '' }, { multiSelect: true });
}



let timeout = null;

// Alterna el modo de búsqueda del campo #txtCodigo entre código exacto y descripción
$(document).on('click', '#btnTipoBusquedaArticulo', function () {
    const $btn = $(this);
    const $input = $('#txtCodigo');
    const nuevoModo = $btn.data('modo') === 'codigo' ? 'descripcion' : 'codigo';

    $btn.data('modo', nuevoModo);

    if (nuevoModo === 'descripcion') {
        $btn.html('<i class="fas fa-align-left"></i>');
        $btn.attr('title', 'Buscando por descripción. Click para buscar por código');
        $btn.removeClass('btn-outline-secondary').addClass('btn-outline-primary');
        $input.attr('placeholder', 'Escribir descripción y buscar...');
    } else {
        $btn.html('<i class="fas fa-barcode"></i>');
        $btn.attr('title', 'Buscando por código. Click para buscar por descripción');
        $btn.removeClass('btn-outline-primary').addClass('btn-outline-secondary');
        $input.attr('placeholder', 'Escanear o escribir código...');
    }

    $input.val('').focus();
});

$(document).on('change', '#txtCodigo', async function (e) {
    e.preventDefault();
    const texto = $(this).val().trim();
    if (texto === '') return;

    const modoBusqueda = $('#btnTipoBusquedaArticulo').data('modo') || 'codigo';

    if (modoBusqueda === 'descripcion') {
        await procesarDescripcionArticulo(texto);
    } else {
        await procesarCodigo(texto);
    }
    $(this).val('');
});

async function procesarCodigo(codigo) {
    console.log('Código detectado:', codigo);

    // Si es Ingreso, Egreso de stock o Transferencia, usar búsqueda específica
    if (TipoCompUrl == "Ingreso de stock" || TipoCompUrl == "Egreso de stock" || TipoCompUrl == "Transferencia") {
        await buscarArticuloGrillaCodigo(codigo);
        return;
    }

    if (!$("#ddlListaPrecios").val()) {
        BSAlert("Seleccione un elemento de lista de precios para continuar");
        return;
    }
    let dtListaPrecio = {
        PCOD_LISTA_PRECIO: $("#ddlListaPrecios").val(),
        COD_DEPOSITO: $("#ddlDepositoEgreso").val() || undefined,
        PCOD_ARTICULO: codigo,
        ARTICULO: undefined
    };
    const dsListaPrecio = CallWebService("PROC_GET_DET_LIST_PRECIO_JK3", dtListaPrecio);
    if (dsListaPrecio?.length > 0) {
        let datagrid = FuncionesGrillas.data('TABDETALLE').filas.length;
        AgregarArticulo();
        //AbrirBrowserArticulos(datagrid, ParamData);
        await ContinuarEjecucionBrowserArticulos(dsListaPrecio[0], datagrid);
    } else {
        BSAlert("Artículo no encontrado");
    }
}

// Función para buscar artículo por descripción desde el campo #txtCodigo (modo "descripción")
// A diferencia de procesarCodigo, una descripción puede matchear varios artículos,
// por eso se reutiliza el buscador (BrowsersJKMT) para que el usuario elija el correcto
// en vez de intentar resolverlo automáticamente como se hace con el código exacto.
async function procesarDescripcionArticulo(texto) {
    // Si es Ingreso, Egreso de stock o Transferencia, usar búsqueda por nombre específica
    if (TipoCompUrl == "Ingreso de stock" || TipoCompUrl == "Egreso de stock" || TipoCompUrl == "Transferencia") {
        buscarArticuloGrillaNombre(texto);
        return;
    }

    if (!$("#ddlListaPrecios").val()) {
        BSAlert("Seleccione un elemento de lista de precios para continuar");
        return;
    }

    // Abre el browser de selección precargado con la descripción tipeada como filtro
    AbrirBrowserArticulos(0, { ARTICULO: texto }, { multiSelect: true });
}

// Opcional: hacer que AgregarArticulo devuelva el índice de la nueva fila:
// function AgregarArticulo() { ... return nuevoIndice; }
// Si no puedes cambiarla, lee la sección "Si AgregarArticulo es async" más abajo.

function AbrirBrowserArticulos(row, ParamData, options) {
    // options = { multiSelect: false } por defecto
    options = Object.assign({ multiSelect: false }, options || {});

    if (!$("#ddlListaPrecios").val()) {
        BSAlert("Seleccione un elemento de lista de precios para continuar");
        return;
    }

    var codListaPrecio = $("#ddlListaPrecios").val();
    var coddeposito = $("#ddlDepositoEgreso").val();
    ParamData.PCOD_LISTA_PRECIO = codListaPrecio;
    if (coddeposito) ParamData.COD_DEPOSITO = coddeposito;

    // El último parámetro de Iniciar lo pasamos según options.multiSelect
    BrowsersJKMT.Iniciar("GET_DET_LIST_PRECIO_JK3", ParamData,
        async function (selectedItems) {
            // selectedItems es un array de items seleccionados por el browser
            // validación compacta (usa jQuery $.isEmptyObject)
            if (selectedItems == null ||
                (Array.isArray(selectedItems) && selectedItems.length === 0) ||
                (!Array.isArray(selectedItems) && $.isEmptyObject(selectedItems))) {
                LimpiarFila(row);
                return;
            }

            if (options.multiSelect) {

                const itemsFiltered = selectedItems.filter(item => item !== undefined && item !== null);
                for (const item of itemsFiltered) {
                    var currentCount = FuncionesGrillas.data('TABDETALLE').filas.length;
                    AgregarArticulo();
                    var newRowIndex = currentCount;

                    await ContinuarEjecucionBrowserArticulos(item, newRowIndex);
                }

            } else {
                // Selección simple: usamos el primer item
                var item = selectedItems;

                if (row) {
                    // Estamos trabajando sobre una fila existente: rellenamos esa fila
                    await ContinuarEjecucionBrowserArticulos(item, row);
                } else {
                    // No se indicó fila: agregamos una nueva fila y la rellenamos
                    var currentCount = FuncionesGrillas.data('TABDETALLE').filas.length;
                    AgregarArticulo();
                    var newRowIndex = currentCount;
                    await ContinuarEjecucionBrowserArticulos(item, newRowIndex);
                }
            }
        },
        function () {
            // callback de cancel / error
            LimpiarFila(row);
        },
        options.multiSelect ? 1 : 0
    );
}

async function ContinuarEjecucionBrowserArticulos(datos, row) {
    if (datos) {
        var codigoArticuloSeleccionado = datos.COD_ARTICULO;
        var Precio = datos.PRECIO_VENTA;
        var dsArticulo = CallWebService("PROC_GET_ARTICULOS_X_CODIGO", { COD_ARTICULO_ENTRA: codigoArticuloSeleccionado });
        if (dsArticulo.length > 0) {
            let fila = FuncionesGrillas.fila('TABDETALLE', row);
            fila.COD_ARTICULO = datos.COD_ARTICULO;
            fila.DESCRIPCION = dsArticulo[0].DESCRIPCION;
            fila.COD_DEPOSITO_EGRESO = $("#ddlDepositoEgreso").val();
            fila.CONDICION_IMPUESTO = dsArticulo[0].CONDICION_IMPUESTO_VENTA;
            fila.PRECIO_LISTA = Precio;

            ds_data = {
                COD_ARTICULO_IN: datos.COD_ARTICULO,
                COD_LISTA_PRECIO_IN: $("#ddlListaPrecios").val()
            }

            var dsLista = CallWebService("PROC_GET_PRECIO_ART_X_LISTA", ds_data);
            if (dsLista.length > 0) {
                if (dsLista[0].COD_CAT_DESCUENTO != "") {
                    ddlDescRecTexto = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "DESC_REC_TEXTO").CONTROL);

                    var cant = 1;
                    if (fila.CANTIDAD) {
                        if (!fila.CANTIDAD)
                            fila.CANTIDAD = "";
                        cant = parseFloat(fila.CANTIDAD);
                    }
                    var descuento = cant * parseFloat(dsLista[0].DESCUENTO);
                    fila.DESC_REC_IMPORTE = descuento.toString();
                    ddlDescRecTexto.val("Descuento");
                    fila.TIPO = "Importe";
                    if (dsLista[0].COD_MONEDA)
                        fila.COD_MONEDA = dsLista[0].COD_MONEDA;
                    if (dsLista[0].COTIZACION)
                        fila.COTIZACION = dsLista[0].COTIZACION;
                }
            }
            FuncionesGrillas.data('TABDETALLE', row).fila[row] = fila;
            FuncionesGrillas.removeFilaActiva('TABDETALLE', row);

            await CalcularValoresDeFilaDeGrilla(row, false);
        }
    }
}

function FormatNum(value) {
    return value.toString().replace(/\D/g, "")
        .replace(/([0-9])([0-9]{2})$/, '$1.$2')
        .replace(/\B(?=(\d{3})+(?!\d)\.?)/g, ".");
}

function CalcularTotales() {
    // Variables principales
    var unidades = 0;
    var IVAGravado = 0;
    var ImpuestoGravado = 0;
    var SubtotalGravado = 0;
    var totalGravado = 0;
    var DescuentoGravado = 0;
    var RecargoGravado = 0;
    var IVAExento = 0;
    var ImpuestoExento = 0;
    var SubtotalExento = 0;
    var DescuentoExento = 0;
    var RecargoExento = 0;
    var IVANoGravado = 0;
    var ImpuestoNoGravado = 0;
    var SubtotalNoGravado = 0;
    var DescuentoNoGravado = 0;
    var RecargoNoGravado = 0;
    var descuentoIva = 0;
    var recargoIva = 0;

    // Variables para totales generales
    var totalExento = 0;
    var totalNoGravado = 0;
    var ivaCalc = 0;
    var impuestoCalc = 0;

    codCatIva = -1;

    if (TipoCompUrl == "Factura" || TipoCompUrl == "Nota de crédito" || TipoCompUrl == "Nota de débito") {
        if ($("#txtCodigoCliente").val() == "") {
            BSAlert("Debe seleccionar un cliente primero.");
            return;
        }
        var dsCliente = CallWebService("PROC_GET_CLIENTE_X_COD", { COD_CLIENTE: $("#txtCodigoCliente").val() });
        if (dsCliente) {
            if (dsCliente.length > 0) {
                codCatIva = dsCliente[0].COD_CAT_IVA == "" ? "0" : dsCliente[0].COD_CAT_IVA;
            }
            else {
                BSAlert("No se pudo obtener la categoría de iva del cliente. La tabla del dataset no devolvió filas.");
                return;
            }
        }
        else {
            BSAlert("No se pudo obtener la categoría de iva del cliente. El dataset no devolvió tablas.");
            return;
        }
    }

    let dataGrilla = FuncionesGrillas.data('TABDETALLE').filas;

    for (let i = 1; i < dataGrilla.length; i++) {
        let fila = FuncionesGrillas.fila('TABDETALLE', i);

        // Asegurar conversión a números
        const cantidad = parseFloat(fila.CANTIDAD || "0");
        const iva = parseFloat(fila.IVA_DISCRIMINADO || "0");
        const impuesto = parseFloat(fila.IMPUESTO_DISCRIMINADO || "0");
        const subtotal = parseFloat(fila.SUBTOTAL || "0");
        const total = parseFloat(fila.TOTAL || "0");
        const descRecImporte = parseFloat(fila.DESC_REC_IMPORTE || "0");
        const descRecIva = parseFloat(fila.DESC_REC_IMPORTE_IVA || "0");
        const descRecNeto = parseFloat(fila.DESC_REC_IMPORTE_NETO || "0");
        const condicion = (fila.CONDICION_IMPUESTO || "").trim();
        const descRecTexto = (fila.DESC_REC_TEXTO || "");

        unidades += cantidad;
        ivaCalc += iva;
        impuestoCalc += impuesto;

        switch (condicion) {
            case 'Gravado':
                {
                    let tipoDescRec = descRecTexto.split(";")[0] ? descRecTexto.split(";")[0].trim() : "";

                    IVAGravado += iva;
                    ImpuestoGravado += impuesto;
                    SubtotalGravado += subtotal;
                    totalGravado += total;

                    if (tipoDescRec === 'Descuento') {
                        descuentoIva += descRecIva;
                        DescuentoGravado += descRecNeto;
                    }
                    else if (tipoDescRec === 'Recargo') {
                        recargoIva += descRecIva;
                        RecargoGravado += descRecNeto;
                    }
                }
                break;

            case 'Exento':
                {
                    IVAExento += iva;
                    ImpuestoExento += impuesto;
                    SubtotalExento += subtotal;
                    totalExento += total;

                    if (descRecTexto === "Descuento") {
                        DescuentoExento += descRecNeto;
                    }
                    else if (descRecTexto === 'Recargo') {
                        RecargoExento += descRecNeto;
                    }
                }
                break;

            case 'No gravado':
                {
                    IVANoGravado += iva;
                    ImpuestoNoGravado += impuesto;
                    SubtotalNoGravado += subtotal;
                    totalNoGravado += total;

                    if (descRecTexto === "Descuento") {
                        DescuentoNoGravado += descRecNeto;
                    }
                    else if (descRecTexto === 'Recargo') {
                        RecargoNoGravado += descRecNeto;
                    }
                }
                break;
        }
    }

    // CALCULAR TOTALES CORRECTAMENTE

    // 1. Subtotal base (neto sin impuestos)
    let subtotalNeto = SubtotalGravado + SubtotalNoGravado + SubtotalExento;

    // 2. Sumar impuestos al subtotal base
    let subtotalConImpuestos = subtotalNeto + ivaCalc + impuestoCalc;

    // 3. Descuentos totales
    let descuentoTotal = DescuentoGravado + DescuentoNoGravado + DescuentoExento + descuentoIva;

    // 4. Recargos totales
    let recargoTotal = RecargoGravado + RecargoNoGravado + RecargoExento + recargoIva;

    // 5. Total final
    let totalFinal = subtotalConImpuestos - descuentoTotal + recargoTotal;
    if (TipoCompUrl == "Factura" || TipoCompUrl == "Nota de crédito" || TipoCompUrl == "Nota de débito") {
        // VALIDACIÓN: Verificar que el total sea razonable
        if (Math.abs(totalFinal) < 0.01) {
            console.warn("El total calculado es muy cercano a cero");
        }
    }


    // Actualizar los totales principales
    $("#display-subtotal").text(subtotalConImpuestos.toFixed(2));
    $("#display-descuento").text(descuentoTotal.toFixed(2));
    $("#display-recargo").text(recargoTotal.toFixed(2));
    $("#display-total").text(totalFinal.toFixed(2));

    // Calcular valores para el desglose
    let netoTotal = SubtotalGravado;
    let nogravadoTotal = SubtotalNoGravado;
    let exentoTotal = SubtotalExento;
    let ivaTotal = ivaCalc;
    let impuestoTotal = impuestoCalc;

    let descNetoTotal = DescuentoGravado;
    let descNogravadoTotal = DescuentoNoGravado;
    let descExentoTotal = DescuentoExento;
    let descIvaTotal = descuentoIva;
    let descImpuestoTotal = 0;

    let recNetoTotal = RecargoGravado;
    let recNogravadoTotal = RecargoNoGravado;
    let recExentoTotal = RecargoExento;
    let recIvaTotal = recargoIva;
    let recImpuestoTotal = 0;

    // Actualizar el desglose detallado
    $("#detalle-neto").text(netoTotal.toFixed(2));
    $("#detalle-nogravado").text(nogravadoTotal.toFixed(2));
    $("#detalle-exento").text(exentoTotal.toFixed(2));
    $("#detalle-iva").text(ivaTotal.toFixed(2));
    $("#detalle-impuesto").text(impuestoTotal.toFixed(2));
    $("#detalle-total").text(subtotalConImpuestos.toFixed(2));

    $("#detalle-desc-neto").text(descNetoTotal.toFixed(2));
    $("#detalle-desc-nogravado").text(descNogravadoTotal.toFixed(2));
    $("#detalle-desc-exento").text(descExentoTotal.toFixed(2));
    $("#detalle-desc-iva").text(descIvaTotal.toFixed(2));
    $("#detalle-desc-impuesto").text(descImpuestoTotal.toFixed(2));
    $("#detalle-desc-total").text(descuentoTotal.toFixed(2));

    $("#detalle-recargo-neto").text(recNetoTotal.toFixed(2));
    $("#detalle-recargo-nogravado").text(recNogravadoTotal.toFixed(2));
    $("#detalle-recargo-exento").text(recExentoTotal.toFixed(2));
    $("#detalle-recargo-iva").text(recIvaTotal.toFixed(2));
    $("#detalle-recargo-impuesto").text(recImpuestoTotal.toFixed(2));
    $("#detalle-recargo-total").text(recargoTotal.toFixed(2));

    // Calcular totales finales para el desglose
    let finalNeto = netoTotal - descNetoTotal + recNetoTotal;
    let finalNogravado = nogravadoTotal - descNogravadoTotal + recNogravadoTotal;
    let finalExento = exentoTotal - descExentoTotal + recExentoTotal;
    let finalIva = ivaTotal - descIvaTotal + recIvaTotal;
    let finalImpuesto = impuestoTotal - descImpuestoTotal + recImpuestoTotal;

    $("#detalle-final-neto").text(finalNeto.toFixed(2));
    $("#detalle-final-nogravado").text(finalNogravado.toFixed(2));
    $("#detalle-final-exento").text(finalExento.toFixed(2));
    $("#detalle-final-iva").text(finalIva.toFixed(2));
    $("#detalle-final-impuesto").text(finalImpuesto.toFixed(2));
    $("#detalle-final-total").text(totalFinal.toFixed(2));

    // Actualizar el importe total
    $("#IMPORTE_TOTAL").val(totalFinal.toFixed(2));

    // DEBUG: Log para verificar cálculos
    console.log("Subtotal Neto:", subtotalNeto);
    console.log("IVA Total:", ivaCalc);
    console.log("Impuesto Total:", impuestoCalc);
    console.log("Subtotal con Impuestos:", subtotalConImpuestos);
    console.log("Descuento Total:", descuentoTotal);
    console.log("Recargo Total:", recargoTotal);
    console.log("Total Final:", totalFinal);
}
//region Guardar

function getImpresoraXTalonario(codTalonario) {
    let eItemImpFiscal = {};
    let dsTalonario = CallWebService("PROC_GET_TALONARIO_X_CODIGO", { COD_TALONARIO_ENTRA: codTalonario }); //itemImpresFiscal = impFiscal.getImpresoraXTalonario(Talonario_SinJS.getCodTalonario());

    if (dsTalonario) {
        if (dsTalonario.length > 0) {
            eItemImpFiscal.destinoImpresion = dsTalonario[0].DESTINO_IMPRESION ? dsTalonario[0].DESTINO_IMPRESION.toString() : "";
            eItemImpFiscal.CodigoError = 0;
            eItemImpFiscal.MensajeError = "";
            if ((eItemImpFiscal.destinoImpresion.toString() == "Impresora Fiscal(Epson)") ||
                (eItemImpFiscal.destinoImpresion.toString() == "Impresora Fiscal(Hasar)")) {
                if (dsTalonario[0].COD_IMPRESORA.toString() == "") {
                    eItemImpFiscal.codImpresora = -1;
                    eItemImpFiscal.CodigoError = -1;
                    eItemImpFiscal.MensajeError = "Falta configurar la impresora fiscal en el sistema. Debe dar de alta una impresora fiscal en el abm correspondiente.";
                }
                else {
                    eItemImpFiscal.codImpresora = parseInt(dsTalonario[0].COD_IMPRESORA.toString());
                }
            }
        }
        else {
            eItemImpFiscal.destinoImpresion = "";
            eItemImpFiscal.codImpresora = -1;
            eItemImpFiscal.CodigoError = -2;
            eItemImpFiscal.MensajeError = "La tabla del let no devolvió filas.";
        }
    }
    else {
        eItemImpFiscal.destinoImpresion = "";
        eItemImpFiscal.codImpresora = -1;
        eItemImpFiscal.CodigoError = -3;
        eItemImpFiscal.MensajeError = "El let no devolvió tablas.";
    }

    return eItemImpFiscal;
}

function ValidaGrillaArticulos() {
    var resultado = "";
    let GrillaArticulos = FuncionesGrillas.data('TABDETALLE').filas;
    for (var i = 1; i < GrillaArticulos.length; i++) {
        var codArticulo = GrillaArticulos[i].COD_ARTICULO;
        var fechaVenc = GrillaArticulos[i].FECHA_VENCIMIENTO;
        var lote = GrillaArticulos[i].LOTE;
        if (GrillaArticulos[i].EXCLUIR_LOTE)
            lote = lote.slice(0, -1);
        if (!codArticulo) {
            resultado = "La fila " + (i + 1).toString() + " tiene un artículo mal definido. Esto se puede producir porque no se selecciona el artículo desde el browser de artículos. Elimine el artículo y vuelva a cargarlo por favor.";
            break;
        }

        var datosparam = {}
        datosparam.COD_TIPO_COMPROBANTE = $("#DDListTiposComprobantes").val();
        if ($("#ddlDepositoEgreso").val())
            datosparam.COD_DEPOSITO_EGRESO = $("#ddlDepositoEgreso").val();
        if ($("#ddlDepositoIngeso").val())
            datosparam.COD_DEPOSITO_INGRESO = $("#ddlDepositoIngeso").val() || undefined;
        datosparam.COD_ARTICULO = GrillaArticulos[i].COD_ARTICULO;
        datosparam.CANTIDAD = GrillaArticulos[i].CANTIDAD;
        if (lote)
            datosparam.LOTE = lote;

        if (existePrecompilador("PRJ_AMSA") && existePrecompilador("PRJ_PARAGUAY")) {
            if (TipoCompUrl == "Ingreso de stock" || TipoCompUrl == "Egreso de stock" || TipoCompUrl == "Transferencia") {
                if (fechaVenc.trim() == "") {
                    resultado = "La fila " + (i + 1).toString() + " El artículo no tiene una fecha de vencimiento definida. Favor indiqué una fecha.";
                    break;
                }

                if (lote.trim() == "") {
                    resultado = "La fila " + (i + 1).toString() + " El artículo no tiene un Lote definida. Favor indiqué una fecha.";
                    break;
                }
            }
        }

        // Solo validar stock para Egreso y Transferencia, NO para Ingreso
        if (TipoCompUrl == "Egreso de stock" || TipoCompUrl == "Transferencia") {
            var dsstock = CallWebService("PROC_VALIDAD_STOCK", datosparam);
            if (dsstock) {
                if (dsstock.length > 0) {
                    if (dsstock[0].RESULTADO.toString() == "-1") {
                        resultado = "La fila " + (i + 1).toString() + " el artículo : " + GrillaArticulos[i].COD_ARTICULO + " " + GrillaArticulos[i].DESCRIPCION.substring(0, 20) + " con lote " + lote + "<br>" + dsstock[0].MENSAJE_STOCK;
                        break;
                    }
                }
            }
        }

        if (existePrecompilador("PRJ_FUTURO")) {
            if (TipoCompUrl == "Egreso de stock" || TipoCompUrl == "Transferencia") {
                /*if (fechaVenc.trim() == "") {
                    resultado = "La fila " + (i + 1).toString() + " El artículo no tiene una fecha de vencimiento definida. Favor indiqué una fecha.";
                    break;
                }

                if (lote.trim() == "") {
                    resultado = "La fila " + (i + 1).toString() + " El artículo no tiene un Lote definida. Favor indiqué una fecha.";
                    break;
                }*/

                var dsstock = CallWebService("PROC_VALIDAD_STOCK", datosparam);
                if (dsstock) {
                    if (dsstock.length > 0) {
                        if (dsstock[0].RESULTADO.toString() == "-1") {
                            resultado = "La fila " + (i + 1).toString() + " el artículo : " + GrillaArticulos[i].COD_ARTICULO + " " + GrillaArticulos[i].DESCRIPCION.substring(0, 20) + " con lote " + lote + "<br>" + dsstock[0].MENSAJE_STOCK;
                            break;
                        }
                    }
                }
            }
            
        }

    }
    return resultado;
}

function DatosValidosParaGrabar() {
    var resultado = "";
    if (Talonario_SinJS.getCodTalonario() == -1) {
        resultado = "Debe seleccionar primero un talonário para poder facturar. La grabación se cancelará.";
        return resultado;
    }

    if (TipoCompUrl == "Factura" || TipoCompUrl == "Nota de crédito" || TipoCompUrl == "Nota de débito") {
        if ($("#txtCodigoCliente").val().trim() == "") {
            resultado = "Debe seleccionar un cliente haciendo clic en la lupa de búsqueda. El cliente ingresado es inválido. La grabación se cancelará.";
            return resultado;
        }

        if (existePrecompilador("PRJ_MEXICO")) {
            if (!$("#selFormaPago").val()) {
                resultado = "Debe seleccionar una Forma de Pago.";
                return resultado;
            }

            if (!$("#selFacturaMx").val()) {
                resultado = "Debe seleccionar una factura (USO CFDI33).";
                return resultado;
            }
        }
    }

    if ($("#ucFechaEmision").val().trim() == "") {
        resultado = "La fecha de emisión del comprobante es inválida. La grabación se cancelará.";
        return resultado;
    }

    // ACTUALIZADO: Usando parseFloat con formatearNumero como mencionaste
    let totalElement = $("#IMPORTE_TOTAL");
    let totalValue = totalElement.val() ? totalElement.val().trim() : "0";

    if (totalValue == "") {
        totalValue = "0";
        totalElement.val("0");
    }

    //let totalNumerico = parseFloat(formatearNumero(totalValue)) || 0;
    let totalNumerico = parseFloat(totalValue) || 0;


    let GrillaArticulos = FuncionesGrillas.data('TABDETALLE').filas;
    if (GrillaArticulos.length == 0) {
        resultado = "Debe ingresar al menos un artículo para facturar. La grabación se cancelará.";
        return resultado;
    }

    if (TipoCompUrl == "Factura" || TipoCompUrl == "Nota de crédito" || TipoCompUrl == "Nota de débito") {
        if (totalNumerico <= 0) {
            resultado = "El importe total calculado no es válido. Debe ser mayor a cero. La grabación se cancelará.";
            return resultado;
        }
        if (!$("#ddlCondVenta").val()) {
            resultado = "Debe seleccionar una Condición de venta. La grabación se cancelará.";
            return resultado;
        }
    }

    if (TipoCompUrl == "Ingreso de stock") {
        if (!$("#ddlDepositoIngeso").val()) {
            resultado = "Debe seleccionar un Deposito Ingreso.";
            return resultado;
        }
    }

    if (TipoCompUrl == "Egreso de stock") {
        if (!$("#ddlDepositoEgreso").val()) {
            resultado = "Debe seleccionar un Deposito Egreso.";
            return resultado;
        }
    }

    if (TipoCompUrl == "Transferencia") {
        if (!$("#ddlDepositoEgreso").val()) {
            resultado = "Debe seleccionar un Deposito Egreso.";
            return resultado;
        }

        if (!$("#ddlDepositoIngeso").val()) {
            resultado = "Debe seleccionar un Deposito Ingreso.";
            return resultado;
        }
    }

    if (existePrecompilador("PRJ_FUTURO")) {
        if (TipoCompUrl == "Factura" && !$("#COD_SERVICIO_SEPELIO").val()) {
            resultado = "Debe seleccionar un Servicio.";
            return resultado;
        }
        if ($("#COD_SERVICIO_SEPELIO").val() && !$("#COD_COBERTURA").val()) {
            resultado = "Debe seleccionar una  Cobertura.";
            return resultado;
        }
        if ($("#COD_SERVICIO_SEPELIO").val() && !$("#ddlVendedor").val()) {
            resultado = "Debe seleccionar un Vendedor.";
            return resultado;
        }
    }

    let itemImpresFiscal = getImpresoraXTalonario(Talonario_SinJS.getCodTalonario());
    if (itemImpresFiscal.CodigoError != 0) {
        resultado = itemImpresFiscal.MensajeError;
        return resultado;
    }

    let resultadoArt = ValidaGrillaArticulos();
    if (resultadoArt != "")
        return resultadoArt;

    return resultado;
}

function calcularNumeroDeComprobante(codTal) {
    var resultado = Talonario_SinJS.getNroComprobante();
    let dsTalonario = CallWebService('PROC_GET_TALONARIO_X_CODIGO', { COD_TALONARIO_ENTRA: codTal }) //talonario.getTalonarioXCodigo(Convert.ToInt32(codTal));
    if (dsTalonario) {
        if (dsTalonario.length > 0) {
            if (dsTalonario[0].NUMERACION_AUTOMATICA.toString() == "1") {
                let dsNumeroDeComprobanteReal = CallWebService('PROC_GET_PROX_NRO_COMP_REAL_RS', { COD_TALONARIO_ENTRA: codTal });// talonario.getNumeroRealDeComprobanteXTalonario(Convert.ToInt32(codTal));
                if (dsNumeroDeComprobanteReal) {
                    if (dsNumeroDeComprobanteReal.length > 0) {
                        resultado = dsNumeroDeComprobanteReal[0].NRO_COMPROBANTE.toString();
                    }
                }
            }
        }
    }
    _nroComprobanteEmisionFactura = resultado;
    return resultado;
}

function Guardar() {
    // 1. Validación inicial
    var resultadoStr = DatosValidosParaGrabar();
    if (resultadoStr != "") {
        BSAlert(resultadoStr);
        return;
    }

    // 2. Obtener número de comprobante
    var nroComprobante = obtenerNumeroComprobante();
    if (!nroComprobante) return;
    $("#hdNroComprobanteTrabajo").val(nroComprobante);

    // 3. Validar campos requeridos
    if (!validarCamposRequeridos()) return;

    // 4. Limpiar comprobante temporal
    if (!limpiarComprobanteTemporal(nroComprobante)) return;

    // 5. Preparar datos del comprobante
    var { dataComp, dsCondicionVenta, incluyeImpuestos } = prepararDatosComprobante(nroComprobante);

    // 6. Grabar encabezado del comprobante
    if (!grabarEncabezadoComprobante(dataComp)) return;

    // 7. Grabar detalles del comprobante
    if (!grabarDetallesComprobante(nroComprobante, incluyeImpuestos)) return;

    // 8. Busca los trabajos asociados a los artículos
    if (guardarTrabajoComprobante(nroComprobante)) return;

    if (TipoCompUrl == "Factura" || TipoCompUrl == "Nota de crédito" || TipoCompUrl == "Nota de débito") {
        // 9. Manejar condiciones de pago
        manejarCondicionesPago(dsCondicionVenta, nroComprobante);

    } else {
        // 9. Grabar movimientos de stock si aplica
        finalizarComprobante(nroComprobante);
    }

    // Verificar si la ventana actual está contenida dentro de un iframe
    if (window.parent && window.parent !== window) {
        if (typeof window.parent.recargarPresupuesto === 'function') {
            window.parent.recargarPresupuesto();
        }

        if (typeof window.parent.recargarInfoTicket === 'function') {
            window.parent.recargarInfoTicket();
        }

        if (window.parent.$) {
            window.parent.$("#MODAL_PRESU").hide();
        }
    }
}

// --------------------------
// FUNCIONES AUXILIARES
// --------------------------

function obtenerNumeroComprobante() {
    let nroComprobante;

    if (Talonario_SinJS.editaNumeroCbte) {
        nroComprobante = Talonario_SinJS.getNroComprobante();
        if (!esComprobanteValido(nroComprobante)) {
            BSAlert("El número de comprobante no puede terminar en 00000000");
            return null;
        }
    } else {
        const resultado = CallWebService("Gen_Filtro_Fact_Conv", {});
        nroComprobante = resultado?.[0]?.FILTRO || "";
    }

    return nroComprobante;
}

function esComprobanteValido(nroComprobante) {
    // Verifica que el formato sea correcto y que los últimos 8 dígitos no sean todos ceros
    const partes = nroComprobante.split("-");
    if (partes.length !== 3) return false;

    const secuencia = partes[2];
    return secuencia !== "00000000";
}



function validarCamposRequeridos() {
    if (!$("#ddlSucursales").val()) {
        BSAlert('Necesita seleccionar la sucursal.');
        return false;
    }
    return true;
}

function limpiarComprobanteTemporal(nroComprobante) {
    let dsComprobante = CallWebService('PROC_ELIMINAR_SEMICOMP_X_NROCOM', {
        COD_TALONARIO: Talonario_SinJS.getCodTalonario(),
        NRO_COMPROBANTE: nroComprobante
    });

    if (!dsComprobante) {
        BSAlert('Ocurrió un error al intentar eliminar el comprobante de las tablas temporales. El let devolvió table null. No se puede continuar con la grabación.');
        return false;
    }

    if (dsComprobante.length == 0) {
        BSAlert('Ocurrió un error al intentar eliminar el comprobante de las tablas temporales. El let no devolvió filas. No se puede continuar con la grabación.');
        return false;
    }

    if (parseInt(dsComprobante[0].RESULTADO.toString()) != 1) {
        BSAlert('Ocurrió un error al intentar eliminar el comprobante de las tablas temporales. No se puede continuar con la grabación.');
        return false;
    }

    return true;
}

function prepararDatosComprobante(nroComprobante) {
    // Obtener condición de venta
    let condicionVentaComprobante;
    let dsCondicionVenta = {};

    if ($("#ddlCondVenta").val()) {
        dsCondicionVenta = CallWebService("PROC_GET_COND_VENTA_X_CODIGO", {
            COD_CONDICION_VENTA: $("#ddlCondVenta").val()
        });

        if (dsCondicionVenta && dsCondicionVenta.length > 0 && dsCondicionVenta[0].MODALIDAD_PAGO.toString() != "") {
            condicionVentaComprobante = dsCondicionVenta[0].MODALIDAD_PAGO.toString();
        } else {

        }
    }

    // Verificar si incluye impuestos
    let incluyeImpuestos = false;
    if (TipoCompUrl == "Factura") {
        let dsListaPrecioArticulo = CallWebService('PROC_GET_LISTA_PRECIO_ART_X_COD', {
            COD_PRECIO_LISTA_ARTICULO_ENTRA: $("#ddlListaPrecios").val()
        });

        if (dsListaPrecioArticulo && dsListaPrecioArticulo.length > 0 && dsListaPrecioArticulo[0].INCLUYE_IMPUESTOS.toString() == "1") {
            incluyeImpuestos = true;
        }
    }
    if (TipoCompUrl == "Nota de crédito")
        incluyeImpuestos = 1;

    let checkedPeriodo = $("#check_filtro_periodo").prop("checked");

    // Obtener valores de los nuevos elementos (usando las funciones de formateo)
    // Los elementos con clase jk_Numero devuelven valores normalizados con .text()
    let netoValue = parseFloat($("#detalle-final-neto").text()) || 0;
    let noGravadoValue = parseFloat($("#detalle-final-nogravado").text()) || 0;
    let exentoValue = parseFloat($("#detalle-final-exento").text()) || 0;
    let ivaValue = parseFloat($("#detalle-final-iva").text()) || 0;
    let impuestoValue = parseFloat($("#detalle-final-impuesto").text()) || 0;

    // Preparar datos principales
    let dataComp = {
        COD_TALONARIO_ENTRA: Talonario_SinJS.getCodTalonario(),
        NRO_COMPROBANTE_ENTRA: nroComprobante,
        COD_TALONARIO_ASOCIADO_1: $("#talAsociado").val() || undefined,
        NRO_COMPROBANTE_ASOCIADO_1: $("#nroCompAsociado").val() || undefined,
        PERIODO_ASOCIADO_NC: (checkedPeriodo) ? moment($("#filtro_buscar_fecha_periodo").val(), "DD/MM/YYYY").format("YYYY-MM-DD") : undefined,
        COD_TIPO_COMPROBANTE_ENTRA: Talonario_SinJS.getCodTipoDeComprobante(),
        COD_USUARIO_ENTRA: User_Data.COD_USUARIO,
        COD_CLIENTE_ENTRA: $("#txtCodigoCliente").val() ? $("#txtCodigoCliente").val().trim() : undefined,
        FECHA_ENTRA: moment($("#ucFechaEmision").val(), "DD/MM/YYYY").format('YYYY-MM-DD'),
        NETO_ENTRA: netoValue,
        NO_GRAVADO_ENTRA: noGravadoValue,
        EXENTO_ENTRA: exentoValue,
        IVA_ENTRA: ivaValue,
        IMPUESTO_ENTRA: impuestoValue,
        COD_CONDICION_VENTA: $("#ddlCondVenta").val() || undefined,
        COD_LISTA_PRECIO_ARTICULO: $("#ddlListaPrecios").val() || undefined,
        CATEGORIA_IVA: $("#txtCatIva").val() || undefined,
        MODALIDAD_PAGO: condicionVentaComprobante || undefined,
        COD_VENDEDOR: $("#ddlVendedor").val() ? parseInt($("#ddlVendedor").val()) : undefined,
        COD_MEDIO_COBRO: undefined,
        COD_COMERCIALIZADORA: ddlComercializa > 0 ? parseInt(ddlComercializa) : undefined,
        COD_CAMPANIA_VENTA: $("#ddlCampania").val() ? parseInt($("#ddlCampania").val()) : undefined,
        COD_MONEDA: dsCondicionVenta.length > 0 && dsCondicionVenta[0].COD_MONEDA.toString() != ""
            ? parseInt(dsCondicionVenta[0].COD_MONEDA.toString()) : undefined,
        COD_SUCURSAL: $("#ddlSucursales").val() ? parseInt($("#ddlSucursales").val()) : undefined,
        OBSERVACIONES: $("#txtObservaciones").val(),
        CONCEPTO: $("#txtConcepto").val() || undefined,
        COD_PROPUESTA: $("#COD_PROPUESTA").val() || undefined,
        COD_SERVICIO_SEPELIO: $("#COD_SERVICIO_SEPELIO").val() || undefined,
        COD_CONFIGURACION: $("#COD_CONFIGURACION").val() || undefined
    };

    // Campos específicos para México
    if (existePrecompilador("PRJ_MEXICO")) {
        dataComp.COD_CFDI_FORMA_PAGO = $("#selFormaPago").val() || undefined;
        dataComp.COD_USO_CFDI = $("#selFacturaMx").val() || undefined;
    }

    return { dataComp, dsCondicionVenta, incluyeImpuestos };
}

function grabarEncabezadoComprobante(dataComp) {
    let dsComprobante = CallWebService('PROC_GRABAR_SEMICOMPROBANTE_JK3', dataComp);

    if (!dsComprobante) {
        BSAlert('Ocurrió un error desconocido al intentar grabar el encabezado del comprobante. El let devolvió table null.');
        return false;
    }

    if (dsComprobante.length == 0) {
        BSAlert('Ocurrió un error desconocido al intentar grabar el encabezado del comprobante. La cantidad de filas devueltas es 0.');
        return false;
    }

    if (parseInt(dsComprobante[0].RESULTADO.toString()) != 1) {
        BSAlert(dsComprobante[0].MENSAJE_ERROR.toString());
        return false;
    }

    return true;
}

function grabarDetallesComprobante(nroComprobante, incluyeImpuestos) {
    // Obtener categoría IVA del cliente
    let codCatIVA = -1;
    if ($("#txtCodigoCliente").val()) {
        let dsClienteComprob = CallWebService('PROC_GET_CLIENTES_X_CODIGO', {
            COD_CLIENTE_ENTRADA: $("#txtCodigoCliente").val()
        });

        if (dsClienteComprob && dsClienteComprob[0].COD_CAT_IVA.toString().trim() != "") {
            codCatIVA = parseInt(dsClienteComprob[0].COD_CAT_IVA.toString().trim());
        }
    }

    // Procesar cada artículo de la grilla
    let GrillaArticulos = FuncionesGrillas.data('TABDETALLE').filas;
    for (var i = 1; i < GrillaArticulos.length; i++) {
        let item = GrillaArticulos[i];

        // Preparar datos del item
        let datoscargasemi = {
            COD_TALONARIO: Talonario_SinJS.getCodTalonario(),
            NRO_COMPROBANTE: nroComprobante,
            COD_ARTICULO: item.COD_ARTICULO,
            TOTAL: TipoCompUrl != "Transferencia" ? item.PRECIO_LISTA * item.COTIZACION : item.PRECIO_LISTA,
            COD_PROPUESTA: -1,
            CANTIDAD: item.CANTIDAD,
            CANTIDAD_ENTREGADA: item.CANTIDAD_ENTREGADA,
            CANTIDAD_DEVUELTA: item.CANTIDAD_DEVUELTA,
            COD_CAT_IVA: codCatIVA,
            COD_DEPOSITO_EGRESO: $("#ddlDepositoEgreso").val() || undefined,
            COD_DEPOSITO_INGRESO: $("#ddlDepositoIngeso").val() || undefined,
            LOTE: item.EXCLUIR_LOTE ? item.LOTE.slice(0, -1) : item.LOTE,
            COD_UNIDAD_FRACCION: item.COD_UNIDAD_FRACCION || undefined,
            FECHA_VENCIMIENTO: item.FECHA_VENCIMIENTO || undefined,
            INCLUYE_IMPUESTO: incluyeImpuestos ? 1 : 0
        };

        // Grabar detalle del item
        let dsComprobante = CallWebService('PROC_INSERT_SEMI_DET_COMP_ALI', datoscargasemi);

        if (!dsComprobante || dsComprobante.length == 0) {
            BSAlert('Ocurrió un error al intentar grabar el detalle del comprobante (fila ' + (i + 1) + ').');
            return false;
        }

        if (parseInt(dsComprobante[0].RESULTADO.toString()) != 1) {
            BSAlert(dsComprobante[0].MENSAJE_ERROR.toString());
            return false;
        }

        // Procesar descuentos y recargos si existen
        if (!procesarDescuentosRecargos(item, i, nroComprobante)) {
            return false;
        }
    }

    return true;
}

function procesarDescuentosRecargos(item, index, nroComprobante) {
    if (!item.DESC_REC_IMPORTE || parseFloat(item.DESC_REC_IMPORTE.toString().trim()) === 0) {
        return true;
    }

    let esDescuento = item.DESC_REC_TEXTO === 'Descuento';
    let importe = item.TIPO === 'Importe'
        ? parseFloat(item.DESC_REC_IMPORTE)
        : (parseFloat(item.DESC_REC_IMPORTE) * parseFloat(item.SUBTOTAL) / 100);

    let codCatIVA = $("#_ses_CodCatIva").val() || 0; // función que define tu lógica

    // Datos comunes para ambos casos
    let datosComunes = {
        COD_TALONARIO: Talonario_SinJS.getCodTalonario(),
        NRO_COMPROBANTE: nroComprobante,
        ORDEN_DET: index + 1,
        TOTAL: importe,
        COD_CAT_IVA: codCatIVA,
        COD_ARTICULO_REFERENCIA: item.COD_ARTICULO
    };

    if (esDescuento) {
        let codCatDescuento = obtenerCategoriaDescuento(item.COD_ARTICULO);
        if (codCatDescuento === -1) return false;

        let datosDescuento = {
            ...datosComunes,
            COD_CAT_DESCUENTO: codCatDescuento
        };

        let resp = CallWebService('PROC_SET_SEMI_DET_COMPROB_DESC', datosDescuento);
        return validarRespuestaServicio(resp, 'descuento');

    } else {
        let codCatRecargo = obtenerCategoriaRecargo(item.COD_ARTICULO);
        if (codCatRecargo === -1) return false;

        let datosRecargo = {
            ...datosComunes,
            COD_CAT_RECARGO_ENTRA: codCatRecargo
        };

        let resp = CallWebService('PROC_SET_SEMI_DET_COMPROB_RECAR', datosRecargo);
        return validarRespuestaServicio(resp, 'recargo');
    }
}

function obtenerCategoriaDescuento(codArticulo) {
    if (!codArticulo) {
        BSAlert('Error. No se pudo obtener el código de artículo para grabar el descuento.');
        return -1;
    }

    let codListaPrecio = parseInt($("#ddlListaPrecios").val().toString());
    let dsArticuloDescuento = CallWebService('PROC_GET_PRECIO_ART_X_LISTA', {
        COD_ARTICULO_IN: codArticulo,
        COD_LISTA_PRECIO_IN: codListaPrecio
    });

    if (!dsArticuloDescuento || dsArticuloDescuento.length == 0) {
        BSAlert('Ocurrió un error al intentar grabar los descuentos.');
        return -1;
    }

    if (!dsArticuloDescuento[0].COD_CAT_DESCUENTO) {
        BSAlert('Error. El artículo no tiene configurada la categoría de descuento.');
        return -1;
    }

    return parseInt(dsArticuloDescuento[0].COD_CAT_DESCUENTO.toString().trim());
}

function obtenerCategoriaRecargo(codArticulo) {
    if (!codArticulo) {
        BSAlert('Error. No se pudo obtener el código de artículo para grabar el recargo.');
        return -1;
    }

    let dsArticuloDescuento = CallWebService('PROC_GET_ARTICULOS_X_CODIGO', {
        COD_ARTICULO_ENTRA: codArticulo
    });

    if (!dsArticuloDescuento || dsArticuloDescuento.length == 0) {
        BSAlert('Ocurrió un error al intentar grabar los recargos.');
        return -1;
    }

    if (!dsArticuloDescuento[0].COD_CAT_RECARGO_VENTA) {
        BSAlert('Error. El artículo no tiene configurada la categoría de recargo.');
        return -1;
    }

    return parseInt(dsArticuloDescuento[0].COD_CAT_RECARGO_VENTA.toString().trim());
}

function validarRespuestaServicio(respuesta, tipo) {
    if (!respuesta || respuesta.length == 0) {
        BSAlert('Ocurrió un error al intentar grabar los datos en la tabla semi temporal para ' + tipo + '.');
        return false;
    }

    if (respuesta[0].RESULTADO.toString().trim() != "1") {
        BSAlert('Ocurrió un error al intentar grabar los datos: ' + respuesta[0].RESULTADO.toString().trim());
        return false;
    }

    return true;
}

function guardarTrabajoComprobante(nroComprobante) {
    return false; // Hasta que esté terminada la parte de registrar los trabajos
    let resp = CallWebService('PROC_GET_SEMITRABCOMP',
        {
            PCOD_TALONARIO: Talonario_SinJS.getCodTalonario(),
            PNRO_COMPROBANTE: nroComprobante,
            PTMP_DET_COMPROBANTES: "SEMI_DET_COMPROBANTES",
            PFILTRO_SEMI_TRABAJO: ($("#hdFiltroSemiTrabajo").val()) ? $("#hdFiltroSemiTrabajo").val() : undefined
        }
    );

    if (resp && resp.length >= 1) {
        $("#hdFiltroSemiTrabajo").val(resp[0].FILTRO_SEMI_TRABAJO);

        mostrarTrabajoComprobante();

        $('#modalTrabajosComprobante').modal({
            backdrop: 'static',
            keyboard: false
        });
        return true;
    } else {
        return false;
    }
}

function mostrarTrabajoComprobante() {
    WebserviceJKMT.Ejecutar("PROC_GET_SEMITRABCOMP_JK3",
        {
            P_FILTRO_SEMI_TRABAJO: $("#hdFiltroSemiTrabajo").val()
        },
        function (resultados) {
            if (resultados[0].RESULTADO == 1) {

                FuncionesGrillas.llenarGrilla("grillaTrabajos", resultados)
            } else {
                BSAlert(resultados[0].MENSAJE_ERROR);
            }
        },
        function (error) {
            alert(error);
        }, false
    );
}

function asociarDetalleTrabajoComprobante(strOrdenes, codPropuesta, codParcela, codServicioSepelio) {
    WebserviceJKMT.Ejecutar("PROC_UPD_SEMITRABCOMP",
        {
            FILTRO: $("#hdFiltroSemiTrabajo").val(),
            P_ORDEN: strOrdenes,
            P_COD_PROPUESTA: codPropuesta || undefined,
            P_COD_PARCELA: codParcela || undefined,
            P_COD_SERVICIO_SEPELIO: codServicioSepelio || undefined
        },
        function (resultados) {
            if (resultados[0].RESULTADO == 1) {
                mostrarTrabajoComprobante();
            } else {
                BSAlert(resultados[0].MENSAJE_ERROR);
            }
        },
        function (error) {
            alert(error);
        }, false
    );
}

function manejarCondicionesPago(dsCondicionVenta, nroComprobante) {

    if (!dsCondicionVenta || dsCondicionVenta.length == 0) {
        BSAlert('Ocurrió un error al intentar obtener la modalidad de pago.');
        return;
    }

    let modalidadPago = dsCondicionVenta[0].MODALIDAD_PAGO.toString();

    estructuraEmisionDeFactura = {};
    estructuraEmisionDeFactura.FechaEmision = moment($("#ucFechaEmision").val(), "DD/MM/YYYY").format('YYYY-MM-DD'); //ucFechaEmision.Text;
    estructuraEmisionDeFactura.CondicionDeVenta = parseInt($("#ddlCondVenta").val());

    // ACTUALIZADO: Nueva referencia al campo total
    let totalValue = $("#IMPORTE_TOTAL").val() ? $("#IMPORTE_TOTAL").val().trim() : "0";

    let totalNumerico = parseFloat(totalValue) || 0;
    estructuraEmisionDeFactura.ImporteTotal = parseFloat($("#IMPORTE_TOTAL").val());

    estructuraEmisionDeFactura.CodTalonario = Talonario_SinJS.getCodTalonario();
    estructuraEmisionDeFactura.NroComprobante = nroComprobante;
    estructuraEmisionDeFactura.CodCliente = parseInt($("#txtCodigoCliente").val().trim());
    estructuraEmisionDeFactura.CondicionIVA = $("#txtCatIva").val().trim();
    estructuraEmisionDeFactura.Comercializadora = $("#ddlComercializa").val().trim();
    $("#COD_NRO_SEMI").val(nroComprobante);

    if (modalidadPago == 'Cuenta Corriente' && TipoCompUrl != "Nota de crédito") {
        CargarDatosGenerales();
        $('#MODALCUOTA').modal({
            backdrop: 'static',
            keyboard: false
        });
    } else if (modalidadPago == 'Contado') {
        //Evaluar si se eligio un modelo, caso contrario continuar
        //Hacer una funcion que guarde directamente en la semi

        if ($("#selMovFondoModelo").val() !== "0") {
            WebserviceJKMT.Ejecutar("PROC_INS_MOV_FONDO_MODELO",
                {
                    COD_MOVIMIENTO_FONDO_MODELO_E: $("#selMovFondoModelo").val(),
                    COD_USUARIO_E: _cod_usuario,
                    TOTAL_E: totalNumerico.toFixed(2),
                    FECHA_E: moment($("#ucFechaEmision").val(), "DD/MM/YYYY").format("YYYY-MM-DD"),
                    CONCEPTO_E: $("#txtConcepto").val(),
                    MODULO_E: _modulo,
                    COD_CLIENTE_E: parseInt($("#txtCodigoCliente").val().trim()),
                },
                function (resultados) {
                    if (resultados[0].RESULTADO == 0) {
                        BSAlert(resultados[0].MENSAJE_ERROR);
                        return;
                    }
                    continuarMovimientoFondoInterno(resultados[0].COD_MOVIMIENTO_FONDO);
                },
                function (error) {
                    alert(error)
                }, true
            );
        } else {
            manejarPagoContado(nroComprobante);
        }

    } else {
        finalizarComprobante(nroComprobante);
    }
}

function manejarPagoContado() {
    // ACTUALIZADO: Obtener el valor del nuevo campo total
    let totalValue = $("#IMPORTE_TOTAL").val() ? $("#IMPORTE_TOTAL").val().trim() : "0";
    //let totalNumerico = parseFloat(formatearNumero(totalValue)) || 0;
    let totalNumerico = parseFloat(totalValue) || 0;
    let movFondo = {
        AbreDesdeOtroForm: true,
        COD_CLIENTE: parseInt($("#txtCodigoCliente").val().trim()),
        COD_USUARIO_CAJA: _usuario.COD_USUARIO_CAJA,
        TIPO_COMPROBANTE_ENTRA: "Cobro",
        COD_TIPO_COMPROBANTE_ASOC_ENTRA: $("#DDListTiposComprobantes").val(),
        MODULO: _modulo,
        FECHA: moment($("#ucFechaEmision").val(), "DD/MM/YYYY").format("YYYY-MM-DD"),
        HabilitarFecha: true,
        SALDO_HABER: totalNumerico.toFixed(2),
        Total: totalNumerico.toFixed(2),
        FUNCION_DESPUES_GUARDAR: 'continuarMovimientoFondoGuardado',
        FUNCION_CANCELAR: 'cancelarMovimientoFondo'
    };

    WebserviceJKMT.Sesion.guardar('MOVIMIENTO_FONDO', JSON.stringify(movFondo),
        function (resultado) {
            $('#iframe_movfondo').attr('src', '/abm/movimientosfondosV2?modoabm=1');
            $("#MODAL_MOV_FONDOS").modal("show");
        },
        function (error) {
            BSAlert(error);
        });
}

function cancelarMovimientoFondo() {
    $("#MODAL_MOV_FONDOS").modal("hide");
}

function finalizarComprobante(nroComprobante) {
    let param = {
        COD_TALONARIO: Talonario_SinJS.getCodTalonario(),
        NRO_COMPROBANTE: nroComprobante || Talonario_SinJS.getNroComprobante()
    };

    let dsComprobante = CallWebService("PROC_GRABAR_CBTE_DESDE_SEMI", param);

    if (!dsComprobante || dsComprobante.length == 0) {
        BSAlert('Ocurrió un error al intentar grabar el comprobante.');
        return;
    }

    if (dsComprobante[0].RESULTADO.toString() != "1") {
        BSAlert('Error al grabar el comprobante: ' + dsComprobante[0].MENSAJE_ERROR.toString());
        return;
    }

    let nroComprobanteFinal = dsComprobante[0].NRO_COMPROBANTE_GEN.toString().trim() || nroComprobante;

    // Ajustar stock según el tipo de comprobante
    const codTalonario = Talonario_SinJS.getCodTalonario();
    switch (TipoCompUrl) {
        case "Egreso de stock":
            AjusteStock(codTalonario, nroComprobanteFinal, 0); // Solo egreso
            break;
        case "Ingreso de stock":
            AjusteStock(codTalonario, nroComprobanteFinal, 1); // Solo ingreso
            break;
        case "Transferencia":
            AjusteStock(codTalonario, nroComprobanteFinal, 0); // Egreso
            AjusteStock(codTalonario, nroComprobanteFinal, 1); // Ingreso
        case "Presupuesto":
            if (cod_Reclamo) {
                asociarPresupuestoAReclamo(cod_Reclamo, codTalonario, nroComprobanteFinal);
            }
            break;
    }

    // Generar asiento contable si es necesario
    if ($("#ddlAsiento").val() !== "") {
        generarAsiento(Talonario_SinJS.getCodTalonario(), nroComprobanteFinal, $("#ddlAsiento").val());
    }

    // Generar Cobertura 
    if ($("#COD_COBERTURA").val()) {
        generarCobertura(Talonario_SinJS.getCodTalonario(), nroComprobanteFinal, $("#COD_COBERTURA").val());
    }

    mostrarReporteComprobante(Talonario_SinJS.getCodTalonario(), nroComprobanteFinal);

}

function asociarPresupuestoAReclamo(codReclamo, codTalonario, nroComprobante) {
    let param = {
        P_COD_RECLAMO: codReclamo,
        P_COD_TALONARIO: codTalonario,
        P_NRO_COMPROBANTE: nroComprobante
    };
    const dsAsociacion = CallWebService("PROC_ASOC_PRESUPUESTO_RECLAMO", param);
    if (!dsAsociacion || dsAsociacion.length == 0) {
        BSAlert('Ocurrió un error al intentar asociar el presupuesto al reclamo.');
        return;
    }
}

async function continuarMovimientoFondoGuardado() {
    $("#MODAL_MOV_FONDOS").modal("hide");
    let dsmF = Session("movFondo");
    movFondo = JSON.parse(dsmF);
    if (!movFondo.COD_MOVIMIENTO_FONDO) {
        BSAlert("Ocurrió un error en la grabación. El código de movimiento de fondo no puede ser negativo.");
        return
    }
    let datos = {
        COD_TALONARIO: Talonario_SinJS.getCodTalonario(),
        NRO_COMPROBANTE: $("#COD_NRO_SEMI").val() || Talonario_SinJS.getNroComprobante(),
        COD_MOVIMIENTO_FONDO_ENTRA: movFondo.COD_MOVIMIENTO_FONDO
    };
    let ds = await CallWebServiceLocal("PROC_GRABAR_CBTE_DESDE_SEMI", datos);
    if (ds) {
        if (ds.length > 0) {
            Session("_ses_NRO_COMPROBANTE_FC", ds[0].NRO_COMPROBANTE_GEN);
            nroComprobante = ds[0].NRO_COMPROBANTE_GEN.toString().trim();

            if ($("#ddlAsiento").val() !== "") {
                await generarAsiento(Talonario_SinJS.getCodTalonario(), nroComprobante, $("#ddlAsiento").val());
            }

            // Generar Cobertura 
            if ($("#COD_COBERTURA").val()) {
                generarCobertura(Talonario_SinJS.getCodTalonario(), nroComprobante, $("#COD_COBERTURA").val());
            }

            mostrarReporteComprobante(Talonario_SinJS.getCodTalonario(), nroComprobante, movFondo.COD_MOVIMIENTO_FONDO);

        }
        else {
            BSAlert('Ocurrió un error al letentar grabar la imputación. El dataSet no devolvió filas.');
            return;
        }
    }
    else {
        BSAlert('Ocurrió un error al letentar grabar la imputación. El dataSet no devolvió tabla.');
        return;
    }
}

// Qué hacer al terminar TODO el proceso de emisión (contado, crédito/cuenta corriente
// o movimientos de stock, todos convergen acá vía mostrarReporteComprobante): si la
// pantalla se abrió con ?cod_servicio=... por URL, se vuelve al formulario anterior
// en vez de recargar esta misma pantalla.
function finalizarPantallaComprobante() {
    if (urlRetorno) {
        location.href = urlRetorno;
    } else {
        location.reload(true);
    }
}

async function mostrarReporteComprobante(codTalonarionew, nroComprobantenew, codMovimientoFondo = undefined) {
    let mensaje = "El proceso fue realizado con éxito";
    let mensajes = [];

    // Ticket 75132 - 2026-10-30: se entrega la factura y, si hubo cobro de contado, también el
    // Recibo de Caja, cada uno según MOSTRAR y DESTINO_IMPRESION de su propio talonario.
    let pedidos = [{ COD_TALONARIO: codTalonarionew, NRO_COMPROBANTE: nroComprobantenew }];
    if (codMovimientoFondo) {
        pedidos.push({ COD_MOVIMIENTO_FONDO: codMovimientoFondo });
    }

    for (let i = 0; i < pedidos.length; i++) {
        WebserviceJKMT.Ejecutar("PROC_GET_FORMATO_COMPROBANTE", pedidos[i],
            function (resultados) {
                if (resultados && resultados.length > 0) {
                    entregarComprobanteSegunDestino(resultados[0], mensajes);
                }
            },
            function (error) {
                BSAlert(error);
            }, false
        );
    }

    if (mensajes.length > 0) {
        mensaje += "<br>" + mensajes.join("<br>");
    }
    mostrarMensajeExitoConfirma(mensaje, () => finalizarPantallaComprobante());

    // Ticket 75132 - 2026-10-30: versión anterior, solo mostraba la factura e ignoraba codMovimientoFondo.
    // WebserviceJKMT.Ejecutar("PROC_GET_FORMATO_COMPROBANTE",
    //     {
    //         COD_TALONARIO: codTalonarionew,
    //         NRO_COMPROBANTE: nroComprobantenew
    //     },
    //     function (resultados) {
    //         if (resultados[0].RESULTADO == "0") {
    //             //BSAlert(resultados[0].MENSAJE_ERROR);
    //             mensaje += "<br>" + resultados[0].MENSAJE_ERROR
    //             mostrarMensajeExitoConfirma(mensaje, () => finalizarPantallaComprobante());
    //             return;
    //         }
    //         ReporteJKMT.stimulsoft(resultados[0].REPORTE_JK3, JSON.parse(resultados[0].JSON_PARAMETROS), '', false);
    //         mostrarMensajeExitoConfirma(mensaje, () => finalizarPantallaComprobante());
    //     },
    //     function (error) {
    //         alert(error);
    //     }, false
    // );
    /*
        try {
            // Intentar obtener el primer reporte
            let dtReporte = await obtenerReporte({
                COD_TALONARIO: codTalonarionew,
                NRO_COMPROBANTE: nroComprobantenew
            });
    
            if (!dtReporte || !dtReporte.reporte) {
                mensaje = "<br>No existe un Formato de impresión asociado al talonario.";
                mostrarMensajeExitoConfirma(mensaje, () => location.reload(true));
                return;
            }
    
            // Mostrar el primer reporte y continuar luego del cierre
            mostrarReporte(dtReporte.reporte, dtReporte.parametros, async function () {
                if (!codMovimientoFondo) {
                    mostrarMensajeExitoConfirma(mensaje, () => location.reload(true));
                    return;
                }
    
                try {
                    // Intentar obtener el segundo reporte (movimiento de fondo)
                    let dtReporteFondo = await obtenerReporte({ COD_MOVIMIENTO_FONDO: codMovimientoFondo });
    
                    if (!dtReporteFondo || !dtReporteFondo.reporte) {
                        mensaje += "<br>No existe un Formato de impresión asociado al talonario de movimiento de fondo.";
                        mostrarMensajeExitoConfirma(mensaje, () => location.reload(true));
                        return;
                    }
    
                    // Mostrar el segundo reporte y luego el mensaje final
                    mostrarReporte(dtReporteFondo.reporte, dtReporteFondo.parametros, function () {
                        mostrarMensajeExitoConfirma(mensaje, () => location.reload(true));
                    });
    
                } catch (errorFondo) {
                    console.error("Error al obtener o mostrar el reporte de movimiento de fondo:", errorFondo);
                    mensaje += `<br>Ocurrió un error al generar el reporte del movimiento de fondo: ${errorFondo.message || errorFondo}`;
                    mostrarMensajeError(mensaje);
                }
            });
    
        } catch (errorPrincipal) {
            console.error("Error al obtener o mostrar el primer reporte:", errorPrincipal);
            mensaje = `Ocurrió un error al generar el comprobante:<br>${errorPrincipal.message || errorPrincipal}`;
            mostrarMensajeError(mensaje);
        }
        */
}

async function obtenerReporte(param) {
    if (param && Object.keys(param).length === 0) {
        return null;
    }

    const dtReport = await CallWebServiceLocal("PROC_GET_FORMATO_COMPROBANTE", param);

    if (!dtReport || !dtReport[0]) {
        return null;
    }

    const { REPORTE_JK3, JSON_PARAMETROS } = dtReport[0];

    let parametrosReporte = {};
    try {
        const jsonFix = JSON_PARAMETROS.replace(/'([^']*)'/g, '"$1"');
        parametrosReporte = JSON.parse(jsonFix);
    } catch (error) {
        console.error("Error al parsear JSON_PARAMETROS:", error);
        return null;
    }

    return {
        reporte: REPORTE_JK3,
        parametros: parametrosReporte
    };
}


function ContinuarConReport() {
    let dsEmp = CallWebService("PROC_GET_TALONARIO_X_CODIGO", { COD_TALONARIO_ENTRA: Talonario_SinJS.getCodTalonario() })[0];
    let cod_formato_impresion = "";
    datos = {
        COD_TALONARIO_ENTRA: Talonario_SinJS.getCodTalonario(),
        NRO_COMPROBANTE_ENTRA: Session("_ses_NRO_COMPROBANTE_FC")
    };
    Session("Last_Report", JSON.stringify(datos));
    Session("PRINCIPAL_Report", dsEmp.PRINCIPAL);

    if (existePrecompilador("PRJ_PROMED")) {
        if (dsEmp.FACTURA_ELECTRONICA == "1") {
            MostrarReporte('Factura_Electronica_Py_Ticket', datos);
        } else {
            MostrarReporte('Factura_Promed_Ticket', datos);
        }
    } else {
        parametros = {
            PCOD_TALONARIO_ENT: Talonario_SinJS.getCodTalonario(),
            PNRO_COMPROBANTE_ENT: Session("_ses_NRO_COMPROBANTE_FC"),
            COD_TALONARIO_ENTRA: Talonario_SinJS.getCodTalonario(),
            NRO_COMPROBANTE_ENTRA: Session("_ses_NRO_COMPROBANTE_FC")
        };

        WebserviceJKMT.Ejecutar("PROC_GET_TALONARIO_X_CODIGO_JK3",
            {
                COD_TALONARIO_ENTRA: Talonario_SinJS.getCodTalonario()
            },
            function (resultados) {
                if (resultados[0].COD_FORMATO_IMPRESION_WEB3 == null) {
                    BSAlert("El talonario seleccionado no tiene formato impresion.");
                    return false;
                } else {
                    cod_formato_impresion = resultados[0].COD_FORMATO_IMPRESION_WEB3;
                }
            },
            function (error) {
                alert(error);
            }, false
        );

        let nombre_reporte = "";
        if (cod_formato_impresion !== "") {
            WebserviceJKMT.Ejecutar("PROC_GET_FORMATO_IMP_X_COD_JK3",
                {
                    COD_FORMATO_IMPRESION_ENTRA: cod_formato_impresion
                },
                function (resultados) {
                    if (resultados.length > 0) {
                        if (resultados[0].REPORTE_JK3) {
                            nombre_reporte = resultados[0].REPORTE_JK3;
                        }
                    }
                },
                function (error) {
                    alert(error);
                }, false
            );
        }

        if (nombre_reporte == "") {
            BSAlert("No existe un reporte asociado al formato");
            return;
        } else {
            MostrarReporte(nombre_reporte, parametros);
        }
    }
}

function MostrarReporte(Reporte, parametros) {

    $(".spinner2").show();
    parametros._nombreReporte_ = Reporte;
    parametros.folder = "others";
    parametros.codUsuario = _cod_usuario;
    WebapiJKMT.llamada({
        destino: "webservice",
        controlador: "stimulsoft",
        metodo: "getreportpdf",
        asincrono: false,
        tipo: "post",
        mime: 'application/x-www-form-urlencoded; charset=ISO-8859-1',
        data: parametros,
        completado: function (resultado, tipo) {
            rutapdf = WebapiJKMT.webservice + "/" + resultado.URL;
            var left = ($(window).width() / 2) - (900 / 2),
                top = ($(window).height() / 2) - (600 / 2),
                popup = window.open(rutapdf, "Saldos Valorizados", "width=900, height=600, top=" + top + ", left=" + left)
            $(".spinner2").hide();
            //javascript: window.open(rutapdf);
            //llamada al webservice del procedure que agrega este contrato en los contrados auditados
        },
        error: function (error) {
            BSAlert(error);
            $(".spinner2").hide();
        }
    });
}

// Ticket 75132 - 2026-10-30: entrega un comprobante emitido según la fila de PROC_GET_FORMATO_COMPROBANTE.
// MOSTRAR = 0 (destino del talonario que no se muestra al emitir, p. ej. impresora fiscal): no hace nada
// ni avisa. Sin MOSTRAR (SP anterior) se toma como 1. RESULTADO = 0: acumula el mensaje de error.
function entregarComprobanteSegunDestino(fila, mensajes) {
    if (String(fila.MOSTRAR) === "0") {
        return;
    }
    if (String(fila.RESULTADO) === "0") {
        mensajes.push(fila.MENSAJE_ERROR);
        return;
    }

    let reporte = fila.REPORTE_JK3.toString().trim();
    let parametros = JSON.parse(fila.JSON_PARAMETROS);
    let destino = fila.DESTINO_IMPRESION ? fila.DESTINO_IMPRESION.toString().trim() : "";

    switch (destino) {
        case "Impresora":
            parametros._nombreReporte_ = reporte;
            imprimirReporteServidor(parametros);
            break;
        case "Archivo":
            MostrarReporte(reporte, parametros);
            break;
        default:
            ReporteJKMT.stimulsoft(reporte, parametros, '', false);
            break;
    }
}

// Ticket 75132 - 2026-10-30: destino Impresora. Genera el PDF en el servidor y abre el diálogo de
// impresión desde un iframe oculto (misma mecánica que ImprimirReporte de Ver Comprobantes).
function imprimirReporteServidor(parametros) {
    $(".spinner2").show();
    WebapiJKMT.llamada({
        destino: "webservice",
        controlador: "stimulsoft",
        metodo: "getreportpdf",
        asincrono: false,
        tipo: "post",
        mime: 'application/x-www-form-urlencoded; charset=ISO-8859-1',
        data: parametros,
        completado: function (resultado, tipo) {
            let rutaPdf = WebapiJKMT.webservice + "/" + resultado.URL;
            let iframe = $("<iframe>", { src: rutaPdf }).css("display", "none");

            iframe.on("load", function () {
                setTimeout(function () {
                    try {
                        iframe[0].contentWindow.focus();
                        iframe[0].contentWindow.print();
                    } catch (error) {
                        BSAlert("Error al intentar imprimir: " + error.message);
                    }
                    setTimeout(function () {
                        iframe.remove();
                        $(".spinner2").hide();
                    }, 1000);
                }, 1000);
            });
            iframe.on("error", function () {
                BSAlert("Error al cargar el PDF para impresión");
                iframe.remove();
                $(".spinner2").hide();
            });

            $("body").append(iframe);
        },
        error: function (error) {
            BSAlert(error);
            $(".spinner2").hide();
        }
    });
}
//endregion

function FramPC_ContinuarDespuesDePlanDeCuotas(CodCredito) {
    if (CodCredito == -1) {
        BSAlert('Ocurrió un error en la generación de crédito. Verifique los datos.');
        //ltlJScript.Text = cFunciones.MessageBoxAceptar("Error", "Ocurrió un error en la generación de crédito. Verifique los datos.", "");
        return;
    }
    else
        if (CodCredito == 0) {
            BSAlert('La grabación se canceló.');
            //ltlJScript.Text = cFunciones.MessageBoxAceptar("Información", "La grabación se canceló.", "");
            return;
        }
        else {
            // grabar en tablas reales el comprobante.
            var nroComprobante = $("#COD_NRO_SEMI").val() || _nroComprobanteEmisionFactura;
            if (nroComprobante == null)
                nroComprobante = Talonario_SinJS.getNroComprobante();
            var param = {
                COD_TALONARIO: Talonario_SinJS.getCodTalonario(),
                NRO_COMPROBANTE: nroComprobante,
                COD_CREDITO_ENTRA: CodCredito,
                COD_MOVIMIENTO_FONDO_ENTRA: -1
            }

            //DataSet dsComprobante = comprobante.GrabarComprobanteDesdeSemiTemporal(ucTalonario_SinJS.getCodTalonario(), nroComprobante, CodCredito);
            var dsComprobante = CallWebService("PROC_GRABAR_CBTE_DESDE_SEMI", param);
            if (dsComprobante) {
                if (dsComprobante.length > 0) {
                    if (dsComprobante[0].RESULTADO.toString() == "1") {
                        if (dsComprobante[0].NRO_COMPROBANTE_GEN.toString().trim() != "")
                            nroComprobante = dsComprobante[0].NRO_COMPROBANTE_GEN.toString().trim();

                        //SI #ddlAsiento TIENE VALOR
                        if ($("#ddlAsiento").val() !== "") {
                            generarAsiento(Talonario_SinJS.getCodTalonario(), nroComprobante, $("#ddlAsiento").val());
                        }

                        // Generar Cobertura 
                        if ($("#COD_COBERTURA").val()) {
                            generarCobertura(Talonario_SinJS.getCodTalonario(), nroComprobante, $("#COD_COBERTURA").val());
                        }
                        // var resultado = "";
                        // if (resultado != "") {
                        //     BSAlert('Error al generar el archivo xml.');
                        // }
                        // else {
                        //     facturaElectronicaGenerada = true;
                        //     BSAlert('Grabación del comprobante realizada con éxito.',);
                        //     // actualizo el stock
                        // }
                        const cod_talonario = Talonario_SinJS.getCodTalonario();
                        $('#MODALCUOTA').modal("hide");
                        mostrarReporteComprobante(cod_talonario, nroComprobante);
                        return;
                    }
                    else {
                        BSAlert('Error', 'Ocurrió un error al intentar grabar el comprobante. " + dsComprobante.Tables[0].Rows[0]["MENSAJE_ERROR"].ToString() + "');
                        //ltlJScript.Text = cFunciones.MessageBoxAceptar("", "Ocurrió un error al intentar grabar el comprobante. " + dsComprobante.Tables[0].Rows[0]["MENSAJE_ERROR"].ToString(), "");
                        return;
                    }
                }
                else {
                    BSAlert('Error', 'Ocurrió un error al intentar grabar el comprobante. El dataSet no devolvió filas.');
                    //ltlJScript.Text = cFunciones.MessageBoxAceptar("Error", "Ocurrió un error al intentar grabar el comprobante. El dataSet no devolvió filas.", "");
                    return;
                }
            }
            else {
                BSAlert('Error', 'Ocurrió un error al intentar grabar el comprobante. El dataSet devolvió Table null.');
                //ltlJScript.Text = cFunciones.MessageBoxAceptar("Error", "Ocurrió un error al intentar grabar el comprobante. El dataSet devolvió Table null.", "");
                return;
            }
        }
}

function PrepararControlesParaProximaFactura() {
    Talonario_SinJS.PrepararSiguienteNumeroAEmitir(Talonario_SinJS.getCodTalonario());
    // objGrillaArticulos.LimpiarGrilla(GrillaArticulos);
    // Session["objGrillaArticulos"] = objGrillaArticulos;
    //PanelFacturacion.Visible = false;
    //InicializarTotales();
}

function ContinuarConReporteFacturaVentas() {
    //         int CodTalonario = -1;
    //         string nroComprobante = "";
    // if (Session["_ses_COD_TALONARIO"] != null)
    //     CodTalonario = (int)Session["_ses_COD_TALONARIO"];

    // if (Session["_ses_NRO_COMPROBANTE"] != null)
    //     nroComprobante = (string)Session["_ses_NRO_COMPROBANTE"];

    // try {
    //     if (CodTalonario <= 0) {
    //         cFunciones.MessageBoxAceptar_SM(Page, "Información", "El código de talonario no es válido. Debe ser mayor a cero. No se puede cargar el reporte.", "");
    //         return;
    //     }

    //     if (nroComprobante.Trim() == "") {
    //         cFunciones.MessageBoxAceptar_SM(Page, "Información", "El número de comprobante no es válido. Debe ser distinto de vacío. No se puede cargar el reporte.", "");
    //         return;
    //     }

    //             DataTable dt = new DataTable();
    //             cTalonario talonario = new cTalonario();
    //     dt = talonario.getTalonarioXCodigo(CodTalonario).Tables[0];

    //             int cod_formato_impresion = 0;

    //     if (dt.Rows.Count > 0) {
    //         if ((dt.Rows[0]["DESTINO_IMPRESION"].ToString() == cDominio.K_TIMP_PANTALLA) && (dt.Rows[0]["VISTA_PREVIA"].ToString() == "1")) {
    //             if (dt.Rows[0]["COD_FORMATO_IMPRESION"].ToString() != "")
    //                 cod_formato_impresion = int.Parse(dt.Rows[0]["COD_FORMATO_IMPRESION"].ToString());

    //                     cImpresion impresion = new cImpresion();
    //             dt = impresion.Get_FormatoImpresion(cod_formato_impresion).Tables[0];

    //             if (dt.Rows.Count > 0) {
    //                 if (dt.Rows[0]["NOMBRE_REPORTE_WEB"].ToString() == "") {
    //                     cFunciones.MessageBoxAceptar_SM(Page, "Información", "El formato de impresión con código " + cod_formato_impresion + " no tiene parametrizado el formulario de reporte en la columna NOMBRE_REPORTE_WEB. Verifique los datos. No se puede cargar el reporte.", "");
    //                     return;
    //                 }

    //                 #region WForm_ReporteFacturaVenta.aspx
    //                 if (dt.Rows[0]["NOMBRE_REPORTE_WEB"].ToString() == "WForm_ReporteFacturaVenta.aspx") {
    //                             cComprobante comprobante = new cComprobante();
    //                             DataSet dst = comprobante.getComprobanteFacturaVentas(null, 0, CodTalonario, nroComprobante);

    //                     Session.Add("DataSetReporte", dst);
    //                     Session.Add("NombreReporte", "CR_Factura_Venta.rpt");
    //                     Session.Add("TituloReporte", "Reporte de Factura de venta");
    //                     Session.Add("FiltrosReporte", "");
    //                     /*if (Session["_CodEmpresa"] != null)
    //                        Session.Add("Codigo_Empresa", (int)Session["_CodEmpresa"]);
    //                     else*/
    //                     Session.Add("Codigo_Empresa", null);
    //                     cFunciones.AbrirVentanaModalJQuery_SM(Page, "fnAbrirReporteFacturaDeVenta();", 2);
    //                     Session.Add("_ses_COD_TALONARIO", null);
    //                     Session.Add("_ses_NRO_COMPROBANTE", null);
    //                 }
    //                 #endregion
    //             }
    //             else {
    //                 cFunciones.MessageBoxAceptar_SM(Page, "Error", "El dataset del formatos impresion del reporte no devolvió filas. No se puede cargar el reporte.", "");
    //                 return;
    //             }
    //         }
    //         else {
    //             cFunciones.MessageBoxAceptar_SM(Page, "Información", "El talonario con código " + CodTalonario + " no tiene parámetro DESTINO_IMPRESION en " + cDominio.K_TIMP_PANTALLA + ", o bien la vista previa no está habilitada. Verifique los datos. No se puede cargar el reporte.", "");
    //             return;
    //         }
    //     }
    //     else {
    //         cFunciones.MessageBoxAceptar_SM(Page, "Error", "El dataset del talonarios para el reporte no devolvió filas. COD_TALONARIO = " + CodTalonario + ". No se puede cargar el reporte.", "");
    //         return;
    //     }
    // }
    // catch (Exception ex)
    // {
    //     ScriptManager.RegisterStartupScript(this, typeof (Page), "Error", "MessageBoxAceptar('Error', 'Ocurrió un error al intentar levantar el reporte de impresión de factura de ventas. " + cMensaje.Preparar(ex.Message) + "', '');", true);
    //     return;
    // }
    // Session.Add("_ses_COD_TALONARIO", null);
    // Session.Add("_ses_NRO_COMPROBANTE", null);
}

function LimpiarControles() {
    FuncionesGrillas.limpiarGrilla('TABDETALLE');
    // $("#txtCodigoCliente").val('');
    // $("#txtCliente").val('');
    limpiarCliente();
    $("#_ses_CodCatIva").val('');
    $("#txtCatIva").val('');
    //$("#ucFechaEmision").val('');
    $("#txtConcepto").val('');
    Talonario_SinJS.LimpiarControles();

    // lblNroCheque.Visible = false;
    // lblAsociarCheque.Visible = false;
    // lblNroCheque.Text = "";
    // lblAsociarCheque.Text = "";

    // Session["SesCodChequeAsociado"] = null;
    // Session["SesNroChequeAsociado"] = null;
    // Session.Add("_ses_CodCatIva", null);

    $("#ddlPerfiles").val("");
    $("#ddlListaPrecios").val("");
    $("#ddlVendedor").val("");
    $("#ddlDepositoEgreso").val("");
    $("#ddlCondVenta").val("");
    $("#ddlAsiento").val("");
    $("#ddlSector").val("");
    $("#ddlDepositoEgreso").val("");
    $("#ddlComercializa").val("");
    $("#ddlCampania").val("");
    $("#ddlVendedor").val("");
    $("#ddlTransp").val("");
    $('#COD_COBERTURA').val("");

    //InicializarTotales();
}

function LimpiarFila(row) {
    let datosgrid = FuncionesGrillas.data('TABDETALLE').filas;
    datosgrid[row].COD_ARTICULO = "";
    datosgrid[row].COD_BARRA_PROVEEDOR = "";
    datosgrid[row].DESCRIPCION = "";
    datosgrid[row].CANTIDAD = "1";
    datosgrid[row].CANTIDAD_ENTREGADA = "1";
    datosgrid[row].CANTIDAD_DEVUELTA = "1";
    datosgrid[row].PRECIO_LISTA = "0";
    datosgrid[row].IMPORTE = "0";
    datosgrid[row].IVA_DISCRIMINADO = "";
    datosgrid[row].IMPUESTO_DISCRIMINADO = 0;
    datosgrid[row].SUBTOTAL = 0;
    datosgrid[row].DESC_REC_TEXTO = "Descuento";
    datosgrid[row].TIPO = 0;
    datosgrid[row].DESC_REC_IMPORTE = 0;
    datosgrid[row].TOTAL = "0";
    datosgrid[row].COD_DEPOSITO_INGRESO = $("#ddlDepositoIngeso").val() ? $("#ddlDepositoIngeso").val() : 0;
    datosgrid[row].COD_DEPOSITO_EGRESO = $("#ddlDepositoEgreso").val();
    datosgrid[row].CONDICION_IMPUESTO = "No gravado";
    datosgrid[row].NETO = "0";
    datosgrid[row].IVA_NO_DISCRIMINADO = "0";
    datosgrid[row].IMPUESTO_NO_DISCRIMINADO = "0";
    datosgrid[row].COMPUESTO = "";
    datosgrid[row].ORDEN_ASOCIADO_COMPUESTO = "";
    datosgrid[row].ORDEN_ASOCIADO = "";
    datosgrid[row].IMPORTE_MODIFICADO = "0";
    datosgrid[row].IMPRESO = "";
    datosgrid[row].LECTURA = "";
    datosgrid[row].OBSERVACIONES = "";
    datosgrid[row].LOTE = "";
    datosgrid[row].FECHA_VENCIMIENTO = "";
    datosgrid[row].COD_UNIDAD_FRACCION = "";
    datosgrid[row].LOTE = "";
    datosgrid[row].FECHA_VENCIMIENTO = "";
    datosgrid[row].COD_UNIDAD_FRACCION = "";

    FuncionesGrillas.data('TABDETALLE').filas = datosgrid;
    CalcularTotales();
}

function buscarArticuloModalNombre() {
    if (!$("#ML_ARTICULO").val()) {
        BSAlert("Favor ingrese el nombre del artículo");
        return;
    }

    BrowsersJKMT.Iniciar("GET_ARTICULOS_X_NOMBRE", { NOM_ARTICULO: $("#ML_ARTICULO").val() },
        function (fila) {
            $("#md_cod_articulo").val(fila.COD_ARTICULO);
            $("#ML_ARTICULO").val(fila.DESCRIPCION);
            CargarUnidad();
            bucarlote();
        }, function () {
            $("#md_cod_articulo").val('');
            $("#ML_ARTICULO").val('');
            LimpiarModalLote();
        });
}

function buscarArticuloModalCodigo() {
    if (!$("#md_cod_articulo").val())
        return;

    let ds = CallWebService("PROC_GET_ARTICULOS_X_CODIGO", { COD_ARTICULO_ENTRA: $("#md_cod_articulo").val().toUpperCase() });
    if (ds) {
        if (ds.length > 0) {
            $("#md_cod_articulo").val(ds[0].COD_ARTICULO);
            $("#ML_ARTICULO").val(ds[0].DESCRIPCION);
            CargarUnidad();
            bucarlote();
        }
    }
}

// Función para buscar artículo por nombre y agregar a la grilla TABDETALLE
function buscarArticuloGrillaNombre(textoInicial = '') {
    let ParamData = {};
    let browserMethod = "";

    // Para Ingreso de stock: búsqueda simple sin validar depósito ni stock
    if (TipoCompUrl == "Ingreso de stock") {
        ParamData = {
            ARTICULO: textoInicial
        };
        browserMethod = "GET_ARTICULOS_X_NOMBRE";
    } else {
        // Para Egreso y Transferencia: búsqueda con validación de stock
        if (!$("#ddlDepositoEgreso").val()) {
            BSAlert("Seleccione un Deposito de Egreso");
            return;
        }
        ParamData = {
            COD_DEPOSITO_EGRESO: $("#ddlDepositoEgreso").val(),
            CON_EXISTENCIA: 1,
            NOM_ARTICULO_ENTRA: textoInicial
        };
        browserMethod = "GET_ART_MED_X_NOM_PED";
    }

    BrowsersJKMT.Iniciar(browserMethod, ParamData,
        async function (selectedItems) {
            // Validar que haya items seleccionados
            if (selectedItems == null ||
                (Array.isArray(selectedItems) && selectedItems.length === 0) ||
                (!Array.isArray(selectedItems) && $.isEmptyObject(selectedItems))) {
                return;
            }

            // Asegurar que sea un array
            const items = Array.isArray(selectedItems) ? selectedItems : [selectedItems];

            for (const item of items) {
                if (item && item.COD_ARTICULO) {
                    let currentCount = FuncionesGrillas.data('TABDETALLE').filas.length;
                    AgregarArticulo();
                    let newRowIndex = currentCount;
                    await ContinuarEjecucionArticuloGrilla(item, newRowIndex);
                }
            }
        },
        function () {
            // Callback de cancelación
        },
        0 // MultiSelect activado
    );
}

// Función para buscar artículo por código y agregar a la grilla TABDETALLE
async function buscarArticuloGrillaCodigo(codigo) {
    if (!codigo) {
        return;
    }

    // Para Egreso y Transferencia validar depósito, para Ingreso no es necesario
    // if (TipoCompUrl != "Ingreso de stock" && !$("#ddlDepositoEgreso").val()) {

    if ((TipoCompUrl == "Egreso de stock" || TipoCompUrl == "Transferencia") && !$("#ddlDepositoEgreso").val()) {
        BSAlert("Seleccione un Deposito de Egreso");
        return;
    } else {
        if ((TipoCompUrl == "Ingreso de stock" || TipoCompUrl == "Transferencia") && !$("#ddlDepositoIngeso").val()) {
            BSAlert("Seleccione un Deposito de Ingreso");
            return;
        }
    }

    let ds = CallWebService("PROC_GET_ARTICULOS_X_CODIGO", { COD_ARTICULO_ENTRA: codigo.toUpperCase() });
    if (ds && ds.length > 0) {
        let articulo = ds[0];
        let currentCount = FuncionesGrillas.data('TABDETALLE').filas.length;
        AgregarArticulo();
        let newRowIndex = currentCount;
        await ContinuarEjecucionArticuloGrilla(articulo, newRowIndex);
    } else {
        BSAlert("Artículo no encontrado");
    }
}

// Función para continuar la ejecución y cargar el artículo en la grilla TABDETALLE
async function ContinuarEjecucionArticuloGrilla(datos, row) {
    if (datos && datos.COD_ARTICULO) {
        let fila = FuncionesGrillas.fila('TABDETALLE', row);
        fila.COD_ARTICULO = datos.COD_ARTICULO;
        fila.DESCRIPCION = datos.DESCRIPCION;

        // Asignar depósito según el tipo de comprobante
        if (TipoCompUrl == "Ingreso de stock") {
            fila.COD_DEPOSITO_INGRESO = $("#ddlDepositoIngeso").val();
        } else {
            fila.COD_DEPOSITO_EGRESO = $("#ddlDepositoEgreso").val();
        }

        // Obtener información completa del artículo
        let dsArticulo = CallWebService("PROC_GET_ARTICULOS_X_CODIGO", { COD_ARTICULO_ENTRA: datos.COD_ARTICULO });
        if (dsArticulo && dsArticulo.length > 0) {
            fila.CONDICION_IMPUESTO = dsArticulo[0].CONDICION_IMPUESTO_VENTA;

            // Establecer precio según el tipo de comprobante
            if (TipoCompUrl == "Egreso de stock") {
                fila.PRECIO_LISTA = datos.PRECIO_COMPRA || 0;
            } else {
                fila.PRECIO_LISTA = datos.PRECIO_VENTA_SUGERIDO || 0;
            }
        }

        // Buscar stock, lote y fecha de vencimiento
        let loteEncontrado = await buscarLoteParaGrilla(datos.COD_ARTICULO, row);

        // Solo continuar si se encontró lote
        if (loteEncontrado) {
            FuncionesGrillas.data('TABDETALLE', row).fila[row] = fila;
            FuncionesGrillas.removeFilaActiva('TABDETALLE', row);

            await CalcularValoresDeFilaDeGrilla(row, false);
        }
    }
}

// Función para buscar lote y fecha de vencimiento para la grilla
function buscarLoteParaGrilla(codArticulo, row) {
    return new Promise((resolve) => {

        const eliminarFila = () => {
            let data = FuncionesGrillas.data('TABDETALLE').filas
                .filter(item => item._idx !== row);

            FuncionesGrillas.llenarGrillaConPost('TABDETALLE', data, () => {
                CalcularTotales();
            });

            resolve(false);
        };

        // Para Ingreso de stock: no validar stock, permitir continuar sin lote
        if (TipoCompUrl == "Ingreso de stock") {
            let fila = FuncionesGrillas.fila('TABDETALLE', row);
            fila.LOTE = '';
            fila.FECHA_VENCIMIENTO = '';
            FuncionesGrillas.data('TABDETALLE', row).fila[row] = fila;
            resolve(true);
            return;
        }

        // Para Egreso y Transferencia: validar stock
        const dato = {
            COD_DEPO: $("#ddlDepositoEgreso").val(),
            FECHA: moment().format("YYYY-MM-DD"),
            PCOD_ARTICULO: codArticulo,
            PROCEDENCIA: 'STOCK',
        };

        const dtsLote = CallWebService("PROC_STOCK_AJUSTE_CANT_LOTE", dato);

        if (!Array.isArray(dtsLote) || dtsLote.length === 0) {
            mostrarMensajeAtencion(
                "No se encontró stock disponible para el artículo seleccionado."
            );
            return eliminarFila();
        }

        const aplicarLoteAFila = (lote) => {
            let fila = FuncionesGrillas.fila('TABDETALLE', row);

            fila.LOTE = lote.LOTE || '';
            fila.FECHA_VENCIMIENTO = lote.FECHA_VENCIMIENTO
                ? moment(lote.FECHA_VENCIMIENTO).format("YYYY-MM-DD")
                : '';

            FuncionesGrillas.data('TABDETALLE', row).fila[row] = fila;
            resolve(true);
        };

        // Solo un lote ? asignar automáticamente
        if (dtsLote.length === 1) {
            return aplicarLoteAFila(dtsLote[0]);
        }

        // Múltiples lotes ? selector
        BrowsersJKMT.Iniciar(
            "GET_STOCK_AJUSTE_CANT_LOTE",
            dato,
            (filaLote) => aplicarLoteAFila(filaLote),
            eliminarFila,
            0 // MultiSelect desactivado
        );
    });
}

function AbrirBrowserArticulosModal(ParamData) {
    // Para Ingreso de stock no validar depósito de egreso
    if (TipoCompUrl != "Ingreso de stock") {
        if (!$("#ddlDepositoEgreso").val()) {
            BSAlert("Seleccione un Deposito de Egreso");
            return;
        }
        var ddlDepositoEgreso = $("#ddlDepositoEgreso").val();
        ParamData.COD_DEPOSITO_EGRESO = ddlDepositoEgreso;
        ParamData.CON_EXISTENCIA = 1;
    } else {
        if (!$("#ddlDepositoIngeso").val()) {
            BSAlert("Seleccione un Deposito de Ingreso");
            return;
        }
    }
    $("#ml_precio_venta").prop("disabled", false);
    BrowsersJKMT.Iniciar("GET_ART_MED_X_NOM_PED", ParamData,
        function (fila) {
            $("#md_cod_articulo").val(fila.COD_ARTICULO);
            $("#ML_ARTICULO").val(fila.DESCRIPCION);
            $("#ml_precio_venta").val(fila.PRECIO_VENTA_SUGERIDO);
            if (TipoCompUrl == "Egreso de stock")
                $("#ml_precio_venta").val(fila.PRECIO_COMPRA);
            $("#ml_cod_unidad").val(fila.COD_UNIDAD_STOCK);
            $("#ml_unidad").val(fila.UNIDAD);
            if (!fila.ES_PRECIO_EDITABLE)
                $("#ml_precio_venta").prop("disabled", true);
            CargarUnidad();
            $("#ml_tipo_fraccion").val(fila.COD_UNIDAD_STOCK);
            bucarlote();
        }, function () {
            $("#md_cod_articulo").val('');
            $("#ML_ARTICULO").val('');
            LimpiarModalLote();
        });
}

function CargarUnidad() {
    let ds = {};
    if ($("#md_cod_articulo").val())
        ds = CallWebService("PROC_GET_VALOR_FRAC_X_ART", { COD_ARTICULO: $("#md_cod_articulo").val() });
    CargarDdl('ml_tipo_fraccion', 'COD_UNIDAD', 'UNIDAD', ds);
}

function bucarlote() {
    // Para Ingreso de stock no buscar lote con validación de stock
    if (TipoCompUrl == "Ingreso de stock") {
        return;
    }

    let dato = {
        COD_DEPO: $("#ddlDepositoEgreso").val(),
        FECHA: moment().format("YYYY-MM-DD"),
        PCOD_ARTICULO: $("#md_cod_articulo").val(),
        PROCEDENCIA: 'STOCK',
    }

    BrowsersJKMT.Iniciar("GET_STOCK_AJUSTE_CANT_LOTE", dato,
        function (fila) {
            let lote = fila.LOTE || '';
            let stock = fila.STOCK;
            let fechavencimiento = fila.FECHA_VENCIMIENTO ? moment(fila.FECHA_VENCIMIENTO).format("YYYY-MM-DD") : null;
            $("#ml_precio_costo").val(fila.PRECIO_COSTO);
            $("#ML_LOTE").val(lote);
            $("#ml_stock").val(stock);
            $("#ml_fecha_venc").val(fechavencimiento);
            $("#ml_cantidad").focus();
        }, function () {
            LimpiarLote();
        });
}

function CalcularFraccion() {
    let LCant = 0;
    let LCantFraccion = 1; // Valor por defecto si no hay tipo de fracción
    let cantidad = $("#ml_cantidad").val() ? parseFloat($("#ml_cantidad").val()) : 0;

    // Verificar cuántas opciones tiene el select (excluyendo la primera que es el placeholder)
    let cantidadOpciones = $("#ml_tipo_fraccion option").length;
    let opcionesReales = cantidadOpciones - 1; // Descontar el placeholder (primera opción)

    // Si no hay tipo de fracción seleccionado
    if (!$("#ml_tipo_fraccion").val()) {
        // Si hay más de una opción real (sin contar placeholder), validar que seleccione
        if (opcionesReales > 1) {
            BSAlert("Debe seleccionar un tipo de fracción");
            $("#ml_tipo_fraccion").focus();
            return;
        }
        // Si hay exactamente una opción real (la segunda opción), verificar que tenga un valor válido
        if (opcionesReales === 1) {
            let segundaOpcion = $("#ml_tipo_fraccion option").eq(1); // La opción en índice 1 (segunda)
            let valorOpcion = segundaOpcion.val();
            if (!valorOpcion || valorOpcion === "" || valorOpcion === "0") {
                // La segunda opción no es válida, usar 1 como valor de fracción
                LCantFraccion = 1;
                LCant = cantidad * LCantFraccion;

                $("#ml_fraccion").val(LCantFraccion.toFixed(4));
                $("#ml_tiras").val(LCant.toFixed(4));
                return;
            } else {
                // La segunda opción es válida, requerir que la seleccione
                BSAlert("Debe seleccionar un tipo de fracción");
                $("#ml_tipo_fraccion").focus();
                return;
            }
        }
        // Si no hay opciones reales (solo placeholder), usar 1 como valor de fracción
        LCantFraccion = 1;
        LCant = cantidad * LCantFraccion;

        $("#ml_fraccion").val(LCantFraccion.toFixed(4));
        $("#ml_tiras").val(LCant.toFixed(4));
        return;
    }

    // Lote ya no es obligatorio
    /*if (!$("#ml_stock").val()) {
        BSAlert("Debe selecionar un lote.");
        return
    }*/

    let ds = CallWebService("PROC_GET_VALOR_FRAC_X_ART", { COD_ARTICULO: $("#md_cod_articulo").val(), COD_UNIDAD: $("#ml_tipo_fraccion").val() });
    if (ds) {
        LCantFraccion = parseFloat(ds[0].VALOR_FRACCION_INGRESO);
        LCant = cantidad * LCantFraccion;

        $("#ml_fraccion").val(LCantFraccion.toFixed(4));
        $("#ml_tiras").val(LCant.toFixed(4));
    }
}


function validarAggLote() {
    COD_ARTICULO = $("#md_cod_articulo").val();
    ARTICULO = $("#ML_ARTICULO").val();
    LOTE = $("#ML_LOTE").val();
    CANTIDAD_DEPO = $("#ml_stock").val();
    CANT_STOCK = $("#ml_tiras").val() ? parseFloat($("#ml_tiras").val()) : 0;
    COD_UNIDAD = $("#ml_cod_unidad").val();
    UNIDAD = $("#ml_unidad").val();
    PRECIO_VENTA = $("#ml_precio_venta").val();

    if (!COD_ARTICULO) {
        BSAlert("Favor indeque el artículo",
            '', function () {
                $("#md_cod_articulo").focus();
            });
        return false;
    }
    if (!CANT_STOCK) {
        BSAlert("Favor indeque la cantidad",
            '', function () {
                $("#ml_cantidad").focus();
            });
        return false;
    }
    // Lote ya no es obligatorio
    /*if (!LOTE) {
        BSAlert("Favor indeque el lote");
        $("div.modal-footer button.btn.btn-secondary").focus();
        return false;
    }*/
    /*if (!COD_UNIDAD) {
        BSAlert("Favor indeque el tipo de fracción");
        return false;
    }*/

    /*if (parseFloat(CANT_STOCK) > parseFloat(CANTIDAD_DEPO)) {
               BSAlert("La cantidad de Artículo y Lote disponible es inferior a la cantidad demandada  ", 
        '', function () {
                $("#ml_cantidad").focus();
        }); 
        //$("#ml_cantidad").focus();
        return false;
    }*/

    let datos = FuncionesGrillas.data('GRID_LOTE').filas;
    for (var x = 0; x < datos.length; x++) {
        if (COD_ARTICULO.toUpperCase() === datos[x].COD_ARTICULO.toUpperCase() && LOTE.toString() === datos[x].LOTE.toString().slice(0, -1)) {
            //BSAlert("El artículo ya fue agregado a la grilla");
            BSConfirm("El artículo ya fue agregado a la grilla. <br>¿Desea sumar la cantidad al artículo ya agregado?",
                function () {
                    SumarCantidad(x);
                    $("#md_cod_articulo").focus();
                },
                function () {
                    $("#md_cod_articulo").focus()
                });
            $("div.modal-footer button.btn.btn-primary").focus();
            return false;
            break;
        }
    }

    var datosparam = {}
    datosparam.COD_TIPO_COMPROBANTE = $("#DDListTiposComprobantes").val();
    if ($("#ddlDepositoEgreso").val())
        datosparam.COD_DEPOSITO_EGRESO = $("#ddlDepositoEgreso").val();
    if ($("#ddlDepositoIngeso").val())
        datosparam.COD_DEPOSITO_INGRESO = $("#ddlDepositoIngeso").val() || undefined;
    datosparam.COD_ARTICULO = COD_ARTICULO;
    datosparam.CANTIDAD = CANT_STOCK;
    if (LOTE)
        datosparam.LOTE = LOTE;
    if (TipoCompUrl == "Egreso de stock" || TipoCompUrl == "Transferencia") {
        var dsstock = CallWebService("PROC_VALIDAD_STOCK", datosparam);
        if (dsstock) {
            if (dsstock.length > 0) {
                if (dsstock[0].RESULTADO.toString() == "1") {
                    if (dsstock[0].MENSAJE_STOCK)
                        BSAlert(dsstock[0].MENSAJE_STOCK);
                } else {
                    if (dsstock[0].MENSAJE_STOCK)
                        BSAlert(dsstock[0].MENSAJE_STOCK);
                }
            }
        }
    }

    return true;
}

function SumarCantidad(row) {
    let fila = FuncionesGrillas.fila('GRID_LOTE', row);
    let dsAgg = ParamAgrLoteGrilla();
    fila.CANTIDAD = parseFloat(fila.CANTIDAD) + parseFloat(dsAgg.CANTIDAD);
    fila.CANT_STOCK = fila.CANTIDAD;
    FuncionesGrillas.data('GRID_LOTE', row).fila[row] = fila;
    FuncionesGrillas.recargar("GRID_LOTE");
    LimpiarModalLote();
}

function AgregarArtLote() {
    if (!validarAggLote()) {
        //$("#bsmsg-alert .btn-secondary").focus()
        $("#bsmsg-alert .btn-secondary")[0].focus()
        return
    }

    let datos = FuncionesGrillas.data('GRID_LOTE').filas;
    datos.push(ParamAgrLoteGrilla());
    FuncionesGrillas.llenarGrilla('GRID_LOTE', datos);
    LimpiarModalLote();
    $("#md_cod_articulo").focus();
}

function ParamAgrLoteGrilla() {
    let cantidad = $("#ml_cantidad").val() ? parseFloat($("#ml_cantidad").val()) : 0;//$("#ml_tiras").val() ? parseFloat($("#ml_tiras").val()) : 0;   
    DATOS = {};
    DATOS.COD_ARTICULO = $("#md_cod_articulo").val();
    DATOS.ARTICULO = $("#ML_ARTICULO").val();
    DATOS.LOTE = $("#ML_LOTE").val() ? $("#ML_LOTE").val().toString() + "_" : "";
    DATOS.CANTIDAD = $("#ml_cantidad").val();
    DATOS.CANT_STOCK = parseFloat($("#ml_tiras").val());
    DATOS.COD_UNIDAD = $("#ml_cod_unidad").val();
    DATOS.UNIDAD = $("#ml_unidad").val();
    DATOS.FECHA_VENCE = $("#ml_fecha_venc").val() || "";
    DATOS.PRECIO_VENTA = $("#ml_precio_venta").val();
    DATOS.PRECIO_COSTO = $("#ml_precio_costo").val();
    return DATOS;
}

function LimpiarModalLote() {
    $("#md_cod_articulo").val("");
    $("#ML_ARTICULO").val("");
    $("#ml_precio_venta").val("");
    $("#ml_cod_unidad").val("");
    $("#ml_unidad").val("");
    LimpiarLote();
}
//limpia los datos del lote que se encuentra en el modal
function LimpiarLote() {
    $("#ML_LOTE").val("");
    $("#ml_cantidad").val("");
    $("#ml_stock").val("");
    $("#ml_tipo_fraccion").val("");
    $("#ml_fraccion").val("");
    $("#ml_tiras").val("");
    $("#ml_fecha_venc").val("");
    $("#ml_precio_costo").val("");
}

function AgregarGrillaPrincipal() {
    let datos = FuncionesGrillas.data('TABDETALLE').filas;
    let Grilla_Lote = FuncionesGrillas.data('GRID_LOTE').filas;
    let datagrid;
    for (var x = 0; x < Grilla_Lote.length; x++) {
        if (Grilla_Lote[x].COD_ARTICULO.toUpperCase()) {
            let DATOS = {}
            // DATOS.BORRAR = "<a style=\"padding: 0px 10px 0px 10px !important;color: white;cursor: pointer;\" onclick = \"elminarPedido("+ datos.length  +"); return false;\" class=\"btn btn-icons btn-lg btn-secondary\" data-toggle=\"tooltip\" data-placement=\"top\" title=\"Borrar\"><i class=\"far fa-trash-alt\"></i></a> \n";
            DATOS.COD_ARTICULO = Grilla_Lote[x].COD_ARTICULO;
            DATOS.COD_BARRA_PROVEEDOR = "";
            DATOS.DESCRIPCION = Grilla_Lote[x].ARTICULO;
            DATOS.CANTIDAD = Grilla_Lote[x].CANT_STOCK;
            DATOS.CANTIDAD_ENTREGADA = "0";
            DATOS.CANTIDAD_DEVUELTA = "0";
            DATOS.PRECIO_LISTA = (Grilla_Lote[x].PRECIO_COSTO > 0) ? Grilla_Lote[x].PRECIO_COSTO : Grilla_Lote[x].PRECIO_VENTA;
            DATOS.IMPORTE = 0;
            DATOS.IVA_DISCRIMINADO = "";
            DATOS.IMPUESTO_DISCRIMINADO = 0;
            DATOS.SUBTOTAL = 0;
            DATOS.DESC_REC_TEXTO = "Descuento";
            DATOS.TIPO = 0;
            DATOS.DESC_REC_IMPORTE = 0;
            DATOS.TOTAL = "0";
            DATOS.COD_DEPOSITO_INGRESO = $("#ddlDepositoIngeso").val() ? $("#ddlDepositoIngeso").val() : 0;
            DATOS.COD_DEPOSITO_EGRESO = $("#ddlDepositoEgreso").val();
            DATOS.CONDICION_IMPUESTO = "No gravado";
            DATOS.ORDEN = datos.length + 1;
            DATOS.NETO = "0";
            DATOS.IVA_NO_DISCRIMINADO = "0";
            DATOS.IMPUESTO_NO_DISCRIMINADO = "0";
            DATOS.COMPUESTO = "";
            DATOS.ORDEN_ASOCIADO_COMPUESTO = "";
            DATOS.ORDEN_ASOCIADO = "";
            DATOS.IMPORTE_MODIFICADO = "0";
            DATOS.IMPRESO = "";
            DATOS.LECTURA = "";
            DATOS.OBSERVACIONES = "";
            DATOS.LOTE = Grilla_Lote[x].LOTE.toString();
            DATOS.FECHA_VENCIMIENTO = Grilla_Lote[x].FECHA_VENCE;
            DATOS.COD_UNIDAD_FRACCION = Grilla_Lote[x].COD_UNIDAD;
            DATOS.EXCLUIR_LOTE = 1;
            datos.push(DATOS);
        }
    }
    Session("GRID_LOTE", JSON.stringify(Grilla_Lote))
    //FuncionesGrillas.llenarGrilla('TABDETALLE', datos);
    FuncionesGrillas.llenarGrillaConPost('TABDETALLE', datos, function () {
        let TABDETALLE = FuncionesGrillas.data('TABDETALLE').filas;
        Es_Articulo_Fraccion = true;
        for (var x = 1; x < TABDETALLE.length; x++) {
            CalcularValoresDeFilaDeGrilla(x, false);
        }
        //FuncionesGrillas.modoEdicionCompleta("TABDETALLE", 0);
        FuncionesGrillas.recargar("TABDETALLE");
        //fomartearCampos();
        CalcularTotales();
        Es_Articulo_Fraccion = false;
    });
    $("#Modal_Detalle_Lote").modal("hide");
}

async function CalcularValoresDeFilaDeGrilla(row, mantieneDescuento) {
    let fila = FuncionesGrillas.fila('TABDETALLE', row);

    // 1. Cargar lote si corresponde
    let deposito = TipoCompUrl === "Ingreso de stock" ? fila.COD_DEPOSITO_INGRESO : fila.COD_DEPOSITO_EGRESO;
    if ((TipoCompUrl === "Ingreso de stock" || TipoCompUrl === "Egreso de stock" || TipoCompUrl === "Transferencia") && deposito && !Es_Articulo_Fraccion) {
        const datafillote = {
            COD_ARTICULO_ENTRA: fila.COD_ARTICULO,
            COD_DEPOSITO_EGRESO: TipoCompUrl === "Ingreso de stock" ? fila.COD_DEPOSITO_INGRESO : fila.COD_DEPOSITO_EGRESO,
            CON_EXISTENCIA: TipoCompUrl === "Ingreso de stock" ? 0 : 1  // Para ingreso no validar existencia
        };
        const dsartLote = await CallWebServiceLocal("PROC_GET_ART_MED_X_COD_DAT", datafillote);
        if (dsartLote?.length > 0) {
            fila.LOTE = dsartLote[0].LOTE;
        }
    }

    fila.CANTIDAD = fila.CANTIDAD || "0";

    if (parseFloat(fila.CANTIDAD) === 0) {
        Object.assign(fila, {
            CANTIDAD_ENTREGADA: "0",
            CANTIDAD_DEVUELTA: "0",
            PRECIO_LISTA: "0",
            IMPORTE: "0",
            IVA_DISCRIMINADO: "0",
            IMPUESTO_DISCRIMINADO: "0",
            SUBTOTAL: "0",
            TOTAL: "0",
            DESC_REC_IMPORTE_IVA: "0", // Nuevo campo inicializado
            DESC_REC_IMPORTE_NETO: "0" // Nuevo campo para el neto
        });
    } else {
        // 2. Validar stock si corresponde (NO para Ingreso de stock)
        if (!$("#Chk_dialogolote").prop("checked")) {
            const datosparam = {
                COD_TIPO_COMPROBANTE: $("#DDListTiposComprobantes").val(),
                COD_DEPOSITO_EGRESO: $("#ddlDepositoEgreso").val(),
                COD_DEPOSITO_INGRESO: $("#ddlDepositoIngeso").val() || undefined,
                COD_ARTICULO: fila.COD_ARTICULO,
                CANTIDAD: fila.CANTIDAD,
                LOTE: fila.LOTE || undefined
            };

            // Solo validar stock para Egreso y Transferencia, NO para Ingreso
            if (TipoCompUrl === "Egreso de stock" || TipoCompUrl === "Transferencia") {
                const dsstock = await CallWebServiceLocal("PROC_VALIDAD_STOCK", datosparam);
                if (dsstock?.[0]?.RESULTADO == "-1" && dsstock[0].MENSAJE_STOCK) {
                    BSAlert(dsstock[0].MENSAJE_STOCK);
                    fila.CANTIDAD = 0;
                }
            }
        }

        // 3. Calcular impuestos si corresponde
        let incluyeImpuestos = 0;
        if (TipoCompUrl === "Factura") {
            const listaPrecio = await CallWebServiceLocal("PROC_GET_LISTA_PRECIO_ART_X_COD", {
                COD_PRECIO_LISTA_ARTICULO_ENTRA: $("#ddlListaPrecios").val()
            });
            if (listaPrecio?.[0]?.INCLUYE_IMPUESTOS == "1") {
                incluyeImpuestos = 1;
            }
        }

        if (TipoCompUrl === "Nota de crédito" || TipoCompUrl === "Nota de débito") {
            incluyeImpuestos = 1;
        }

        // 4. Cálculo base
        fila.CANTIDAD_ENTREGADA = fila.CANTIDAD;
        fila.CANTIDAD_DEVUELTA = fila.CANTIDAD;
        fila.PRECIO_LISTA = fila.PRECIO_LISTA || "0";

        const precioListaOriginal = fila.PRECIO_LISTA;
        fila.PRECIO_LISTA = parseFloat(precioListaOriginal) * parseFloat(fila.COTIZACION || 1);

        fila.IMPORTE = fila.IMPORTE || "0";
        fila.DESC_REC_IMPORTE = fila.DESC_REC_IMPORTE || "0";
        if (!mantieneDescuento) {
            fila.DESC_REC_IMPORTE = parseFloat(fila.DESC_REC_IMPORTE);
        }

        // 5. Impuestos
        if (fila.CONDICION_IMPUESTO?.trim() === "Gravado" && fila.COD_ARTICULO?.trim()) {
            let precio = parseFloat(fila.PRECIO_LISTA);
            let ivaCalc = 0, impuestoCalc = 0;
            let porcentaje = 0;

            const impuestosParams = {
                COD_ARTICULO: fila.COD_ARTICULO,
                IMPORTE_BASE: precio,
                FECHA_HASTA: moment().format("YYYY-MM-DD"),
                COD_CAT_IVA: $("#_ses_CodCatIva").val() || 0,
                INCLUYE_IMPUESTO: incluyeImpuestos
            };

            let dsImpuestosArt = [];
            if (TipoCompUrl === "Factura" || TipoCompUrl === "Nota de crédito" || TipoCompUrl === "Nota de débito") {
                dsImpuestosArt = await CallWebServiceLocal("CALCULAR_IMPUESTOS_ART_ALI", impuestosParams) || [];
                // Sumamos porcentajes y montos devueltos por el servicio
                for (const imp of dsImpuestosArt) {
                    // LOS CAMPOS IVA_DISCRIMINADO / IMPUESTO_DISCRIMINADO que devuelve el servicio
                    // los interpretamos como montos por unidad (según la implementación original).
                    ivaCalc += parseFloat(imp.IVA_DISCRIMINADO || 0) + parseFloat(imp.IVA_NO_DISCRIMINADO || 0);
                    impuestoCalc += parseFloat(imp.IMPUESTO_DISCRIMINADO || 0) + parseFloat(imp.IMPUESTO_NO_DISCRIMINADO || 0);
                    porcentaje += parseFloat(imp.PORCENTAJE || 0);
                }
                // Si el servicio devolvió montos por unidad, como antes se multiplicaba por cantidad,
                // lo dejamos así pero multiplicamos al final por la cantidad.
                ivaCalc = ivaCalc * parseFloat(fila.CANTIDAD);
                impuestoCalc = impuestoCalc * parseFloat(fila.CANTIDAD);
            }

            // Guardamos los impuestos calculados por unidad o por cantidad según lo anterior
            fila.IVA_DISCRIMINADO = ivaCalc;
            fila.IMPUESTO_DISCRIMINADO = impuestoCalc;
            fila.PORCENTAJE = porcentaje;
        } else {
            fila.IVA_DISCRIMINADO = 0;
            fila.IMPUESTO_DISCRIMINADO = 0;
            fila.PORCENTAJE = 0;
        }

        // 6. Subtotal (AHORA corregimos cuando incluyeImpuestos)
        const cantidad = parseFloat(fila.CANTIDAD);
        const precioUnitario = parseFloat(fila.PRECIO_LISTA); // este puede incluir impuestos según incluyeImpuestos
        const iva = parseFloat(fila.IVA_DISCRIMINADO || 0);
        const impuesto = parseFloat(fila.IMPUESTO_DISCRIMINADO || 0);
        const descRec = parseFloat(fila.DESC_REC_IMPORTE || 0);
        const porcentajeTotal = parseFloat(fila.PORCENTAJE || 0);

        // Si el precio ya incluye impuestos:
        // SUBTOTAL (base) = precioUnitario * cantidad - (iva + impuesto)
        // Si no incluye impuestos:
        // SUBTOTAL = precioUnitario * cantidad
        let subtotalBase = 0;
        const precioTotalIncluido = precioUnitario * cantidad;
        if (incluyeImpuestos) {
            subtotalBase = precioTotalIncluido - (iva + impuesto);
            // protección frente a negativos por redondeos
            if (subtotalBase < 0) subtotalBase = 0;
        } else {
            subtotalBase = precioUnitario * cantidad;
        }
        fila.SUBTOTAL = subtotalBase;

        // 7. Cálculo del IVA y NETO del descuento/recargo (NUEVO)
        let descRecIva = 0;
        let descRecNeto = 0;
        const isImporte = fila.TIPO === 'Importe';
        const isDescuento = fila.DESC_REC_TEXTO === 'Descuento';

        // Calculamos valor del descuento/recargo **sobre la base (subtotalBase)**
        const descuentoRecargoValor = isImporte ? descRec : (descRec * subtotalBase / 100);

        if (fila.DESC_REC_TEXTO && fila.CONDICION_IMPUESTO?.trim() === "Gravado") {
            // Solo calculamos IVA para descuento/recargo en productos gravados
            if (incluyeImpuestos) {
                // Cuando incluye impuestos, el IVA del descuento/recargo es la diferencia
                if (isImporte) {
                    descRecNeto = descRec / (1 + (porcentajeTotal / 100));
                    descRecIva = descRec - descRecNeto;
                } else {
                    const CalculoDescRec = descRec * subtotalBase / 100;
                    descRecNeto = CalculoDescRec / (1 + (porcentajeTotal / 100));
                    descRecIva = CalculoDescRec - descRecNeto;
                }
            } else {
                // Cuando no incluye impuestos, el IVA del descuento/recargo es directo
                if (isImporte) {
                    descRecNeto = descRec;
                    descRecIva = descRec * porcentajeTotal / 100;
                } else {
                    const CalculoDescRec = descRec * subtotalBase / 100;
                    descRecNeto = CalculoDescRec;
                    descRecIva = CalculoDescRec * porcentajeTotal / 100;
                }
            }
        } else {
            // Para productos exentos y no gravados, el neto es igual al importe y el IVA es 0
            if (isImporte) {
                descRecNeto = descRec;
            } else {
                descRecNeto = descRec * subtotalBase / 100;
            }
            descRecIva = 0;
        }

        // Guardamos el IVA y NETO del descuento/recargo en los nuevos campos
        fila.DESC_REC_IMPORTE_IVA = descRecIva;
        fila.DESC_REC_IMPORTE_NETO = descRecNeto;

        // 8. Total SIN afectar por descuento/recargo (mantenemos los valores originales)
        if (!fila.DESC_REC_TEXTO) {
            // No hay descuento/recargo: total depende si incluye impuestos o no
            fila.TOTAL = incluyeImpuestos ? precioTotalIncluido : (subtotalBase + iva + impuesto);
        } else {
            // SI hay descuento/recargo, pero NO afectamos el subtotal ni el total de la línea
            // Mantenemos los valores originales calculados sin descuento/recargo
            fila.SUBTOTAL = subtotalBase; // Mantenemos el subtotal original
            fila.IVA_DISCRIMINADO = iva; // Mantenemos el IVA original
            fila.IMPUESTO_DISCRIMINADO = impuesto; // Mantenemos el impuesto original
            fila.TOTAL = incluyeImpuestos ? precioTotalIncluido : (subtotalBase + iva + impuesto); // Mantenemos el total original
        }

        // Restauramos el precio lista original (igual que antes)
        fila.PRECIO_LISTA = precioListaOriginal;
    }

    // Guardamos la fila y recargamos si corresponde
    FuncionesGrillas.data('TABDETALLE', row).fila[row] = fila;

    if (!$("#Chk_dialogolote").prop("checked")) {
        FuncionesGrillas.recargar("TABDETALLE");
        CalcularTotales();
    }
}

function ModificarRegistroGrilla(row) {
    let datosgrid = FuncionesGrillas.data('TABDETALLE').filas;
    datosgrid[row].COD_ARTICULO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "COD_ARTICULO").CONTROL).val();
    datosgrid[row].COD_BARRA_PROVEEDOR = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "COD_BARRA_PROVEEDOR").CONTROL).val();
    datosgrid[row].DESCRIPCION = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "DESCRIPCION").CONTROL).val();
    datosgrid[row].CANTIDAD = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "CANTIDAD").CONTROL).val();
    datosgrid[row].CANTIDAD_ENTREGADA = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "CANTIDAD_ENTREGADA").CONTROL).val();
    datosgrid[row].CANTIDAD_DEVUELTA = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "CANTIDAD_DEVUELTA").CONTROL).val();
    datosgrid[row].PRECIO_LISTA = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "PRECIO_LISTA").CONTROL).val();
    datosgrid[row].IMPORTE = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "IMPORTE").CONTROL).val();
    datosgrid[row].IVA_DISCRIMINADO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "IVA_DISCRIMINADO").CONTROL).val();
    datosgrid[row].IMPUESTO_DISCRIMINADO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "IMPUESTO_DISCRIMINADO").CONTROL).val();
    datosgrid[row].SUBTOTAL = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "SUBTOTAL").CONTROL).val();
    datosgrid[row].DESC_REC_TEXTO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "DESC_REC_TEXTO").CONTROL).val();
    datosgrid[row].TIPO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "TIPO").CONTROL).val();
    datosgrid[row].DESC_REC_IMPORTE = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "DESC_REC_IMPORTE").CONTROL).val();
    datosgrid[row].TOTAL = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "TOTAL").CONTROL).val();
    datosgrid[row].COD_DEPOSITO_INGRESO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "COD_DEPOSITO_INGRESO").CONTROL).val();
    datosgrid[row].COD_DEPOSITO_EGRESO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "COD_DEPOSITO_EGRESO").CONTROL).val();
    datosgrid[row].CONDICION_IMPUESTO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "CONDICION_IMPUESTO").CONTROL).val();
    datosgrid[row].ORDEN = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "ORDEN").CONTROL).val();
    datosgrid[row].NETO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "NETO").CONTROL).val();
    datosgrid[row].IVA_NO_DISCRIMINADO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "IVA_NO_DISCRIMINADO").CONTROL).val();
    datosgrid[row].IMPUESTO_NO_DISCRIMINADO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "IMPUESTO_NO_DISCRIMINADO").CONTROL).val();
    datosgrid[row].COMPUESTO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "COMPUESTO").CONTROL).val();
    datosgrid[row].ORDEN_ASOCIADO_COMPUESTO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "ORDEN_ASOCIADO_COMPUESTO").CONTROL).val();
    datosgrid[row].ORDEN_ASOCIADO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "ORDEN_ASOCIADO").CONTROL).val();
    datosgrid[row].IMPORTE_MODIFICADO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "IMPORTE_MODIFICADO").CONTROL).val();
    datosgrid[row].IMPRESO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "IMPRESO").CONTROL).val();
    datosgrid[row].LECTURA = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "LECTURA").CONTROL).val();
    datosgrid[row].OBSERVACIONES = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "OBSERVACIONES").CONTROL).val();
    datosgrid[row].LOTE = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "LOTE").CONTROL).val();
    datosgrid[row].FECHA_VENCIMIENTO = $(FuncionesGrillas.controles('TABDETALLE').porFila(row).find(column => column.CAMPO == "FECHA_VENCIMIENTO").CONTROL).val(); // ["Desc/Rec"], "txtDescRecImporte");
    FuncionesGrillas.data('TABDETALLE').filas = datosgrid;
    //FomartearCampos(row);
}

function AjusteStock(Cod_Talonario, Nro_Comprobante, Es_Ingreso) {
    let ds = CallWebService("PROC_INSERT_MOVSTOCK_COMP", {
        PCOD_TALONARIO: Cod_Talonario,
        PNRO_COMPROBANTE: Nro_Comprobante,
        ES_INGRESO: Es_Ingreso
    });
    return;
}

function elminarPedido(row) {
    //var row = $(button).closest("tr").index();
    BSConfirm("¿Esta seguro que desea eliminar el registro?",
        function () {
            // Asegurar que la tabla tenga un ordenamiento válido antes de manipularla
            try {
                const tabla = $('#TABDETALLE table');
                if ($.fn.DataTable.isDataTable(tabla)) {
                    const currentOrder = tabla.DataTable().order();
                    // Si el orden está vacío o indefinido, establecer uno por defecto
                    if (!currentOrder || currentOrder.length === 0) {
                        tabla.DataTable().order([[0, 'asc']]);
                    }
                }
            } catch (e) {
                console.warn('Error al verificar ordenamiento:', e);
            }

            let data = FuncionesGrillas.data('TABDETALLE').filas;
            data = data.filter(item => item._idx != row);

            // Recargar la grilla con los datos filtrados
            FuncionesGrillas.llenarGrillaConPost('TABDETALLE', data, function () {
                CalcularTotales();
            });
        },
        function () { });
}

let filaEditando = null; // guardamos el índice de la fila en edición

function editarfilaPedido(row) {
    //const row = $(button).closest("tr").index();
    filaEditando = row; // guardamos qué fila se está editando

    FuncionesGrillas.addFilaActiva("TABDETALLE", row);
    FuncionesGrillas.recargar("TABDETALLE");
    fomartearCampos(row)
    // cuando termine el recargar, ajustamos el DOM
    setTimeout(() => {
        const tabla = document.getElementById("TABDETALLE");
        const fila = tabla.rows[filaEditando];
        if (fila) {
            const btnEditar = fila.querySelector(".btn-editar");
            const btnCancelar = fila.querySelector(".btn-cancelar");
            if (btnEditar && btnCancelar) {
                btnEditar.style.display = "none";
                btnCancelar.style.display = "inline-block";
            }
        }
    }, 150); // esperamos a que el DOM se reconstruya
}

function cancelarEdicionPedido(button) {
    var row = $(button).closest("tr").index();
    FuncionesGrillas.removeFilaActiva("TABDETALLE", row);
    FuncionesGrillas.recargar("TABDETALLE");

    const fila = button.closest('tr');

    // Mostrar botón editar nuevamente
    const btnEditar = fila.querySelector('.btn-editar');
    btnEditar.style.display = 'inline-block';

    // Ocultar el botón cancelar
    button.style.display = 'none';
}


function fomartearCampos(filaEspecifica = null) {
    if (TipoCompUrl == "Egreso de stock" || TipoCompUrl == "Transferencia") {
        let TABDETALLE = FuncionesGrillas.data('TABDETALLE').filas;

        // Si se especifica una fila, solo procesar esa fila
        if (filaEspecifica !== null) {
            let x = filaEspecifica;
            FuncionesGrillas.addFilaActiva("TABDETALLE", x);
            let LOTE = $(FuncionesGrillas.controles('TABDETALLE').porFila(x).find(column => column.CAMPO == "LOTE").CONTROL);
            let FECHA_VENCIMIENTO = $(FuncionesGrillas.controles('TABDETALLE').porFila(x).find(column => column.CAMPO == "FECHA_VENCIMIENTO").CONTROL);
            let COD_ARTICULO = $(FuncionesGrillas.controles('TABDETALLE').porFila(x).find(column => column.CAMPO == "COD_ARTICULO").CONTROL);
            let DESCRIPCION = $(FuncionesGrillas.controles('TABDETALLE').porFila(x).find(column => column.CAMPO == "DESCRIPCION").CONTROL);
            let CANTIDAD = $(FuncionesGrillas.controles('TABDETALLE').porFila(x).find(column => column.CAMPO == "CANTIDAD").CONTROL);
            let PRECIO_LISTA = $(FuncionesGrillas.controles('TABDETALLE').porFila(x).find(column => column.CAMPO == "PRECIO_LISTA").CONTROL);
            let SUBTOTAL = $(FuncionesGrillas.controles('TABDETALLE').porFila(x).find(column => column.CAMPO == "SUBTOTAL").CONTROL);
            let IMPUESTO_DISCRIMINADO = $(FuncionesGrillas.controles('TABDETALLE').porFila(x).find(column => column.CAMPO == "IMPUESTO_DISCRIMINADO").CONTROL);
            let IVA_DISCRIMINADO = $(FuncionesGrillas.controles('TABDETALLE').porFila(x).find(column => column.CAMPO == "IVA_DISCRIMINADO").CONTROL);
            let CONDICION_IMPUESTO = $(FuncionesGrillas.controles('TABDETALLE').porFila(x).find(column => column.CAMPO == "CONDICION_IMPUESTO").CONTROL);
            let DESC_REC_IMPORTE = $(FuncionesGrillas.controles('TABDETALLE').porFila(x).find(column => column.CAMPO == "DESC_REC_IMPORTE").CONTROL);
            let TOTAL = $(FuncionesGrillas.controles('TABDETALLE').porFila(x).find(column => column.CAMPO == "TOTAL").CONTROL);

            $($("#TABDETALLE table tbody .articulo button.btn.btn-primary.btnlimpiar")[x]).hide();
            $($("#TABDETALLE table tbody .articulo button.btn.btn-primary.btnbuscar")[x]).hide();
            LOTE.prop("disabled", true);
            FECHA_VENCIMIENTO.prop("disabled", true);
            COD_ARTICULO.prop("disabled", true);
            DESCRIPCION.prop("disabled", true);
            //CANTIDAD.prop("disabled", true);
            //PRECIO_LISTA.prop("disabled", true);
            SUBTOTAL.prop("disabled", true);
            IMPUESTO_DISCRIMINADO.prop("disabled", true);
            IVA_DISCRIMINADO.prop("disabled", true);
            CONDICION_IMPUESTO.prop("disabled", true);
            DESC_REC_IMPORTE.prop("disabled", true);
            TOTAL.prop("disabled", true);
        }
    }
}

function CargarUltimoValorProcesado() {
    if (Session("GRID_LOTE")) {
        let dts = JSON.parse(Session("GRID_LOTE"));
        FuncionesGrillas.llenarGrilla('GRID_LOTE', dts);
    }
}


async function generarAsiento(talonario, nroComprobante, asiento) {
    WebserviceJKMT.Ejecutar('GENERAR_ASIENTO_COMPROBANTE',
        {
            COD_TALONARIO: talonario,
            NRO_COMPROBANTE: nroComprobante,
            COD_ASIENTO_MODELO: asiento,
            MODULO: 'MOD_VENTAS'
        },
        function (resultados) {
            console.log("Result generar asiento", resultados)
        },
        function (error) {
            BSAlert(error);
        },
        false);

}

function generarCobertura(talonario, nroComprobante, codCobertura) {
    WebserviceJKMT.Ejecutar('PROC_ACT_FAC_MOS_SERV_SEP  ',
        {
            COD_TALONARIO: talonario,
            NRO_COMPROBANTE: nroComprobante,
            COD_COBERTURA: codCobertura
        },
        function (resultados) {
            console.log("Result generar asiento", resultados)
        },
        function (error) {
            BSAlert(error);
        },
        false);

}

async function cargardetalledefactura() {
    let dt_params = {
        COD_TALONARIO_ENTRA: $("#talAsociado").val(),
        NRO_COMPROBANTE_ENTRA: $("#nroCompAsociado").val()
    };

    let dt_Comprobante = await CallWebServiceLocal("getComprobanteXCodigo", dt_params);

    if (dt_Comprobante) {
        // Obtener los datos del comprobante
        let datos = await CallWebServiceLocal("PROC_GET_DET_COMPROBANTES", dt_params);
        let datagrid = [];

        // Siempre la primera fila es rowprimerregistro
        datagrid.push(rowprimerregistro());

        // Agregar el resto de los datos del comprobante (si hay)
        datos.forEach(item => {
            let DATOS = {};
            DATOS.COD_ARTICULO = item.COD_ARTICULO;
            DATOS.COD_BARRA_PROVEEDOR = "";
            DATOS.DESCRIPCION = item.DETALLE;
            DATOS.CANTIDAD = (item.CANTIDAD == 0) ? "1" : item.CANTIDAD;
            DATOS.COTIZACION = item.COTIZACION || 1;
            DATOS.CANTIDAD_ENTREGADA = "0";
            DATOS.CANTIDAD_DEVUELTA = "0";
            DATOS.PRECIO_LISTA = item.PRECIO_UNITARIO;
            DATOS.PRECIO_VENTA = item.PRECIO_UNITARIO;
            DATOS.IMPORTE = item.TOTAL / item.CANTIDAD;
            DATOS.IVA_DISCRIMINADO = item.IVA_DISCRIMINADO;
            DATOS.IMPUESTO_DISCRIMINADO = item.IMPUESTO_DISCRIMINADO;
            DATOS.SUBTOTAL = 0;
            DATOS.DESC_REC_TEXTO = "Descuento";
            DATOS.TIPO = 0;
            DATOS.DESC_REC_IMPORTE = 0;
            DATOS.TOTAL = "0";
            DATOS.COD_DEPOSITO_INGRESO = item.COD_DEPOSITO_INGRESO ? item.COD_DEPOSITO_INGRESO : 0;
            DATOS.COD_DEPOSITO_EGRESO = item.COD_DEPOSITO_EGRESO;
            DATOS.CONDICION_IMPUESTO = item.CONDICION_IMPUESTO || "No gravado";
            DATOS.ORDEN = item.ORDEN;
            DATOS.NETO = item.NETO;
            DATOS.IVA_NO_DISCRIMINADO = item.IVA_NO_DISCRIMINADO;
            DATOS.IMPUESTO_NO_DISCRIMINADO = item.IMPUESTO_NO_DISCRIMINADO;
            DATOS.COMPUESTO = "";
            DATOS.ORDEN_ASOCIADO_COMPUESTO = "";
            DATOS.ORDEN_ASOCIADO = "";
            DATOS.IMPORTE_MODIFICADO = "0";
            DATOS.IMPRESO = "";
            DATOS.LECTURA = "";
            DATOS.OBSERVACIONES = "";
            DATOS.LOTE = "";
            DATOS.FECHA_VENCIMIENTO = "";
            DATOS.COD_UNIDAD_FRACCION = "";
            DATOS.EXCLUIR_LOTE = 1;
            datagrid.push(DATOS);
        });

        // Llenar la grilla con la nueva estructura
        FuncionesGrillas.llenarGrillaConPost('TABDETALLE', datagrid, async function () {
            let TABDETALLE = FuncionesGrillas.data('TABDETALLE').filas;
            // Actualizar los precios de todas las filas (excepto la primera)
            for (var x = 1; x < TABDETALLE.length; x++) {
                await actualizarFilaGrilla('TABDETALLE', x);
            }
            FuncionesGrillas.recargar("TABDETALLE");
            CalcularTotales();
            Es_Articulo_Fraccion = false;
        });
    }
}

//#region configuracion de alerta
function mostrarMensajeError(mensaje) {
    showMessage("Error", mensaje, "error");
}

function mostrarMensajeAtencion(mensaje) {
    showMessage("Atención", mensaje, "warning");
}

function mostrarMensajeExito(mensaje) {
    showMessage("Procesado", mensaje, "success");
}

function mostrarMensajeExitoConfirma(mensaje, funcionejecuta) {
    showMessageConfirm("Procesado", mensaje, "success", funcionejecuta)
}

function mostrarMensajeConfirmaSiNo(mensaje, funcionejecutasi, funcionejecutano) {
    showMessageYesNo("Atención", mensaje, "warning", funcionejecutasi, funcionejecutano)
}

// Función para mostrar mensajes de error
function showMessage(title, message = "", icono = "") {
    if (existePrecompilador("PRJ_AMSA") && existePrecompilador("PRJ_PARAGUAY"))
        setTimeout(function () { Swal.fire(title, message, icono) }, 100);
    else
        BSAlert(message);
}

function showMessageConfirm(title, message = "", icono = "", callback = function () { }) {
    if (existePrecompilador("PRJ_AMSA") && existePrecompilador("PRJ_PARAGUAY"))
        setTimeout(function () {
            Swal.fire({
                title: title,
                html: message,
                icon: icono,
                allowOutsideClick: false,
                allowEscapeKey: false,
                timer: null,
                willClose: () => {
                    if (callback && typeof callback === 'function') {
                        callback();
                    }
                }
            });
        }, 100);
    else
        BSAlert(message, "info", callback);

}

function showMessageYesNo(title, message = "", icono = "", confirmCallback = function () { }, cancelCallback = function () { }) {
    if (existePrecompilador("PRJ_AMSA") && existePrecompilador("PRJ_PARAGUAY"))
        setTimeout(function () {
            Swal.fire({
                title: title,
                html: message,
                icon: icono,
                showCancelButton: true,
                allowOutsideClick: false,
                allowEscapeKey: false,
                confirmButtonText: 'Sí',
                cancelButtonText: 'No'
            }).then((result) => {
                if (result.isConfirmed) {
                    if (typeof confirmCallback === 'function') {
                        confirmCallback();
                    }
                } else if (result.dismiss === Swal.DismissReason.cancel) {
                    if (typeof cancelCallback === 'function') {
                        cancelCallback();
                    }
                }
            });
        }, 100);
    else
        BSConfirm(message, confirmCallback, cancelCallback);
}
//#endregion

//#region mostrar reporte 
function mostrarReporte(nom_reporte, params, callback) {
    const reporte = generarReporte(nom_reporte, params);
    if (reporte.errorpdf) {
        console.error("No se pudo generar el reporte.");
        if (typeof callback === 'function') {
            showMessageConfirm("Atención", reporte.errorpdf, "warning", callback);
        }
        else
            mostrarMensajeAtencion(reporte.errorpdf);
        return;
    }
    const link = reporte.rutapdf;
    // Eliminar modales anteriores
    $('.pdf-modal').remove();

    const modalId = 'pdfModal-' + Date.now();
    const modalHTML = `
        <div class="modal fade pdf-modal" id="${modalId}" tabindex="-1">
            <div class="modal-dialog modal-lg modal-dialog-centered">
                <div class="modal-content">
                    <div class="modal-header bg-dark text-white">
                        <h5 class="modal-title">Informe</h5>
                        <button type="button" id="btnCloseHeader-${modalId}" class="btn-close btn-close-white" aria-label="Close"></button>
                    </div>
                    <div class="modal-body" style="height: 70vh;">
                        <iframe src="${link}" width="100%" height="100%" style="border:none;"></iframe>
                    </div>
                    <div class="modal-footer">
                        <button type="button" id="btnCloseFooter-${modalId}" class="btn btn-dark">Cerrar</button>
                    </div>
                </div>
            </div>
        </div>
    `;

    // Insertar el modal en el DOM
    $('body').append(modalHTML);

    // Inicializar el modal
    const modalEl = document.getElementById(modalId);
    const modal = new bootstrap.Modal(modalEl, {
        backdrop: 'static',  // Esto evita que se cierre al hacer clic fuera
        keyboard: false      // Esto evita que se cierre con ESC
    });

    // Mostrar el modal
    modal.show();

    // Función para cerrar y limpiar
    const closeModal = () => {
        modal.hide();
        setTimeout(() => {
            $(modalEl).remove();
            typeof callback === 'function' && callback(true);
        }, 300);
    };

    // Manejadores de click para los botones de cierre
    $(`#btnCloseHeader-${modalId}, #btnCloseFooter-${modalId}`).on('click', closeModal);

    // Eliminar completamente el manejador de clic en el modal
    // Esto es lo que soluciona tu problema específico
    // $(modalEl).on('click', function(e) {...}); // <-- DEBES ELIMINAR ESTE BLOQUE
}

function generarReporte(Reporte, parametros) {

    $(".spinner2").show();
    let rutapdf = "";
    let errorpdf = "";
    parametros._nombreReporte_ = Reporte;
    parametros.folder = "others";
    parametros.codUsuario = _cod_usuario;
    WebapiJKMT.llamada({
        destino: "webservice",
        controlador: "stimulsoft",
        metodo: "getreportpdf",
        asincrono: false,
        tipo: "post",
        mime: 'application/x-www-form-urlencoded; charset=ISO-8859-1',
        data: parametros,
        completado: function (resultado, tipo) {
            rutapdf = WebapiJKMT.webservice + "/" + resultado.URL;
            $(".spinner2").hide();
        },
        error: function (error) {
            errorpdf = error;
            $(".spinner2").hide();
        }
    });

    return {
        rutapdf: rutapdf,
        errorpdf: errorpdf
    };
    //return rutapdf;
}


async function CallWebServiceLocal(consulta, parametros = {}) {
    try {
        $(".spinner2").show();

        return await new Promise((resolve) => {
            WebserviceJKMT.Ejecutar(
                consulta,
                parametros,
                function (resultados) {
                    resolve(resultados);
                },
                function (error) {
                    alert(error);
                    resolve([]); // Devolvemos array vacío en caso de error
                }
            );
        });
    } catch (error) {
        console.error("Error en CallWebServiceLocal:", error);
        BSAlert("Ocurrió un error durante el proceso");
        throw error;
    } finally {
        $(".spinner2").hide();
    }
}
//#endregion

//#region buscador de propuesta servicio
function buscarPropuesta() {
    const param = {
        COND_COD_CLIENTE: $("#txtCodigoCliente").val() || undefined,
        COND_PROP: $("#TXTPROPUESTA").val() || undefined,
        SOLO_ACTIVAS: 1
    }
    limpiarPropuesta();
    BrowsersJKMT.Iniciar("PROC_GET_PROPUESTAS_FAC", param,
        function (fila) {
            asignarPropuesta(fila);
        }, function () {

        });
}

function asignarPropuesta(fila) {
    $("#TXTPROPUESTA").val(fila.PROPUESTA);
    $("#COD_PROPUESTA").val(fila.COD_PROPUESTA);
    asignarclientes({ COD_CLIENTE_ENTRADA: fila.COD_CLIENTE });
}

function limpiarPropuesta() {
    $("#TXTPROPUESTA").val("");
    $("#COD_PROPUESTA").val("");
    let $header = $("#tabDatosTalonario.card.card-default");
    $header.find(".info-cliente").remove(); // elimina el bloque de cliente
}

function buscarServicio() {
    const valorBusqueda = $("#TXTSERVICIO").val();

    // Igual criterio que BuscarCliente: si es numérico busca por código, si es texto busca por extinto
    const param = {
        COND_CODIGO: (valorBusqueda && !isNaN(valorBusqueda)) ? valorBusqueda : undefined,
        COND_CLIENTE: undefined,
        COND_EXTINTO: (valorBusqueda && isNaN(valorBusqueda)) ? valorBusqueda : undefined
    }
    limpiarServicio();
    BrowsersJKMT.Iniciar("PROC_GET_CONSULTA_SERV", param,
        function (fila) {
            asignarServicio(fila);
        }, function () {

        });
}

function asignarServicio(fila) {
    $("#TXTSERVICIO").val(fila.CODIGO);
    $("#COD_SERVICIO_SEPELIO").val(fila.COD_SERVICIO_SEPELIO);
    mostrarIndicadorServicio(true, fila.CODIGO);

    if (existePrecompilador("PRJ_FUTURO")) {
        // Mostrar extinto (usamos fila.NOMBRE o un valor por defecto)
        mostrarExtinto(fila.NOMBRE || fila.CODIGO);
        // No se asigna cliente
    } else {
        // Comportamiento normal: asignar cliente
        //asignarclientes({ COD_CLIENTE_ENTRADA: fila.COD_CLIENTE });
    }
}

// Función para limpiar el indicador y los campos de servicio
function limpiarServicio() {
    $("#TXTSERVICIO").val("");
    $("#COD_SERVICIO_SEPELIO").val("");
    mostrarIndicadorServicio(false);
    limpiarExtinto();   // Eliminar el badge de extinto
}
// Muestra u oculta el indicador de "Servicio" en el header de Datos del Talonario
function mostrarIndicadorServicio(mostrar, codigoServicio) {
    let $header = $("#tabDatosTalonario .card-header");
    let $servicio = $header.find(".info-servicio");

    if (mostrar && codigoServicio) {
        let html = `<span class="info-servicio ms-3 text-warning mr-3">
                        <i class="fas fa-tag"></i> Servicio: ${codigoServicio}
                    </span>`;
        if ($servicio.length) {
            $servicio.replaceWith(html);
        } else {
            // Inserta antes del ícono de toggle (o al final si no existe)
            let $toggle = $header.find(".toggle-icon");
            if ($toggle.length) {
                $toggle.before(html);
            } else {
                $header.append(html);
            }
        }
    } else {
        $servicio.remove();
    }
}

// Muestra el nombre del extinto en el header (solo para PRJ_FUTURO)
function mostrarExtinto(nombre) {
    let $header = $("#tabDatosTalonario .card-header");
    // Extinto, servicio y cliente coexisten en el header (igual que el badge de servicio)
    let $extinto = $header.find(".info-extinto");
    let html = `<span class="info-extinto ms-3 text-info">
                    <i class="fas fa-user-slash"></i> Extinto: ${nombre}
                </span>`;
    if ($extinto.length) {
        $extinto.html(html);
    } else {
        let $toggle = $header.find(".toggle-icon");
        if ($toggle.length) {
            $toggle.before(html);
        } else {
            $header.append(html);
        }
    }
}

// Elimina el indicador de extinto
function limpiarExtinto() {
    $("#tabDatosTalonario .card-header .info-extinto").remove();
}

function BuscaCarnet() {
    const parametros = {
        COD_CONFIGURACION_ING: $("#TXTCOD_CONFIG").val() || undefined,
        ENTRADA_NRO_DOCUMENTO: $("#TXTNRO_DOCU").val() || undefined,
        SOLO_ACTIVO: 1,
    };
    limpiarCarnet();
    BrowsersJKMT.Iniciar('CONSULTA_CO_TITULAR_FILTRO', parametros,
        function (fila) {
            if (fila) {
                llenarCarnet(fila);
            }
        },
        function (error) {
        });
}

function llenarCarnet(fila) {
    $("#TXTCOD_CONFIG").val(fila.COD_CONFIGURACION);
    $("#COD_CONFIGURACION").val(fila.COD_CONFIGURACION);
    asignarclientes({ COD_CLIENTE_ENTRADA: fila.COD_CLIENTE });
}

function limpiarCarnet() {
    $("#TXTCOD_CONFIG").val("");
    $("#COD_CONFIGURACION").val("");
}

function asignarclientes(param = { COD_CLIENTE_ENTRADA: undefined }) {
    const dtsCliente = CallWebService("PROC_GET_CLIENTES_X_CODIGO", param);
    if (dtsCliente?.length > 0) {
        const dtCliente = dtsCliente[0];
        $("#txtCodigoCliente").val(dtCliente.COD_CLIENTE);
        $("#TXTCLIENTE").val(dtCliente.NOMBRE);
        $("#TXTNRO_DOCU").val(dtCliente.NRO_DOCUMENTO);
        $("#TXTEMAIL").val(dtCliente.EMAIL);
    }
}

function CerrarModalAbm(clave) {
    $("#MODAL_CLIENTE").modal("hide");
    if (clave)
        asignarclientes({ COD_CLIENTE_ENTRADA: clave });
}
//#endregion

async function actualizarFilaGrilla(tabla, rowIndex, callback) {
    // 1?? Obtener y actualizar la fila
    let fila = FuncionesGrillas.fila(tabla, rowIndex);
    if (typeof callback === "function") {
        callback(fila); // el callback aplica cambios (ej. modificar PRECIO_LISTA)
    }

    FuncionesGrillas.data(tabla, rowIndex).fila[rowIndex] = fila;

    // 2?? Procesar la lógica de cálculo y refresco
    FuncionesGrillas.removeFilaActiva(tabla, rowIndex);

    Es_Articulo_Fraccion = true;
    await CalcularValoresDeFilaDeGrilla(rowIndex, false);
    Es_Articulo_Fraccion = false;

    // 3?? Refrescar solo una vez
    FuncionesGrillas.recargar(tabla);

    // 4?? Actualizar visual y totales
    //fomartearCampos();
    CalcularTotales();
}

// Las grillas DataTables (scrollX/scrollY) calculan mal el ancho de columnas
// cuando se inicializan con el panel oculto (display:none) -> el header queda
// desalineado del body. Se recalcula apenas el panel vuelve a estar visible.
function ajustarGrillasEnPanel(panelBody) {
    if (!panelBody.is(':visible')) return;
    panelBody.find('table').each(function () {
        if ($.fn.DataTable.isDataTable(this)) {
            $(this).DataTable().columns.adjust().draw(false);
        }
    });
}

function mostrarPanel(id) {
    let panel = $(`#${id}`);
    let panelBody = panel.find('.card-body, .collapse').first();
    let icon = panel.find('.toggle-icon');

    panelBody.slideDown(300, function () {
        ajustarGrillasEnPanel(panelBody);
    });
    icon.removeClass('fa-chevron-down').addClass('fa-chevron-up');
}

function ocultarPanel(id) {
    let panel = $(`#${id}`);
    let panelBody = panel.find('.card-body, .collapse').first();
    let icon = panel.find('.toggle-icon');

    panelBody.slideUp(300);
    icon.removeClass('fa-chevron-up').addClass('fa-chevron-down');
}

function togglePanel(id) {
    let panel = $(`#${id}`);
    let panelBody = panel.find('.card-body, .collapse').first();
    let icon = panel.find('.toggle-icon');

    panelBody.slideToggle(300, function () {
        ajustarGrillasEnPanel(panelBody);
    });
    icon.toggleClass('fa-chevron-up fa-chevron-down');
}


async function withSpinner(asyncFn, errorMessage = "Ocurrió un error durante el proceso") {
    try {
        $(".spinner2").show();
        return await asyncFn();
    } catch (error) {
        $(".spinner2").hide();
        console.error("Error en withSpinner:", error);
        throw error; // Opcional: re-lanza el error si necesitas manejarlo fuera
    } finally {
        $(".spinner2").hide();
    }
}

function elminarfilalote(fila) {
    BSConfirm("¿Esta seguro que desea eliminar el registro?",
        function () {
            FuncionesGrillas.eliminarFilaInline('GRID_LOTE', fila); //BSAlert(event["data"].row);
        },
        function () { });
}

async function continuarMovimientoFondoInterno(codMovFondo) {
    let datos = {
        COD_TALONARIO: Talonario_SinJS.getCodTalonario(),
        NRO_COMPROBANTE: $("#COD_NRO_SEMI").val() || Talonario_SinJS.getNroComprobante(),
        COD_MOVIMIENTO_FONDO_ENTRA: codMovFondo
    };

    let ds = await CallWebServiceLocal("PROC_GRABAR_CBTE_DESDE_SEMI", datos);
    if (ds) {
        if (ds.length > 0) {
            Session("_ses_NRO_COMPROBANTE_FC", ds[0].NRO_COMPROBANTE_GEN);
            nroComprobante = ds[0].NRO_COMPROBANTE_GEN.toString().trim();

            if ($("#ddlAsiento").val() !== "") {
                await generarAsiento(Talonario_SinJS.getCodTalonario(), nroComprobante, $("#ddlAsiento").val());
            }

            // Generar Cobertura 
            if ($("#COD_COBERTURA").val()) {
                generarCobertura(Talonario_SinJS.getCodTalonario(), nroComprobante, $("#COD_COBERTURA").val());
            }

            // Ticket 75132 - 2026-11-27: con modelo de movimiento de fondos el cobro llega por
            // parámetro (codMovFondo); la global movFondo acá está vacía y el recibo no salía.
            mostrarReporteComprobante(Talonario_SinJS.getCodTalonario(), nroComprobante, codMovFondo);

        }
        else {
            BSAlert('Ocurrió un error al letentar grabar la imputación. El dataSet no devolvió filas.');
            return;
        }
    }
    else {
        BSAlert('Ocurrió un error al letentar grabar la imputación. El dataSet no devolvió tabla.');
        return;
    }
}
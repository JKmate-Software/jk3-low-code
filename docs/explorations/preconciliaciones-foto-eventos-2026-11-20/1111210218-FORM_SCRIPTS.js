DATOSLOGIN();
let FILTRO_CON_BAN = 0;
let FILTRO_CARTOLA = 0;
$('.container').css("max-width", "95%");

function abrirModalDetalle(cod_mov_fondo){
    $("#iframe_detalle").attr("src",`/abm/ver_movimientos_fondos?COD_MOVIMIENTO_FONDO=${cod_mov_fondo}&modoabm=1`);
    $("#MODAL_DETALLE").modal("show");
}

function CargarDatosSistemaActual() {
    $("#CONTROL_FORM_111121451").hide();
    $("#txtFechaDesde").val(moment().startOf('year').format('YYYY-MM-DD'));
    $("#txtFechaHasta").val(moment().endOf('year').format('YYYY-MM-DD'));
    $("#txtFechaDesdePendientes").val(moment().startOf('year').format('YYYY-MM-DD'));
    $("#txtFechaHastaPendientes").val(moment().endOf('year').format('YYYY-MM-DD'));
    LimpiarGrilla();
    FuncionesGrillas.modoMultiseleccion(1, 'GRILLAMOVIMIENTOSSISTEMA');
    FuncionesGrillas.modoMultiseleccion(1, 'GRILLAMOVIMIENTOSCARTOLA');
    FuncionesGrillas.modoMultiseleccion(1, 'GRILLAMOVIMIENTOSSISTEMAMANUAL');
    FuncionesGrillas.modoMultiseleccion(1, 'GRILLAMOVIMIENTOSCARTOLAMANUAL');
    FuncionesGrillas.activarBuscador('GRILLAMOVIMIENTOSSISTEMAMANUAL', 1);
    FuncionesGrillas.activarBuscador('GRILLAMOVIMIENTOSCARTOLAMANUAL', 1);
    FuncionesGrillas.activarBuscador('GRILLAMOVIMIENTOSSISTEMA', 1);
    FuncionesGrillas.activarBuscador('GRILLAMOVIMIENTOSCARTOLA', 1);
    fnCalcularTotales();
}

function CargarRangoFechas() {
    $("#txtFechaDesde").val("");
    $("#txtFechaDesdePendientes").val("");
    $("#txtFechaHasta").val("");
    $("#txtFechaHastaPendientes").val("");

    var param = {}
    if ($("#ddlConciliaciones").val()) {
        param.COD_CONCILIACION_ENTRA = $("#ddlConciliaciones").val();
        var dsConciliacion = CallWebService("PROC_GET_CONCILIACION_X_CODIGO", param);
        if (dsConciliacion && dsConciliacion.length > 0) {
            if (dsConciliacion[0].FECHA_EXTRACTO_DESDE) {
                $("#txtFechaDesde").val(moment(dsConciliacion[0].FECHA_EXTRACTO_DESDE).format('YYYY-MM-DD'));
                $("#txtFechaDesdePendientes").val(moment(dsConciliacion[0].FECHA_PENDIENTE_DESDE).format('YYYY-MM-DD'));
            }
            if (dsConciliacion[0].FECHA_EXTRACTO_HASTA) {
                $("#txtFechaHasta").val(moment(dsConciliacion[0].FECHA_EXTRACTO_HASTA).format('YYYY-MM-DD'));
                $("#txtFechaHastaPendientes").val(moment(dsConciliacion[0].FECHA_PENDIENTE_HASTA).format('YYYY-MM-DD'));
            }
        }
    }
}

function ConciliacionAutomatica() {
    if (DatosValidos()) {
        dsdatos = {
            COD_CONCILIACION_BANCARIA: $("#ddlConciliaciones").val(),
            COD_USUARIO_CONCILIA: _cod_usuario,
            COD_CUENTA_CONCILIA: $("#ddlCuentasDeFondos").val(),
            FECHA_DESDE: $("#txtFechaDesdePendientes").val(),
            FECHA_HASTA: $("#txtFechaHastaPendientes").val(),
            FILTRO_CONCILIACION: FILTRO_CON_BAN,
            FILTRO_CARTOLA: FILTRO_CARTOLA
        }
        let dsConciliar = CallWebService("PROC_CONCILIACION_CARTOLAS_JK3", dsdatos);
    }
}

async function TraerDatos() {
    return conSpinner(async () => {
        if (DatosValidos()) {
            //ESTE MÉTODO HACE EL CRUCE ENTRE DET_CONCILIACIONES_BANCARIAS Y CARTOLAS_BANCOS_DET_CONCILIA
            await TraerDatosPendientes();
        }
    }, "Error al guardar el comprobante"); // Mensaje personalizado para errores
}

$("#TAB_Conciliado").click(function () {
    if (DatosValidos())
        TraerDatosDeConciliacionesConConciliacionCartolas();
});

$("#TAB_Pendiente").click(async function () {
    if (DatosValidos())
        await TraerDatosPendientes();
});


function DatosValidos() {
    var resultado = true;
    if (!$("#ddlCuentasDeFondos").val()) {
        BSAlert('Debe seleccionar una cuenta de fondo.');
        resultado = false;
        return resultado;
    }
    if (!$("#ddlConciliaciones").val()) {
        BSAlert('Debe seleccionar una conciliación.');
        resultado = false;
        return resultado;
    }

    var FECHA_DESDE = $("#txtFechaDesde").val();
    var FECHA_HASTA = $("#txtFechaHasta").val();
    if (FECHA_DESDE && FECHA_HASTA) {
        FECHA_DESDE = moment(FECHA_DESDE, 'DD/MM/YYYY').format('YYYY-MM-DD');
        FECHA_HASTA = moment(FECHA_HASTA, 'DD/MM/YYYY').format('YYYY-MM-DD');
        if (new Date(FECHA_DESDE) > new Date(FECHA_HASTA)) {
            BSAlert("Cuentas de Fondos <br> La fecha desde no puede superar a la fecha hasta.");
            return false;
        }
    } else {
        BSAlert("Cuentas de Fondos <br> Debe ingresar el margen de fecha desde / hasta.");
        return false;
    }

    var FECHA_DESDE_2 = $("#txtFechaDesdePendientes").val();
    var FECHA_HASTA_2 = $("#txtFechaHastaPendientes").val();
    if (FECHA_DESDE_2 && FECHA_HASTA_2) {
        FECHA_DESDE_2 = moment(FECHA_DESDE_2, 'DD/MM/YYYY').format('YYYY-MM-DD');
        FECHA_HASTA_2 = moment(FECHA_HASTA_2, 'DD/MM/YYYY').format('YYYY-MM-DD');
        if (new Date(FECHA_DESDE_2) > new Date(FECHA_HASTA_2)) {
            BSAlert("Rango de fechas pendientes <br> La fecha desde no puede superar a la fecha hasta.");
            return false;
        }
    } else {
        BSAlert("Rango de fechas pendientes <br> Debe ingresar el margen de fecha desde / hasta.");
        return false;
    }
    return resultado;
}

function TraerDatosDeConciliacionesConConciliacionCartolas() {
    //LimpiarGrilla();
    var dtConciliacion = {
        COD_CONCILIACION_BANCARIA: $("#ddlConciliaciones").val(),
        COD_USUARIO_CONCILIA: _cod_usuario,
        COD_CUENTA_CONCILIA: $("#ddlCuentasDeFondos").val(),
        FECHA_DESDE: $("#txtFechaDesdePendientes").val(),
        FECHA_HASTA: $("#txtFechaHastaPendientes").val(),
        CON_IMPRESION: 0
    }
    var dsConciliacion = CallWebService("PROC_CONCILIACION_CARTOLAS_CONC", dtConciliacion);
    if (dsConciliacion) {
        for (var x = 0; x < dsConciliacion.length; x++) {
            botones = "";
            botones = "<a style=\"padding: 0px 10px 0px 10px !important;color: white;cursor: pointer;\" onclick = \"Desconciliar('" + dsConciliacion[x].CODIGO_INTERNO + "'); return false;\" class=\"btn btn-icons btn-lg btn-secondary\" data-toggle=\"tooltip\" data-placement=\"top\" title=\"Borrar\"><i class=\"far fa-trash-alt\"></i></a> \n";
            dsConciliacion[x].ACCION = botones;
        }
        FuncionesGrillas.llenarGrilla("GRILLAMOVIMIENTOSSISTEMA", dsConciliacion);
        pintardebe("GRILLAMOVIMIENTOSSISTEMA");
        $("#lblCantRegistrosMovimientosSistema").text(SeparadordeMiles(dsConciliacion.length));
    }
    // LUEGO AGREGO A LA GRILLA DE CARTOLAS QUE REPRESENTA A CARTOLAS_BANCOS_DET_CARTOLAS LOS ITEMS PARA HACER EL CRUCE MANUALMENTE EN CASO DE SER NECESARIO                
    var dtMovimientosCartolas = {
        COD_CONCILIACION_BANCARIA_ENTRA: $("#ddlConciliaciones").val(),
        COD_CUENTA_FONDO_ENTRA: $("#ddlCuentasDeFondos").val()
    }
    var dsMovimientosCartolas = CallWebService("PROC_GET_MOVIMIENTOS_CARTOL_TMP", dtMovimientosCartolas);
    if (dsMovimientosCartolas) {
        for (var x = 0; x < dsMovimientosCartolas.length; x++) {
            botones = "";
            botones = "<a style=\"padding: 0px 10px 0px 10px !important;color: white;cursor: pointer;\" onclick = \"Desconciliar('" + dsMovimientosCartolas[x].CODIGO_INTERNO + "'); return false;\" class=\"btn btn-icons btn-lg btn-secondary\" data-toggle=\"tooltip\" data-placement=\"top\" title=\"Borrar\"><i class=\"far fa-trash-alt\"></i></a> \n";
            dsMovimientosCartolas[x].ACCION = botones;
        }
        FuncionesGrillas.llenarGrilla("GRILLAMOVIMIENTOSCARTOLA", dsMovimientosCartolas);
        pintardebe("GRILLAMOVIMIENTOSCARTOLA");
        $("#lblCantRegistrosMovimientosCartola").text(SeparadordeMiles(dsMovimientosCartolas.length));
    }
}

async function TraerDatosPendientes() {
    //LimpiarGrilla();
    var dtConciliacionManuales = {
        PCOD_USUARIO: _cod_usuario,
        PCOD_CONCILIACION_BANCARIA: $("#ddlConciliaciones").val(),
        PFECHA_DESDE_MOV: $("#txtFechaDesdePendientes").val(),
        PFECHA_HASTA_MOV: $("#txtFechaHastaPendientes").val()
    }
    var dsfiltroConBanc =  await CallWebServiceLocal("PROC_GEN_SEMI_CONCILIACION_BANC", dtConciliacionManuales);

    if (dsfiltroConBanc) {
        if (dsfiltroConBanc.length > 0) {
            FILTRO_CON_BAN = dsfiltroConBanc[0].FILTRO;
        }
    }
    var dtMovimientosCartolasManuales = {
        COD_CONCILIACION_BANCARIA_ENTRA: $("#ddlConciliaciones").val(),
        COD_CUENTA_FONDO_ENTRA: $("#ddlCuentasDeFondos").val()
    }
    var dsfiltroMovCart =  await CallWebServiceLocal("PROC_GEN_MOVIMIEN_CARTOL", dtMovimientosCartolasManuales);
    if (dsfiltroMovCart) {
        if (dsfiltroMovCart.length > 0) {
            FILTRO_CARTOLA = dsfiltroMovCart[0].FILTRO;

        }
    }
    BSConfirm("¿Desea conciliar algunos movimientos de forma automática?",
        function () {
            ConciliacionAutomatica();
            llenarGrillaSistemaManual(FILTRO_CON_BAN);
            llenarGrillaCartolasManual(FILTRO_CARTOLA);
        },
        function () {
            llenarGrillaSistemaManual(FILTRO_CON_BAN);
            llenarGrillaCartolasManual(FILTRO_CARTOLA);
        });
}

function llenarGrillaSistemaManual(FILTRO) {
    var dsConciliacionManuales = CallWebService("PROC_GET_SEMI_CONCILIACION_BANC", { PFILTRO: FILTRO });
    if (dsConciliacionManuales) {
        dsConciliacionManuales.forEach( el => {
            el.VER_DETALLE = `<button type='button' type='button' class='btn btn-primary ver' onclick='abrirModalDetalle(${el.COD_MOVIMIENTO_FONDO})'><span title='Ver' class='fa fa-eye'></span></button>`;
        })
        FuncionesGrillas.llenarGrilla("GRILLAMOVIMIENTOSSISTEMAMANUAL", dsConciliacionManuales);

        $("#lblCantRegistrosMovSistemaPendientes").text(SeparadordeMiles(dsConciliacionManuales.length));
    }
}

function llenarGrillaCartolasManual(FILTRO) {
    var dsMovimientosCartolasManuales = CallWebService("PROC_GET_SEMI_CARTOL_NO_CONC", { PFILTRO: FILTRO });
    if (dsMovimientosCartolasManuales) {
        FuncionesGrillas.llenarGrilla("GRILLAMOVIMIENTOSCARTOLAMANUAL", dsMovimientosCartolasManuales);
        pintardebe("GRILLAMOVIMIENTOSCARTOLAMANUAL");
        $("#lblCantRegistrosMovCartolaPendientes").text(SeparadordeMiles(dsMovimientosCartolasManuales.length));
    }
}

function LimpiarGrilla() {
    FuncionesGrillas.limpiarGrilla("GRILLAMOVIMIENTOSSISTEMA");
    FuncionesGrillas.limpiarGrilla("GRILLAMOVIMIENTOSCARTOLA");
    FuncionesGrillas.limpiarGrilla("GRILLAMOVIMIENTOSSISTEMAMANUAL");
    FuncionesGrillas.limpiarGrilla("GRILLAMOVIMIENTOSCARTOLAMANUAL");
    $("#lblCantRegistrosMovimientosSistema").text("0");
    $("#lblCantRegistrosMovimientosCartola").text("0");
    $("#lblCantRegistrosMovSistemaPendientes").text("0");
    $("#lblCantRegistrosMovCartolaPendientes").text("0");
}

function fnGrillaTotalizarColumnaEnGrilla(grilla, columna) {
    const seleccionados = FuncionesGrillas.seleccionado(grilla);
    let total = 0;

    for (const sel of seleccionados) {
        const fila = FuncionesGrillas.fila(grilla, sel);
        const valor = parseFloat(fila[columna]) || 0;
        total += valor;
    }

    return total.toFixed(2);
}

function fnGrillaTotalizarColumnaEnGrillaDebeHaberBanco(grilla, columna) {
    const seleccionados = FuncionesGrillas.seleccionado(grilla);
    let total = 0;

    for (const sel of seleccionados) {
        const fila = FuncionesGrillas.fila(grilla, sel);
        const valor = parseFloat(fila[columna]) || 0;
        const tipoSaldo = (fila.TIPO_SALDO || "").trim().toUpperCase();

        if (tipoSaldo === "DEBE") {
            total -= valor;
        } else {
            total += valor;
        }
    }

    return total.toFixed(2);
}


function GenerarConciliaciones() {
    let TotalSelecMovimManual = formatearNumero($("#lblTotalSelecMovimManual").val());
    let TotalSelecCartolaManual = formatearNumero($("#lblTotalSelecCartolaManual").val());
    let DiferenciaMovCar = TotalSelecMovimManual - TotalSelecCartolaManual;
    if (DiferenciaMovCar >= 0 && DiferenciaMovCar <= 0.1) {
        let selSis = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSSISTEMAMANUAL");
        for (let i in selSis) {
            let fila = FuncionesGrillas.fila('GRILLAMOVIMIENTOSSISTEMAMANUAL', selSis[i]);
            FILTRO_CON_BAN = fila.FILTRO;
            let datos = {
                COD_SEMI_CONCILIACION_BANCARTIA: fila.COD_SEMI_CONCILIACION_BANCARTIA,
                ESTADO: 1
            }
            var dtCon = CallWebService("PROC_SET_SEMI_CONCILI_BANCARIA", datos);
        }
        let selCart = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSCARTOLAMANUAL");
        for (let i in selCart) {
            let fila = FuncionesGrillas.fila('GRILLAMOVIMIENTOSCARTOLAMANUAL', selCart[i]);
            FILTRO_CARTOLA = fila.FILTRO;
            let datos = {
                COD_SEMI_CONC_CARTOLA_BANCO: fila.COD_SEMI_CONC_CARTOLA_BANCO,
                ESTADO: 1
            }
            var dtCon = CallWebService("PROC_SET_SEMI_CONCILI_CARTOLA", datos);
        }
        let dtsConciliar = {
            FILTRO_CON_BAN: FILTRO_CON_BAN,
            FILTRO_CARTOLA: FILTRO_CARTOLA,
            PCOD_USUARIO: User_Data.COD_USUARIO
        }
        let dsConcilia = CallWebService("PROC_GRABAR_REL_CARTOLA", dtsConciliar);
        if (dsConcilia) {
            if (dsConcilia.length > 0) {
                if (dsConcilia[0].RESULTADO <= 0) {
                    BSAlert("Ocurrio un error al conciliar los datos");
                    return;
                } else {
                    BSAlert("Los datos fueron procesados");
                    LimpiarGrilla();
                    llenarGrillaSistemaManual(FILTRO_CON_BAN);
                    llenarGrillaCartolasManual(FILTRO_CARTOLA);
                }
            }
        } else {
            BSAlert("Ocurrio un error al conciliar los datos");
            return;
        }

    }
    else {
        BSAlert('Los importes de movimientos de sistema manual y movimientos de cartolas manual no coinciden.');
        return;
    }
}

async function ConciliarFilasSeleccionadas() {
    /// debo grabar en la tabla det_Conciliciaciones_Bancarias con la columna Sel_Temporal en true
    /// tambien tengo que grabar en la tabla varermedia Cartolas_Bancos_Det_Concilia

    if (parseFloat($("#lblTotalSelecMovimManual").val().replace(/[^\d,]/g, "")) == parseFloat($("#lblTotalSelecCartolaManual").val().replace(/[^\d,]/g, ""))) {
        var resultado = 0;
        //let data = FuncionesGrillas.data("GRILLAMOVIMIENTOSSISTEMAMANUAL").filas;
        let selc = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSSISTEMAMANUAL");
        var total = 0;
        for (i in selc) {
            let sel = selc[i];
            let fila = FuncionesGrillas.fila("GRILLAMOVIMIENTOSSISTEMAMANUAL", sel);
            let datos = getrow(fila);
            var dsInsertaDetConciliaTmp = CallWebService("PROC_INSERTA_DET_CONCILIA_TMP", datos);
            if (dsInsertaDetConciliaTmp) {
                if (dsInsertaDetConciliaTmp.length > 0) {
                    if (dsInsertaDetConciliaTmp[0].RESULTADO.toString() === "1") {
                        //let data2 = FuncionesGrillas.data("GRILLAMOVIMIENTOSCARTOLAMANUAL").filas;
                        let selc2 = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSCARTOLAMANUAL");
                        for (x in selc2) {
                            let sel2 = selc2[x];
                            let fila2 = FuncionesGrillas.fila("GRILLAMOVIMIENTOSSISTEMAMANUAL", sel2);//data2[sel2];
                            let datos2 = getrow2(fila2);
                            datos2.ORDEN = dsInsertaDetConciliaTmp[0].ORDEN;
                            var dsInsert = CallWebService("PROC_INSER_CART_BAN_DET_CON_TMP", datos2);
                            if (parseInt(dsInsert[0].RESULTADO) != 1) {
                                BSAlert('Ocurrió un error al intentar guardar temporalmente los movimientos de cartolas manuales.');
                                return;
                            }
                            resultado = parseInt(dsInsert[0].RESULTADO);
                        }
                    }
                    else {
                        resultado = -1;
                        BSAlert('Ocurrió un error al varentar guardar temporalmente los movimientos del sistema manuales.');
                        return;
                    }
                }
                else {
                    resultado = -1;
                    BSAlert('Ocurrió un error al varentar guardar temporalmente los movimientos del sistema manuales.');
                    return;
                }
            }
            else {
                resultado = -1;
                BSAlert('Ocurrió un error al varentar guardar temporalmente los movimientos del sistema manuales.');
                return;
            }
        }

        if (resultado == 1)
            await TraerDatosPendientes();//RecargarDatosDeConciliaciones();//TraerDatosDeConciliacionesConConciliacionCartolas();

        BSAlert('Conciliación manual realizada con éxito.');
        $("#TAB_CONTROL_FORM_111121453").click();
        return;
    }
    else {
        BSAlert('Los importes de movimientos de sistema manual y movimientos de cartolas manual no coinciden.');
        return;
    }
}

function EliminaFilaSelc(GRILLA) {
    let selc = FuncionesGrillas.seleccionado(GRILLA);
    for (let j = 0; j < selc.length; j++) {
        FuncionesGrillas.eliminarFilaInline(GRILLA, selc[j]);
    }
}

function RecargarDatosDeConciliaciones() {
    EliminaFilaSelc("GRILLAMOVIMIENTOSSISTEMAMANUAL");
    EliminaFilaSelc("GRILLAMOVIMIENTOSCARTOLAMANUAL");
    var cant1 = FuncionesGrillas.data("GRILLAMOVIMIENTOSSISTEMAMANUAL").filas.length;
    var cant2 = FuncionesGrillas.data("GRILLAMOVIMIENTOSCARTOLAMANUAL").filas.length;
    $("#lblCantRegistrosMovSistemaPendientes").text(SeparadordeMiles(cant1));
    $("#lblCantRegistrosMovCartolaPendientes").text(SeparadordeMiles(cant2));
    $("#lblCantSelRegistrosMovSistemaPendientes").text("0");
    $("#lblCantSelRegistrosMovCartolaPendientes").text("0");

    fnCalcularTotales();
}

function getrow2(fila) {
    var param = {};
    param.COD_CONCILIA_BANC_ENTRA = $("#ddlConciliaciones").val();
    param.COD_CARTOLA_BANCO_ENTRA = fila.COD_CARTOLA_BANCO;
    param.COD_USUARIO_ENTRA = _cod_usuario;
    param.SEL_TEMPORAL_ENTRA = 1;
    return param;
}

function getrow(fila) {
    var param = {};
    param.COD_CONCILIACION_ENTRA = $("#ddlConciliaciones").val();
    param.CODIGO_ENTRA = fila.CODIGO;
    param.COD_CUENTA_ENTRA = fila.COD_CUENTA;
    param.FECHA_ENTRA = fila.FECHA ? moment(fila.FECHA).format("YYYY-MM-DD") : "";
    if (fila.COMPROBANTE.length > 15)
        fila.COMPROBANTE = fila.COMPROBANTE.substring(0, 15);
    param.COMPROBANTE_ENTRA = fila.COMPROBANTE;
    param.LEYENDA_ENTRA = fila.LEYENDA;
    param.DETALLE_ENTRA = fila.DETALLE;
    param.IMPORTE_ENTRA = fila.IMPORTE;
    param.CONCILIA_ENTRA = fila.CONCILIA;
    param.FECHA_EXTRACTO_ENTRA = fila.FECHAEXTRACTO ? moment(fila.FECHAEXTRACTO).format("YYYY-MM-DD") : "";
    param.TIPO_SALDO_ENTRA = fila.TIPO_SALDO;
    param.COD_MOVIMIENTO_FONDO_ENTRA = fila.COD_MOVIMIENTO_FONDO;
    param.TIPO_CUENTA_ENTRA = fila.TIPO_CUENTA;
    param.NUMERO_CUPON_ENTRA = fila.NUMERO_CUPON;
    param.NUMERO_TARJETA_ENTRA = fila.NUMERO_TARJETA;
    param.COD_CHEQUE_ENTRA = fila.COD_CHEQUE;
    param.FECHA_COBRO_ENTRA = fila.FECHA_COBRO ? moment(fila.FECHA_COBRO).format("YYYY-MM-DD") : "";
    param.COD_USUARIO_ENTRA = fila.COD_USUARIO;
    param.CUOTA_ENTRA = fila.CUOTA;
    param.DE_TERCERO_ENTRA = fila.DETERCERO;
    param.NRO_CUENTA_ENTRA = fila.NRO_CUENTA;
    param.NRO_CHEQUE_ENTRA = fila.NRO_CHEQUE;
    param.SEL_TEMPORAL_ENTRA = 1;
    param.ITEM = fila.ITEM;
    if (fila.COD_CUPON_TARJETA)
        param.COD_CUPON_TARJETA = fila.COD_CUPON_TARJETA;

    return param;
}

function pintardebe(grilla) {
    let datosgrilla = FuncionesGrillas.data(grilla).filas;
    if (datosgrilla.length > 0) {
        $($("#" + grilla).find("table tbody tr")).each(function (i, obj) {
            if (datosgrilla[i].TIPO_SALDO.trim().toUpperCase() === (new String("HABER")).trim())
                $(this).css("background-color", "red");

        });
    }
}

function Desconciliar(CODIGO_INTERNO) {
    BSConfirm("¿Esta seguro que desea desconciliar el Movimiento?",
        function () {
            var ArrCodInterno = CODIGO_INTERNO.split(';');
            for (var j = 0; j < ArrCodInterno.length; j++) {
                if (ArrCodInterno[j].trim() != "") {
                    var resultado = CallWebService("PROC_ELIMINA_DET_CONCILIA_XCOD", { COD_CONCILIACION_ENTRA: $("#ddlConciliaciones").val(), CODIGO_INTERNO_ENTRA: ArrCodInterno[j] })
                    if (resultado[0].RESULTADO != 1) {
                        BSAlert('Ocurrió un error al intentar borrar la selección temporal de la fila seleccionada.');
                        return;
                    }
                }
            }
            TraerDatosDeConciliacionesConConciliacionCartolas();
        },
        function () { });
}

function ContinuarGrabacionDePreCartola() {
    if (DatosValidos()) {
        let selc = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSSISTEMAMANUAL");
        if (selc.length > 0) {
            BSConfirm("Existen movimientos manuales conciliados sin grabar. Debe grabar la conciliación manual o perderá la selección de movimientos manuales concilidos ¿Desea continuar de todas formas?",
                function () {
                    ContinuarGrabacionDePreCartolaFinal();
                },
                function () { });
        }
        else
            ContinuarGrabacionDePreCartolaFinal();

    }
}

function ContinuarGrabacionDePreCartolaFinal() {
    // la grabación debe pasar todo lo que está como temporal a no temporal
    //if (cFunciones.ToDouble(lblTotalSelecMovimManual.Text.trim()) == cFunciones.ToDouble(lblTotalSelecCartolaManual_Copia.Text.trim())) {
    if (parseFloat($("#lblTotalSelecMovimManual").val().replace(/[^\d,]/g, "")) == parseFloat($("#lblTotalSelecCartolaManual").val().replace(/[^\d,]/g, ""))) {
        if (parseFloat($("#lblTotalSelecMovimManual").val().replace(/[^\d,]/g, "")) >= 0) {
            if (grabarConciliacion() != 1) {
                BSAlert('Ocurrió un error al intentar grabar la conciliación. La grabación no se pudo realizar');
                return;
            }
        }
        else {
            BSAlert('El importe total de los movimientos o de las cartolas manuales es cero. Debe ser distinto de cero. Debe seleccionar items de las grillas manuales.');
            return;
        }
    }
    else {
        BSAlert('Los importes de movimientos de sistema manual y movimientos de cartolas manual no coinciden.');
        return;
    }
}

function grabarConciliacion() {
    var resultado = 0;
    var dsresultado = CallWebService("PROC_GRABAR_PRECONCILIACION", { COD_CONCILIACION_ENTRA: $("#ddlConciliaciones").val() });
    if (dsresultado)
        if (dsresultado.length > 0)
            resultado = dsresultado[0].RESULTADO;
    if (resultado == 1) {
        BSAlert('Grabación realizada con éxito.');
        $("#MODAL_CONCIL").modal("hide");
        Continuar_Reporte();
        LimpiarDatos();
        return resultado;
    }
    else {
        BSAlert('Ocurrió un error al intentar grabar la conciliación. La grabación se cancelará');
        resultado = -1;
        return resultado;
    }
}

function LimpiarDatos() {
    JKSelectInstances["ddlCuentasDeFondos"].clean();
    $("#lblTotalSelecMovimSistema").val("0");
    $("#lblTotalSelecCartolaSistema").val("0");
    $("#lblTotalSelecMovimManual").val("0");
    $("#lblTotalSelecCartolaManual").val("0");
    $("#txtFechaDesde").val(moment().startOf('year').format('YYYY-MM-DD'));
    $("#txtFechaHasta").val(moment().endOf('year').format('YYYY-MM-DD'));
    $("#txtFechaDesdePendientes").val(moment().startOf('year').format('YYYY-MM-DD'));
    $("#txtFechaHastaPendientes").val(moment().endOf('year').format('YYYY-MM-DD'));
    LimpiarGrilla();
}

async function Continuar_Reporte() {
    return conSpinner(async () => {
        if (DatosValidos()) {
            var param = {};
            param.PCONCILIACION = $("#ddlConciliaciones").val();
            param.COD_USUARIO_CONCILIA = _cod_usuario;
            param.VER_TODO = $("#Chek_IncluirConc").prop("checked") ? 0 : 1;
            param.FECHA_DESDE_PENDIENTE = $("#txtFechaDesdePendientes").val();
            param.FECHA_HASTA_PENDIENTE = $("#txtFechaHastaPendientes").val();
            await mostrarReporteLocal("SR_Concilia_Asociadas", param);
            //ReporteJKMT.stimulsoft('SR_Concilia_Asociadas', param, 'Conciliaciones', false);
        }
    }, "Error al guardar el comprobante"); // Mensaje personalizado para errores

    // MostrarReporte("SR_Concilia_Asociadas", param);
}

async function verreportPendiente() {
    return conSpinner(async () => {
        if (!DatosValidos())
            return;
        var param = {};
        param.PCONCILIACION = $("#ddlConciliaciones").val();
        param.COD_USUARIO_CONCILIA = _cod_usuario;
        param.VER_TODO = $("#Chek_IncluirConc").prop("checked") ? 1 : 0;
        param.FECHA_DESDE_PENDIENTE = $("#txtFechaDesdePendientes").val();
        param.FECHA_HASTA_PENDIENTE = $("#txtFechaHastaPendientes").val();
        await mostrarReporteLocal("ConciliacionBancaria", param);
        //ReporteJKMT.stimulsoft('ConciliacionBancaria', param, 'Conciliaciones', false);
        // MostrarReporte("ConciliacionBancaria", param);
    }, "Error al guardar el comprobante"); // Mensaje personalizado para errores

}

function LimpiarSeleccionesAutomatizadas(filaConCheckActual) {
    let grillaMovimientosSistema = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSSISTEMA");
    let grillaMovimientosCartola = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSCARTOLA");
    let i;
    if (grillaMovimientosSistema)
        i = grillaMovimientosSistema.filter(grillaMovimientosSistema => grillaMovimientosSistema != filaConCheckActual)
    FuncionesGrillas.seleccion(i, "GRILLAMOVIMIENTOSSISTEMA", false, false);
    FuncionesGrillas.seleccion(grillaMovimientosCartola, "GRILLAMOVIMIENTOSCARTOLA", false, false);
}


function ConcidenciasCartolas(rows, chekd) {
    let row = rows[0];
    let data = FuncionesGrillas.data("GRILLAMOVIMIENTOSSISTEMA").filas;
    let grillaMovimientosCartola = FuncionesGrillas.data("GRILLAMOVIMIENTOSCARTOLA").filas;
    //var chekd = $($("#GRILLAMOVIMIENTOSSISTEMA table " + "input[type='checkbox'][name='_CLAVE_PRIMARIA']")[row]).prop("checked");
    LimpiarSeleccionesAutomatizadas(row);

    var ArrCodInterno = data[row].CODIGO_INTERNO ? data[row].CODIGO_INTERNO.split(';') : "";
    for (var j = 0; j < ArrCodInterno.length; j++) {
        // VERIFICO SI EXISTE EL MISMO CODIGO INTERNO EN LA MISMA GRILLA PARA CHECKEARLO
        for (var i = 0; i < data.length; i++) {
            if (i != row) {
                var codigoInternoMovCartola = data[i].CODIGO_INTERNO ? data[i].CODIGO_INTERNO.trim() : "";
                var ArrCodInternoMovCartola = codigoInternoMovCartola.split(';');
                for (var k = 0; k < ArrCodInternoMovCartola.length; k++) {
                    if (ArrCodInternoMovCartola[k].trim() != "") {
                        var ArrCodInternoSinOrden = ArrCodInterno[j].split('-');
                        var ArrCodInternoMovCartolaSinOrden = ArrCodInternoMovCartola[k].split('-');
                        if (ArrCodInternoSinOrden[0] == ArrCodInternoMovCartolaSinOrden[0]) {
                            //$($("#GRILLAMOVIMIENTOSSISTEMA table " + "input[type='checkbox'][name='_CLAVE_PRIMARIA']")[i]).prop("checked", chekd)
                            //$("#GRILLAMOVIMIENTOSSISTEMA table").DataTable().rows(i).select(chekd);
                            FuncionesGrillas.seleccion(i, "GRILLAMOVIMIENTOSSISTEMA", chekd, false);
                        }
                    }
                }
            }
        }

        // AHORA VERIFICO EN LA GRILLA DE CARTOLAS LAS COINCIDENCIAS
        for (var i = 0; i < grillaMovimientosCartola.length; i++) {
            var codigoInternoMovCartola = grillaMovimientosCartola[i].CODIGO_INTERNO ? grillaMovimientosCartola[i].CODIGO_INTERNO.trim() : "";
            var ArrCodInternoMovCartola = codigoInternoMovCartola.split(';');
            for (var k = 0; k < ArrCodInternoMovCartola.length; k++) {
                if (ArrCodInternoMovCartola[k].trim() != "") {
                    if (ArrCodInterno[j] == ArrCodInternoMovCartola[k]) {
                        //$($("#GRILLAMOVIMIENTOSCARTOLA table " + "input[type='checkbox'][name='_CLAVE_PRIMARIA']")[i]).prop("checked", chekd)
                        //$("#GRILLAMOVIMIENTOSCARTOLA table").DataTable().rows(i).select(chekd);
                        FuncionesGrillas.seleccion(i, "GRILLAMOVIMIENTOSCARTOLA", chekd, false);
                    }
                }
            }
        }
    }
    fnCalcularTotales();
    //let total = fnGrillaTotalizarColumnaEnGrillaDebeHaber('GRILLAMOVIMIENTOSSISTEMA', "IMPORTE");
    let total = fnGrillaTotalizarColumnaEnGrillaDebeHaber('GRILLAMOVIMIENTOSSISTEMA', "UNIDADES");
    // let totalselec = total ? total : "";
    // if (totalselec < 0)
    //     totalselec = totalselec * - 1; 
    let totalSeleccionado = total ? Math.abs(total) : "";
    $("#GRILLAMOVIMIENTOSCARTOLA table").DataTable().search(totalSeleccionado).draw();
    //CantidadSeleccionado();
}

function LimpiarSelecc() {
    let i = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSCARTOLA");
    let x = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSSISTEMA");
    FuncionesGrillas.seleccion(i, "GRILLAMOVIMIENTOSCARTOLA", false, false);
    FuncionesGrillas.seleccion(x, "GRILLAMOVIMIENTOSSISTEMA", false, false);
}

function LimpiarSeleccionesManuales(filaConCheckActual) {
    let grillaMovimientosSistema = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSSISTEMA");
    let grillaMovimientosCartola = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSCARTOLA");
    let i;
    if (grillaMovimientosCartola)
        i = grillaMovimientosCartola.filter(grillaMovimientosCartola => grillaMovimientosCartola != filaConCheckActual);
    FuncionesGrillas.seleccion(i, "GRILLAMOVIMIENTOSCARTOLA", false, false);
    FuncionesGrillas.seleccion(grillaMovimientosSistema, "GRILLAMOVIMIENTOSSISTEMA", false, false);
}

function ConcidenciasMovCartolas(rows, chekd) {
    //for (var n = 0; n < rows.length; j++) {
    let row = rows[0];
    let data = FuncionesGrillas.data("GRILLAMOVIMIENTOSSISTEMA").filas;
    let grillaMovimientosCartola = FuncionesGrillas.data("GRILLAMOVIMIENTOSCARTOLA").filas;
    //var chekd = $($("#GRILLAMOVIMIENTOSCARTOLA table " + "input[type='checkbox'][name='_CLAVE_PRIMARIA']")[row]).prop("checked");
    LimpiarSeleccionesManuales(row);

    var ArrCodInterno = grillaMovimientosCartola[row].CODIGO_INTERNO ? grillaMovimientosCartola[row].CODIGO_INTERNO.split(';') : "";
    for (var j = 0; j < ArrCodInterno.length; j++) {
        if (ArrCodInterno[j].trim() != "") {
            // Verifico primero en la misma grilla si existe el mismo codigo interno para validar
            for (var i = 0; i < grillaMovimientosCartola.length; i++) {
                if (i != row) {
                    var codigoInternoMovCartola = grillaMovimientosCartola[i].CODIGO_INTERNO ? grillaMovimientosCartola[i].CODIGO_INTERNO.trim() : "";
                    var ArrCodInternoMovCartola = codigoInternoMovCartola.split(';');
                    for (var k = 0; k < ArrCodInternoMovCartola.length; k++) {
                        if (ArrCodInternoMovCartola[k].trim() != "") {
                            if (ArrCodInterno[j] == ArrCodInternoMovCartola[k]) {
                                //$($("#GRILLAMOVIMIENTOSCARTOLA table " + "input[type='checkbox'][name='_CLAVE_PRIMARIA']")[i]).prop("checked", chekd)
                                //$("#GRILLAMOVIMIENTOSCARTOLA table").DataTable().rows(i).select(chekd);
                                FuncionesGrillas.seleccion(i, "GRILLAMOVIMIENTOSCARTOLA", chekd, false);
                            }
                        }
                    }
                }
            }
            // VERIFICO SI EXISTE EL MISMO CODIGO INTERNO EN LA MISMA GRILLA PARA CHECKEARLO
            for (var i = 0; i < data.length; i++) {
                var codigoInternoMovCartola = data[i].CODIGO_INTERNO ? data[i].CODIGO_INTERNO.trim() : "";
                var ArrCodInternoMovCartola = codigoInternoMovCartola.split(';');
                for (var k = 0; k < ArrCodInternoMovCartola.length; k++) {
                    if (ArrCodInternoMovCartola[k].trim() != "") {
                        if (ArrCodInterno[j] == ArrCodInternoMovCartola[k]) {
                            //$($("#GRILLAMOVIMIENTOSSISTEMA table " + "input[type='checkbox'][name='_CLAVE_PRIMARIA']")[i]).prop("checked", chekd)
                            // $("#GRILLAMOVIMIENTOSSISTEMA table").DataTable().rows(i).select(chekd);
                            FuncionesGrillas.seleccion(i, "GRILLAMOVIMIENTOSSISTEMA", chekd, false);
                        }
                    }
                }
            }

        }
    }
    fnCalcularTotales();
    let total = fnGrillaTotalizarColumnaEnGrillaDebeHaberBanco('GRILLAMOVIMIENTOSCARTOLA', "IMPORTE");
    //let total = fnGrillaTotalizarColumnaEnGrillaDebeHaberBanco('GRILLAMOVIMIENTOSCARTOLA', "UNIDADES");    
    // let totalselec = total ? total : "";
    // if (totalselec < 0)
    //     totalselec = totalselec * - 1;
    let totalSeleccionado = total ? Math.abs(total) : "";
    $("#GRILLAMOVIMIENTOSSISTEMA table").DataTable().search(totalSeleccionado).draw();
    // $("#GRILLAMOVIMIENTOSSISTEMA table").DataTable().column(5).search(totalselec).draw();
    //}
}

function ControlSeleccManualSisma(i) {
    let selcSist = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSSISTEMAMANUAL");
    let selcCart = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSCARTOLAMANUAL");

    let cantSist = selcSist.length;
    let cantCart = selcCart.length;
    if (!existePrecompilador("PRJ_AREVALO")) {
        // Validar si hay más de un ítem en ambas grillas a la vez
        if (cantSist > 1 && cantCart > 1) {
            // Desmarcar el checkbox que se intentó seleccionar        
            BSAlert("No puede seleccionar más de un ítem en ambas grillas a la vez.",
                "Atención",
                function () {
                    FuncionesGrillas.seleccion(i, "GRILLAMOVIMIENTOSSISTEMAMANUAL", false, false);
                })

            return;
        }
    }
    fnCalcularTotales();

    // Totalizar columna "UNIDADES" en grilla de sistema
    //let total = fnGrillaTotalizarColumnaEnGrillaDebeHaber('GRILLAMOVIMIENTOSSISTEMAMANUAL', "IMPORTE");
    let total = fnGrillaTotalizarColumnaEnGrillaDebeHaber('GRILLAMOVIMIENTOSSISTEMAMANUAL', "UNIDADES");
    let totalSeleccionado = total ? Math.abs(total) : "";

    // Si querés usar el total para buscar en otra grilla (descomentá si se usa)
    $("#GRILLAMOVIMIENTOSCARTOLAMANUAL table").DataTable().search(totalSeleccionado).draw();
}

function fnCalcularTotales() {
    //var fTotalGrillaMovSistema = fnGrillaTotalizarColumnaEnGrilla('GRILLAMOVIMIENTOSSISTEMA', "IMPORTE");
    var fTotalGrillaMovSistema = fnGrillaTotalizarColumnaEnGrilla('GRILLAMOVIMIENTOSSISTEMA', "UNIDADES");
    $("#lblTotalSelecMovimSistema").val(formatearNumeroinicio(fTotalGrillaMovSistema));

    var fTotalGrillaMovimientosCartola = fnGrillaTotalizarColumnaEnGrilla('GRILLAMOVIMIENTOSCARTOLA', "IMPORTE");
    //var fTotalGrillaMovimientosCartola = fnGrillaTotalizarColumnaEnGrilla('GRILLAMOVIMIENTOSCARTOLA', "UNIDADES");
    $("#lblTotalSelecCartolaSistema").val(formatearNumeroinicio(fTotalGrillaMovimientosCartola));

    //var fTotalGrillaMovimientosSistemaManual = fnGrillaTotalizarColumnaEnGrillaDebeHaber('GRILLAMOVIMIENTOSSISTEMAMANUAL', "IMPORTE");
    var fTotalGrillaMovimientosSistemaManual = fnGrillaTotalizarColumnaEnGrillaDebeHaber('GRILLAMOVIMIENTOSSISTEMAMANUAL', "UNIDADES");
    $("#lblTotalSelecMovimManual").val(formatearNumeroinicio(fTotalGrillaMovimientosSistemaManual));

    var fTotalGrillaMovimientosCartolaManual = fnGrillaTotalizarColumnaEnGrillaDebeHaberBanco('GRILLAMOVIMIENTOSCARTOLAMANUAL', "IMPORTE");
    //var fTotalGrillaMovimientosCartolaManual = fnGrillaTotalizarColumnaEnGrillaDebeHaberBanco('GRILLAMOVIMIENTOSCARTOLAMANUAL', "UNIDADES");
    $("#lblTotalSelecCartolaManual").val(formatearNumeroinicio(Math.abs(fTotalGrillaMovimientosCartolaManual)));

    let diferenciaConciliacion = fTotalGrillaMovimientosSistemaManual - Math.abs(fTotalGrillaMovimientosCartolaManual);
    $("#lblTotalDiferencia").val(formatearNumeroinicio(diferenciaConciliacion.toFixed(2)));
}


function fnGrillaTotalizarColumnaEnGrillaDebeHaber(grilla, columna) {
    const seleccionados = FuncionesGrillas.seleccionado(grilla);
    let total = 0;

    for (const sel of seleccionados) {
        const fila = FuncionesGrillas.fila(grilla, sel);
        const valor = parseFloat(fila[columna]) || 0;
        const tipoSaldo = (fila.TIPO_SALDO || "").trim().toUpperCase();

        if (tipoSaldo === "DEBE") {
            total += valor;
        } else {
            total -= valor;
        }
    }

    return total.toFixed(2);
}

function ControlSeleccMovManualSisma(i) {
    let selcCart = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSCARTOLAMANUAL");
    let selcSist = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSSISTEMAMANUAL");

    let cantCart = selcCart.length;
    let cantSist = selcSist.length;
    if (!existePrecompilador("PRJ_AREVALO")) {
        // Validación: no permitir más de un ítem seleccionado en ambas grillas
        if (cantCart > 1 && cantSist > 1) {
            BSAlert("No puede seleccionar más de un ítem en ambas grillas a la vez.",
                "Atención",
                function () {
                    FuncionesGrillas.seleccion(i, "GRILLAMOVIMIENTOSCARTOLAMANUAL", false, false);
                })

            return;
        }
    }
    fnCalcularTotales();

    // Totalizar columna "UNIDADES" en grilla de cartola
    let total = fnGrillaTotalizarColumnaEnGrillaDebeHaberBanco('GRILLAMOVIMIENTOSCARTOLAMANUAL', "IMPORTE");
    //let total = fnGrillaTotalizarColumnaEnGrillaDebeHaberBanco('GRILLAMOVIMIENTOSCARTOLAMANUAL', "UNIDADES");
    let totalSeleccionado = total ? Math.abs(total) : "";

    // Filtrar la grilla de sistema con el importe calculado
    $("#GRILLAMOVIMIENTOSSISTEMAMANUAL table").DataTable().search(totalSeleccionado).draw();
}


function ControlSeleccMovManualSismabk(i) {
    var cantFilasSelecGrillaMovimientosSistManual = 0;
    var cantFilasSelecGrillaMovimientosCartManual = 0;
    let selc = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSSISTEMAMANUAL");
    let selc2 = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSCARTOLAMANUAL");
    cantFilasSelecGrillaMovimientosSistManual = selc.length;
    cantFilasSelecGrillaMovimientosCartManual = selc2.length;

    if (cantFilasSelecGrillaMovimientosCartManual > 1) {
        if (cantFilasSelecGrillaMovimientosSistManual > 1) {
            $($("#GRILLAMOVIMIENTOSCARTOLAMANUAL table " + "input[type='checkbox'][name='_CLAVE_PRIMARIA']")[i]).prop("checked", false)
            BSAlert('No puede seleccionar mas de un item en ambas grillas a la vez.');
            return;
        }
    }
    else {
        if (cantFilasSelecGrillaMovimientosSistManual > 1) {
            if (cantFilasSelecGrillaMovimientosCartManual > 1) {
                $($("#GRILLAMOVIMIENTOSCARTOLAMANUAL table " + "input[type='checkbox'][name='_CLAVE_PRIMARIA']")[i]).prop("checked", false)
                BSAlert('No puede seleccionar mas de un item en ambas grillas a la vez.');
                return;
            }
        }
    }
    fnCalcularTotales();
    let total = fnGrillaTotalizarColumnaEnGrillaDebeHaberBanco('GRILLAMOVIMIENTOSCARTOLAMANUAL', "IMPORTE");
    //let total = fnGrillaTotalizarColumnaEnGrillaDebeHaberBanco('GRILLAMOVIMIENTOSCARTOLAMANUAL', "UNIDADES");
    let totalselec = total ? total : "";
    if (totalselec < 0)
        totalselec = totalselec * - 1; 
    $("#GRILLAMOVIMIENTOSSISTEMAMANUAL table").DataTable().search(totalselec).draw();
}

function CantidadSeleccionado() {
    $("#lblCantSelRegistrosMovimientosSistema").text(FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSSISTEMA").length);

    $("#lblCantSelRegistrosMovimientosCartola").text(FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSCARTOLA").length);

    $("#lblCantSelRegistrosMovSistemaPendientes").text(FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSSISTEMAMANUAL").length);

    $("#lblCantSelRegistrosMovCartolaPendientes").text(FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSCARTOLAMANUAL").length);
}

function abrirModalConciliados() {
    if (!DatosValidos())
        return;
    $(".spinner2").show();
    setTimeout("TraerDatosDeConciliacionesConConciliacionCartolas()", 300);
    $(".spinner2").hide();
    $("#MODAL_CONCIL").modal({
        backdrop: 'static',
        keyboard: false
    });
}

/*Fuciones Dreg */
//#region mostrar reporte 
async function mostrarReporteLocal(nom_reporte, params, callback) {
    const reporte = await generarReporte(nom_reporte, params);
    if (!reporte) {        
        console.error("No se pudo generar el reporte.");
        if (typeof callback === 'function'){
            showMessageConfirm("Atención", reporte.errorpdf, "warning", callback);
        }
        else    
            mostrarMensajeAtencion(reporte.errorpdf);
        return;
    }
    const link = reporte;
    mostrarArchivo(link);
    return;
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

async function generarReporte(Reporte, parametros) {
    return new Promise((resolve) => {
        parametros._nombreReporte_ = Reporte;
        parametros.folder = "others";
        parametros.codUsuario = _cod_usuario;
        WebapiJKMT.llamada({
            destino: "webservice",
            controlador: "stimulsoft",
            metodo: "getreportpdf",
            tipo: "post",
            mime: 'application/x-www-form-urlencoded; charset=ISO-8859-1',
            data: parametros,
            completado: function (resultado, tipo) {
                const rutapdf = WebapiJKMT.webservice + "/" + resultado.URL;
                resolve(rutapdf)
            },
            error: function (error) {
                resolve("");
            }
        });
    });
}


async function CallWebServiceLocal(consulta, parametros = {}) {
    return new Promise((resolve) => {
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
}

async function conSpinner(asyncFn, errorMessage = "Ocurrió un error durante el proceso") {
    try {
        $(".spinner2").show();
        return await asyncFn();
    } catch (error) {
        $(".spinner2").hide();
        console.error("Error en withSpinner:", error);
        BSAlert("Ocurrio un error al generar el reporte");
        throw error; // Opcional: re-lanza el error si necesitas manejarlo fuera
    } finally {
        $(".spinner2").hide();
    }
}
//#endregion
function mostrarArchivo(link, callback = undefined) {
    if (! link) {
        console.error("No se pudo generar el reporte.");
        if (typeof callback === 'function') callback(false);
        return;
    }
    
    // Eliminar modales anteriores
    $('.pdf-modal').remove();
    
    const modalId = 'pdfModal-' + Date.now();
    const esImagen = /\.(jpg|jpeg|png|gif|bmp|webp|svg)$/i.test(link);
    
    const modalHTML = `
        <div class="modal fade pdf-modal" id="${modalId}" tabindex="-1">
            <div class="modal-dialog modal-xl modal-dialog-centered">
                <div class="modal-content bg-dark">
                    <!-- Header mejorado -->
                    <div class="modal-header bg-dark border-secondary py-2">
                        <div class="d-flex align-items-center w-100">
                            <div class="flex-grow-1">
                                <h5 class="modal-title text-white mb-0">
                                    <i class="fas ${esImagen ? 'fa-image' : 'fa-file-pdf'} mr-2"></i>
                                    Visualizador de Archivos
                                </h5>
                                <small class="text-muted">${esImagen ? 'Imagen' : 'Documento PDF'}</small>
                            </div>
                            
                            <div class="d-flex align-items-center">
                                <!-- Controles para imágenes -->
                                ${esImagen ? `
                                <!-- Grupo Rotación -->
                                <div class="btn-group btn-group-sm mr-2" role="group">
                                    <button type="button" class="btn btn-outline-light" id="btnRotateLeft-${modalId}" title="Rotar 90° izquierda">
                                        <i class="fas fa-undo fa-fw"></i>
                                    </button>
                                    <button type="button" class="btn btn-outline-light" id="btnRotateRight-${modalId}" title="Rotar 90° derecha">
                                        <i class="fas fa-redo fa-fw"></i>
                                    </button>
                                </div>
                                
                                <!-- Grupo Zoom -->
                                <div class="btn-group btn-group-sm mr-2" role="group">
                                    <button type="button" class="btn btn-outline-light" id="btnZoomOut-${modalId}" title="Zoom Out">
                                        <i class="fas fa-search-minus fa-fw"></i>
                                    </button>
                                    <button type="button" class="btn btn-outline-light" id="btnResetZoom-${modalId}" title="Resetear zoom y rotación">
                                        <i class="fas fa-sync-alt fa-fw"></i>
                                    </button>
                                    <button type="button" class="btn btn-outline-light" id="btnZoomIn-${modalId}" title="Zoom In">
                                        <i class="fas fa-search-plus fa-fw"></i>
                                    </button>
                                </div>
                                
                                <!-- Dropdown Ajustes -->
                                <div class="dropdown mr-2">
                                    <button class="btn btn-outline-light btn-sm dropdown-toggle" type="button" 
                                            id="zoomDropdown-${modalId}" data-toggle="dropdown">
                                        <i class="fas fa-expand-arrows-alt fa-fw"></i>
                                    </button>
                                    <div class="dropdown-menu dropdown-menu-right bg-dark border-secondary">
                                        <a class="dropdown-item text-white" href="#" id="fitWidth-${modalId}">
                                            <i class="fas fa-arrows-alt-h mr-2"></i>Ajustar al ancho
                                        </a>
                                        <a class="dropdown-item text-white" href="#" id="fitHeight-${modalId}">
                                            <i class="fas fa-arrows-alt-v mr-2"></i>Ajustar al alto
                                        </a>
                                        <a class="dropdown-item text-white" href="#" id="fitOriginal-${modalId}">
                                            <i class="fas fa-desktop mr-2"></i>Tamaño original
                                        </a>
                                        <div class="dropdown-divider"></div>
                                        <a class="dropdown-item text-white" href="#" id="resetAll-${modalId}">
                                            <i class="fas fa-sync mr-2"></i>Resetear todo
                                        </a>
                                    </div>
                                </div>
                                ` : ''}
                                
                                <!-- Botones universales -->
                                
                                <!-- NUEVO: Botón de Copiar -->
                                <button type="button" class="btn btn-primary btn-sm mr-2" 
                                        id="btnCopy-${modalId}" 
                                        title="${esImagen ? 'Copiar imagen al portapapeles' : 'Copiar URL al portapapeles'}">
                                    <i class="fas fa-copy fa-fw"></i>
                                </button>
                                
                                <a href="#"  class="btn btn-success btn-sm mr-2" 
                                    title="Abrir en nueva ventana"
                                    onclick="window.open('${link}', 'nuevaVentana', 'width=900,height=700'); return false;">
                                    <i class="fas fa-external-link-alt fa-fw"></i>
                                </a>
                                
                                <a href="${link}" download class="btn btn-info btn-sm mr-2" 
                                   title="Descargar archivo">
                                    <i class="fas fa-download fa-fw"></i>
                                </a>
                                
                                <button type="button" class="btn btn-warning btn-sm mr-2" 
                                        id="btnMaximize-${modalId}" title="Alternar pantalla completa">
                                    <i class="fas fa-expand fa-fw"></i>
                                </button>
                                
                                <button type="button" id="btnCloseHeader-${modalId}" 
                                        class="btn btn-danger btn-sm">
                                    <i class="fas fa-times fa-fw"></i>
                                </button>
                            </div>
                        </div>
                    </div>
                    
                    <!-- Body principal -->
                    <div class="modal-body p-0 bg-secondary position-relative" style="height: 70vh;">
                        ${esImagen ?  
                            `<div id="imageContainer-${modalId}" 
                                  style="width: 100%; height: 100%; overflow: hidden; background: #2c3034; position: relative; cursor: grab;"
                                  class="d-flex justify-content-center align-items-center">
                                <div id="imageWrapper-${modalId}" 
                                     style="position: absolute; transition: transform 0.1s ease;">
                                    <img id="imageViewer-${modalId}" src="${link}" 
                                         style="display: block; max-width: none; user-select:  none; transform-origin: center; pointer-events:  none;"
                                         class="shadow-lg"
                                         crossorigin="anonymous">
                                </div>
                                <!-- Overlay de información -->
                                <div id="imageInfo-${modalId}" 
                                     style="position: absolute; top:  10px; left: 10px; background: rgba(0,0,0,0.8); color: white; padding: 8px 12px; border-radius: 6px; font-size: 12px; z-index: 10;">
                                    <div>Zoom: <span id="zoomPercent-${modalId}">100%</span></div>
                                    <div>Rotación: <span id="rotationInfo-${modalId}">0°</span></div>
                                    <div>Posición: <span id="positionInfo-${modalId}">Centro</span></div>
                                </div>
                            </div>` :
                            
                            `<iframe src="${link}" width="100%" height="100%" 
                                    style="border:  none; background: white;"
                                    class="shadow-lg"></iframe>`
                        }
                    </div>
                    
                    <!-- Footer con información -->
                    <div class="modal-footer bg-dark border-secondary py-2">
                        <div class="text-center w-100">
                            <small class="text-muted">
                                <i class="fas fa-info-circle mr-2"></i>
                                ${esImagen ? 
                                    'Usa el mouse para arrastrar la imagen . Rueda del mouse para zoom . Doble click para reset . Copiar imagen con el botón superior' :  
                                    'Usa los controles del navegador para navegar el documento PDF . Copiar URL con el botón superior'
                                }
                            </small>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    `;
    
    // Insertar el modal en el DOM
    $('body').append(modalHTML);
    
    // Inicializar el modal
    const modalEl = document.getElementById(modalId);
    const modal = new bootstrap. Modal(modalEl, {
        backdrop: 'static',
        keyboard: false
    });
    
    // Variables para el control de imágenes
    let zoomLevel = 1;
    let rotation = 0;
    let isDragging = false;
    let lastMouseX, lastMouseY;
    let translateX = 0, translateY = 0;
    
    const ZOOM_STEP = 0.2;
    const MIN_ZOOM = 0.1;
    const MAX_ZOOM = 5;

    // ============================================
    // NUEVA FUNCIÓN: Copiar al portapapeles
    // ============================================
    const copiarArchivo = async () => {
        const btnCopy = document.getElementById(`btnCopy-${modalId}`);
        const iconoCopy = btnCopy.querySelector('i');
        const textoOriginal = btnCopy.title;
        
        try {
            if (esImagen) {
                // Copiar imagen al portapapeles
                const response = await fetch(link);
                const blob = await response.blob();
                
                await navigator.clipboard.write([
                    new ClipboardItem({
                        [blob.type]: blob
                    })
                ]);
                
                // Feedback visual
                iconoCopy.classList. remove('fa-copy');
                iconoCopy.classList.add('fa-check');
                btnCopy.classList.remove('btn-primary');
                btnCopy.classList.add('btn-success');
                btnCopy.title = '¡Imagen copiada!';
                
                // Mostrar notificación (opcional)
                mostrarNotificacion('¡Imagen copiada al portapapeles!', 'success');
                
            } else {
                // Copiar URL al portapapeles para PDFs
                await navigator.clipboard.writeText(link);
                
                // Feedback visual
                iconoCopy.classList.remove('fa-copy');
                iconoCopy.classList.add('fa-check');
                btnCopy.classList.remove('btn-primary');
                btnCopy.classList.add('btn-success');
                btnCopy.title = '¡URL copiada!';
                
                // Mostrar notificación (opcional)
                mostrarNotificacion('¡URL copiada al portapapeles!', 'success');
            }
            
            // Restaurar botón después de 2 segundos
            setTimeout(() => {
                iconoCopy.classList.remove('fa-check');
                iconoCopy.classList.add('fa-copy');
                btnCopy.classList.remove('btn-success');
                btnCopy.classList.add('btn-primary');
                btnCopy.title = textoOriginal;
            }, 2000);
            
        } catch (error) {
            console.error('Error al copiar:', error);
            
            // Feedback de error
            iconoCopy.classList.remove('fa-copy');
            iconoCopy.classList.add('fa-exclamation-triangle');
            btnCopy.classList.remove('btn-primary');
            btnCopy.classList.add('btn-danger');
            
            mostrarNotificacion('Error al copiar.  Tu navegador puede no soportar esta función.', 'error');
            
            // Restaurar después de 2 segundos
            setTimeout(() => {
                iconoCopy.classList.remove('fa-exclamation-triangle');
                iconoCopy.classList.add('fa-copy');
                btnCopy.classList.remove('btn-danger');
                btnCopy. classList.add('btn-primary');
                btnCopy.title = textoOriginal;
            }, 2000);
        }
    };
    
    // Función auxiliar para mostrar notificaciones (opcional)
    const mostrarNotificacion = (mensaje, tipo) => {
        // Si usas Toastr
        if (typeof toastr !== 'undefined') {
            toastr[tipo](mensaje);
            return;
        }
        
        // Si usas SweetAlert2
        if (typeof Swal !== 'undefined') {
            Swal. fire({
                text: mensaje,
                icon: tipo,
                toast: true,
                position: 'top-end',
                showConfirmButton: false,
                timer: 2000,
                timerProgressBar: true
            });
            return;
        }
        
        // Fallback:  alert simple
        alert(mensaje);
    };

    // Función para actualizar la transformación de la imagen
    const actualizarTransformacion = () => {
        if (! esImagen) return;
        
        const wrapper = document.getElementById(`imageWrapper-${modalId}`);
        const zoomPercent = document.getElementById(`zoomPercent-${modalId}`);
        const rotationInfo = document.getElementById(`rotationInfo-${modalId}`);
        const positionInfo = document.getElementById(`positionInfo-${modalId}`);
        
        if (wrapper && zoomPercent) {
            wrapper.style.transform = `translate(${translateX}px, ${translateY}px) scale(${zoomLevel}) rotate(${rotation}deg)`;
            zoomPercent.textContent = `${Math.round(zoomLevel * 100)}%`;
            rotationInfo.textContent = `${rotation}°`;
            
            // Actualizar información de posición
            if (positionInfo) {
                let posText = "Centro";
                if (translateX < -50) posText = "Izquierda";
                if (translateX > 50) posText = "Derecha";
                if (translateY < -50) posText = "Arriba";
                if (translateY > 50) posText = "Abajo";
                if (Math.abs(translateX) > 50 && Math.abs(translateY) > 50) posText = "Esquina";
                positionInfo.textContent = posText;
            }
        }
    };

    // Función para limitar la posición de la imagen
    const limitarPosicion = () => {
        if (!esImagen) return;
        
        const container = document.getElementById(`imageContainer-${modalId}`);
        const image = document.getElementById(`imageViewer-${modalId}`);
        
        if (! container || !image) return;
        
        const containerRect = container.getBoundingClientRect();
        const imageRect = image.getBoundingClientRect();
        
        const scaledWidth = imageRect.width * zoomLevel;
        const scaledHeight = imageRect.height * zoomLevel;
        
        const maxTranslateX = Math.max(0, (scaledWidth - containerRect.width) / 2);
        const maxTranslateY = Math.max(0, (scaledHeight - containerRect.height) / 2);
        
        // Aplicar límites
        translateX = Math. max(-maxTranslateX, Math. min(maxTranslateX, translateX));
        translateY = Math.max(-maxTranslateY, Math.min(maxTranslateY, translateY));
    };

    // Función para rotar la imagen
    const rotarImagen = (grados) => {
        if (!esImagen) return;
        
        rotation = (rotation + grados) % 360;
        if (rotation < 0) rotation += 360;
        
        // Recalcular posición después de rotar
        setTimeout(() => {
            translateX = 0;
            translateY = 0;
            actualizarTransformacion();
        }, 10);
    };

    // Función para resetear todo
    const resetearTodo = () => {
        if (!esImagen) return;
        
        zoomLevel = 1;
        rotation = 0;
        translateX = 0;
        translateY = 0;
        actualizarTransformacion();
    };

    // Función para aplicar zoom en una posici??n específica
    const aplicarZoomEnPunto = (puntoZoom, deltaZoom) => {
        if (!esImagen) return;
        
        const viejoZoom = zoomLevel;
        zoomLevel = Math.max(MIN_ZOOM, Math.min(MAX_ZOOM, zoomLevel + deltaZoom));
        
        const factorZoom = zoomLevel / viejoZoom;
        translateX = puntoZoom.x - (puntoZoom.x - translateX) * factorZoom;
        translateY = puntoZoom.y - (puntoZoom.y - translateY) * factorZoom;
        
        limitarPosicion();
        actualizarTransformacion();
    };
    
    // Configurar eventos para imágenes
    if (esImagen) {
        // Zoom con rueda del mouse
        $(`#imageContainer-${modalId}`).on('wheel', function(e) {
            e.preventDefault();
            const rect = this.getBoundingClientRect();
            const puntoZoom = {
                x: e.clientX - rect. left - translateX,
                y: e.clientY - rect.top - translateY
            };
            
            const delta = e.originalEvent.deltaY > 0 ? -ZOOM_STEP : ZOOM_STEP;
            aplicarZoomEnPunto(puntoZoom, delta);
        });
        
        // Arrastrar imagen
        $(`#imageContainer-${modalId}`).on('mousedown', function(e) {
            if (e.button === 0) { // Solo botón izquierdo
                isDragging = true;
                lastMouseX = e.clientX;
                lastMouseY = e.clientY;
                $(this).css('cursor', 'grabbing');
                e.preventDefault();
            }
        });
        
        $(document).on('mousemove', function(e) {
            if (isDragging) {
                const deltaX = e.clientX - lastMouseX;
                const deltaY = e.clientY - lastMouseY;
                
                translateX += deltaX;
                translateY += deltaY;
                
                lastMouseX = e.clientX;
                lastMouseY = e.clientY;
                
                limitarPosicion();
                actualizarTransformacion();
            }
        });
        
        $(document).on('mouseup', function() {
            isDragging = false;
            $(`#imageContainer-${modalId}`).css('cursor', 'grab');
        });
        
        // Doble click para reset
        $(`#imageContainer-${modalId}`).on('dblclick', function() {
            resetearTodo();
        });
        
        // Botones de rotación
        $(`#btnRotateLeft-${modalId}`).on('click', () => rotarImagen(-90));
        $(`#btnRotateRight-${modalId}`).on('click', () => rotarImagen(90));
        
        // Botones de zoom
        $(`#btnZoomIn-${modalId}`).on('click', () => {
            const container = document.getElementById(`imageContainer-${modalId}`);
            const rect = container.getBoundingClientRect();
            const puntoZoom = {
                x: rect.width / 2 - translateX,
                y: rect.height / 2 - translateY
            };
            aplicarZoomEnPunto(puntoZoom, ZOOM_STEP);
        });
        
        $(`#btnZoomOut-${modalId}`).on('click', () => {
            const container = document.getElementById(`imageContainer-${modalId}`);
            const rect = container. getBoundingClientRect();
            const puntoZoom = {
                x: rect.width / 2 - translateX,
                y: rect.height / 2 - translateY
            };
            aplicarZoomEnPunto(puntoZoom, -ZOOM_STEP);
        });
        
        $(`#btnResetZoom-${modalId}`).on('click', resetearTodo);
        
        // Modos de ajuste
        $(`#fitWidth-${modalId}`).on('click', function(e) {
            e.preventDefault();
            const image = document.getElementById(`imageViewer-${modalId}`);
            const container = document.getElementById(`imageContainer-${modalId}`);
            
            if (image && container) {
                const containerWidth = container.clientWidth;
                const imageWidth = image.naturalWidth;
                zoomLevel = containerWidth / imageWidth;
                translateX = 0;
                translateY = 0;
                actualizarTransformacion();
            }
        });
        
        $(`#fitHeight-${modalId}`).on('click', function(e) {
            e.preventDefault();
            const image = document.getElementById(`imageViewer-${modalId}`);
            const container = document. getElementById(`imageContainer-${modalId}`);
            
            if (image && container) {
                const containerHeight = container.clientHeight;
                const imageHeight = image. naturalHeight;
                zoomLevel = containerHeight / imageHeight;
                translateX = 0;
                translateY = 0;
                actualizarTransformacion();
            }
        });
        
        $(`#fitOriginal-${modalId}`).on('click', function(e) {
            e.preventDefault();
            resetearTodo();
        });
        
        $(`#resetAll-${modalId}`).on('click', function(e) {
            e.preventDefault();
            resetearTodo();
        });
        
        // Inicializar transformación
        setTimeout(() => {
            actualizarTransformacion();
        }, 100);
    }
    
    // ============================================
    // EVENTO: Botón de copiar
    // ============================================
    $(`#btnCopy-${modalId}`).on('click', copiarArchivo);
    
    // Función para alternar pantalla completa
    const toggleMaximizar = () => {
        const modalDialog = modalEl.querySelector('.modal-dialog');
        const btnMaximize = document.getElementById(`btnMaximize-${modalId}`);
        const icon = btnMaximize.querySelector('i');
        
        if (modalDialog. classList.contains('modal-fullscreen')) {
            modalDialog.classList. remove('modal-fullscreen');
            modalDialog.classList.add('modal-xl');
            icon.classList.remove('fa-compress');
            icon.classList.add('fa-expand');
        } else {
            modalDialog. classList.remove('modal-xl');
            modalDialog.classList.add('modal-fullscreen');
            icon.classList.remove('fa-expand');
            icon.classList.add('fa-compress');
        }
        
        if (esImagen) {
            setTimeout(() => {
                translateX = 0;
                translateY = 0;
                actualizarTransformacion();
            }, 100);
        }
    };
    
    // Función para cerrar y limpiar
    const closeModal = () => {
        modal.hide();
        setTimeout(() => {
            $(modalEl).remove();
            typeof callback === 'function' && callback(true);
        }, 300);
    };
    
    // Eventos
    $(`#btnMaximize-${modalId}`).on('click', toggleMaximizar);
    $(`#btnCloseHeader-${modalId}`).on('click', closeModal);
    
    // Cerrar con Escape
    $(document).on('keydown', function(e) {
        if (e.key === 'Escape' && $(modalEl).is(':visible')) {
            closeModal();
        }
    });
    
    // Mostrar el modal
    modal.show();
}
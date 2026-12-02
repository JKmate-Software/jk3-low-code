//

if (!existePrecompilador('PRJ_AMSA')){
    $("#txtEMAIL").parent().hide();
    $("#txtCONTRATO").parent().hide();
}

$("#CONTROL_FORM_111982850").prop("checked", true);


FuncionesGrillas.activarBuscador("GRILLA_REINTENTOS",true);

FuncionesGrillas.modoMultiseleccion(true,"GRILLA_REINTENTOS");


const $selectElement = $("#cbooDIA_COBRO");
for (let i = 1; i <= 28; i++) {
    // Agregar opciÃÂ³n al select
    $selectElement.append($("<option></option>").val(i).text(i));
}


var fechaActual = moment().format('DD/MM/YYYY');
var fechaHace30Dias = moment().subtract(30, 'days').format('DD/MM/YYYY');

$("#FECHADESDE").val(fechaHace30Dias);
$("#FECHAHASTA").val(fechaActual);


// function buscarlinktpagos(){

//     $("#CARGANDO").show();

//     WebserviceJKMT.Ejecutar("GET_LINKS_TPAGOS",
//         {
//             D_FECHA_HORA_CREADO: moment($("#FECHADESDE").val(),'DD/MM/YYYY').format("YYYY-MM-DD"),
//             H_FECHA_HORA_CREADO:moment($("#FECHAHASTA").val(),'DD/MM/YYYY').format("YYYY-MM-DD"),
//             I_NOMBRE:$("#NOMBRECL").val() || undefined,
//             I_NRO_DOCUMENTO:$("#NUMERODOCUMENTO").val() || undefined,
//             PCOD_USUARIO: _cod_usuario
//         },
//         function(resultados) {
//             resultados.forEach(function(fil, i) {
//                 if(!existePrecompilador("PRJ_ODONTOS")){
//                     fil.FECHA_INICIO = moment(fil.FECHA_INICIO,'YYYY-MM-DD HH:mm:SS').format("DD/MM/YYYY");
//                     fil.FECHA_FIN  = moment(fil.FECHA_FIN,'YYYY-MM-DD HH:mm:SS').format("DD/MM/YYYY");
//                     fil.FECHA_HORA_CREADO = moment(fil.FECHA_HORA_CREADO,'YYYY-MM-DD HH:mm:SS').format("DD/MM/YYYY");
//                 }
//                 // else{
//                 //     fil.FECHA_INICIO = fil.FECHA_INICIO? moment(fil.FECHA_INICIO,'MM/DD/YYYY HH:mm:SS').format("DD/MM/YYYY") : "Sin fecha";
//                 //     fil.FECHA_FIN  = fil.FECHA_FIN? moment(fil.FECHA_FIN,'MM/DD/YYYY HH:mm:SS').format("DD/MM/YYYY"): "Sin fecha";
//                 // }
//                 fil.LINK_URL = "<a href='"+ fil.LINK_URL+"' target='_blank'>"+fil.LINK_URL+"</a>";
//                 fil.ACCIONES = "<button type='button' id='btn_ver"+i+"' title='Ver' class='btn btn-info m-1' onclick='mostrarDetalle(\""+ fil.LINK_ALIAS +"\")'><i class='fas fa-eye'></i></button>";

//             });
//             FuncionesGrillas.llenarGrillaConPost("GRILLALINK",resultados, () => {
//                 $("#CARGANDO").hide();
//             });
//         },
//         function(error) {
//             BSAlert(error);
//             $("#CARGANDO").hide();
//         }
//     );
// }
// buscarlinktpagos();
function buscarlinktpagos(){
    $("#CARGANDO").show();

    WebserviceJKMT.Ejecutar("GET_LINKS_TPAGOS",
        {
            D_FECHA_HORA_CREADO: moment($("#FECHADESDE").val(),'DD/MM/YYYY').format("YYYY-MM-DD"),
            H_FECHA_HORA_CREADO:moment($("#FECHAHASTA").val(),'DD/MM/YYYY').format("YYYY-MM-DD"),
            I_NOMBRE:$("#NOMBRECL").val() || undefined,
            I_NRO_DOCUMENTO:$("#NUMERODOCUMENTO").val() || undefined,
            PCOD_USUARIO: _cod_usuario
        },
        function(resultados) {
            // Guardar todos los datos globalmente
            datos = resultados.map(function(fil) {
                if(!existePrecompilador("PRJ_ODONTOS")){
                    fil.FECHA_INICIO = moment(fil.FECHA_INICIO,'YYYY-MM-DD HH:mm:SS').format("DD/MM/YYYY");
                    fil.FECHA_FIN  = moment(fil.FECHA_FIN,'YYYY-MM-DD HH:mm:SS').format("DD/MM/YYYY");
                    fil.FECHA_HORA_CREADO = moment(fil.FECHA_HORA_CREADO,'YYYY-MM-DD HH:mm:SS').format("DD/MM/YYYY");
                }
                fil.LINK_URL = "<a href='"+ fil.LINK_URL+"' target='_blank'>"+fil.LINK_URL+"</a>";
                fil.ACCIONES = "<button type='button' title='Ver' class='btn btn-info m-1' onclick='mostrarDetalle(\""+ fil.LINK_ALIAS +"\")'><i class='fas fa-eye'></i></button>";
                return fil;
            });

            // Mostrar solo los datos de la pÃÂ¡gina (si tu plugin los maneja)
            FuncionesGrillas.llenarGrillaConPost("GRILLALINK", datos, () => {
                $("#CARGANDO").hide();
            });
        },
        function(error) {
            BSAlert(error);
            $("#CARGANDO").hide();
        }
    );
}
buscarlinktpagos();

function mostrarDetalle(pLINK_ALIAS){

    linkAliasDetalle = pLINK_ALIAS; // [REVERSA TPAGO - 2026-11-04] para recargar despues de reversar
    $("#CARGANDO").show();
    WebserviceJKMT.Ejecutar("GET_LINKS_TPAGOS_DET",
    {
        IN_LINK_ALIAS:pLINK_ALIAS
    },
    function(resultados) {


            // [REVERSA TPAGO - 2026-11-04] boton Reversar por pago revertible
            resultados.forEach(function(fil) {
                fil.ACCION_REVERSA = armarBotonReversa(fil);
            });
            FuncionesGrillas.llenarGrilla("GRILLALINK_DET",resultados);

             $("#CARGANDO").hide();
              $("#MODAL_DETALLE").modal();
        },
        function(error) {
            BSAlert(error);
            $("#CARGANDO").hide();
        }
    )


}

function recargarReintentos(){



    FuncionesGrillas.llenarGrilla("GRILLA_RES_REINT",{});




   $("#CARGANDO").show();
    WebserviceJKMT.Ejecutar("GET_LINKS_TPAGOS_REINT",
    {
         D_FECHA: moment($("#rfechaDesde").val(),'DD/MM/YYYY').format("YYYY-MM-DD") ,
         H_FECHA: moment($("#rfechaHsta").val(),'DD/MM/YYYY').format("YYYY-MM-DD")
    },
    function(resultados) {


            FuncionesGrillas.llenarGrilla("GRILLA_REINTENTOS",resultados);

             $("#CARGANDO").hide();
              $("#MODAL_REINTENTOS").modal();
        },
        function(error) {
            BSAlert(error);
            $("#CARGANDO").hide();
        }
    )


}

function escapeCsvValue(value) {
    if (value === null || value === undefined) return '';
    let stringValue = String(value).replace(/"/g, '""');
    if (stringValue.includes(',') || stringValue.includes('"') || stringValue.includes('\n')) {
        return `"${stringValue}"`;
    }
    return stringValue;
}

function exportarDatosAExcel(dataArray, filename) {
    let datos = FuncionesGrillas.data("GRILLA_ID").filas;

     if (!dataArray || dataArray.length === 0) {
        alert("No hay datos para exportar.");
        return;
    }

    // Limpiar datos y quitar columnas ACCIONES
    const datosLimpios = dataArray.map(row => {
        const nuevoRow = {};
        for (let key in row) {
            if (key !== "ACCIONES") {
                let valor = row[key];

                // Quitar HTML de links <a>
                if (typeof valor === "string" && valor.startsWith("<a ")) {
                    const tempDiv = document.createElement("div");
                    tempDiv.innerHTML = valor;
                    valor = tempDiv.textContent || tempDiv.innerText || "";
                }

                // Formatear fechas
                if (["FECHA_INICIO", "FECHA_FIN", "FECHA_HORA_CREADO"].includes(key)) {
                    valor = moment(valor, ["YYYY-MM-DD HH:mm:ss", "YYYY-MM-DD", "DD/MM/YYYY"]).format("DD/MM/YYYY");
                }

                nuevoRow[key] = valor;
            }
        }
        return nuevoRow;
    });

    // Ordenar por FECHA_HORA_CREADO (de menor a mayor)
    datosLimpios.sort((a, b) => {
        return moment(a.FECHA_HORA_CREADO, "DD/MM/YYYY").toDate() - moment(b.FECHA_HORA_CREADO, "DD/MM/YYYY").toDate();
    });

    // Crear hoja Excel a partir de JSON
    const ws = XLSX.utils.json_to_sheet(datosLimpios);

    // Crear libro y agregar hoja
    const wb = XLSX.utils.book_new();
    XLSX.utils.book_append_sheet(wb, ws, "Datos");

    // Descargar archivo
    XLSX.writeFile(wb, filename + ".xlsx");
}

// ==================================================================================
// [REVERSA TPAGO - 2026-11-04] change dencinaodo-links-tpagos-reversa-pagos
// Boton "Reversar" en GRILLALINK_DET (solo filas con PERMITE_REVERSA = 1), modal
// MODAL_REVERSA con el motivo y llamada a la funcion externa LINKS_TPAGOS con
// ACCION = "REVERSAR". La validacion, la llamada a Bancard (o la simulacion) y la
// reversion del movimiento las hace el C# con PROC_VAL_REVERSA_TPAGO /
// PROC_INS_REVERSA_TPAGO.
// ==================================================================================
var linkAliasDetalle = null;
var reversaSeleccionada = null;

function armarBotonReversa(fila) {
    if (fila.PERMITE_REVERSA != 1) {
        return "";
    }
    return "<button type='button' title='Reversar pago' class='btn btn-danger m-1'"
        + " onclick='abrirReversaTpago(" + fila.COD_LOG_TPAGO_API + ", \"" + fila.TICKET_NUMBER + "\", \""
        + fila.AMOUNT + "\")'><i class='fas fa-undo'></i> Reversar</button>";
}

function abrirReversaTpago(pCodLog, pTicket, pMonto) {
    reversaSeleccionada = { COD_LOG_TPAGO_API: pCodLog, TICKET_NUMBER: pTicket };
    // LBL_PAGO_REVERSA es STATIC: se dibuja como input de solo lectura, el texto va con val()
    $("#LBL_PAGO_REVERSA").val("Ticket " + pTicket + " por " + pMonto
        + ". Se revierte en el sistema y, si tiene identificador de Bancard, tambien en Bancard.");
    $("#TXT_MOTIVO_REVERSA").val("");
    $("#BTN_CONFIRMAR_REVERSA").prop("disabled", false);
    $("#MODAL_REVERSA").modal();
}

function cerrarReversaTpago() {
    reversaSeleccionada = null;
    $("#MODAL_REVERSA").modal("hide");
}

// La respuesta de la funcion externa llega en camelCase de Newtonsoft (ej. linK_URL):
// se busca el campo sin importar mayusculas/minusculas.
function campoRespuesta(objeto, nombre) {
    if (!objeto) {
        return undefined;
    }
    let buscado = nombre.toUpperCase();
    let clave = Object.keys(objeto).find(function (k) { return k.toUpperCase() === buscado; });
    return clave === undefined ? undefined : objeto[clave];
}

function reversarPagoTpago() {
    if (!reversaSeleccionada) {
        BSAlert("Seleccione el pago a reversar.");
        return;
    }
    let motivo = $.trim($("#TXT_MOTIVO_REVERSA").val());
    if (motivo === "") {
        BSAlert("El motivo de la reversa es obligatorio.");
        return;
    }

    $("#BTN_CONFIRMAR_REVERSA").prop("disabled", true);
    $("#CARGANDO").show();

    WebserviceJKMT.FuncionExterna("LINKS_TPAGOS",
        {
            ACCION: "REVERSAR",
            COD_LOG_TPAGO_API: reversaSeleccionada.COD_LOG_TPAGO_API,
            MOTIVO_REVERSA: motivo,
            COD_USUARIO: _cod_usuario
        },
        function (resultados) {
            $("#CARGANDO").hide();
            $("#BTN_CONFIRMAR_REVERSA").prop("disabled", false);
            if (!resultados) {
                BSAlert("La reversa no devolvio resultado. Revise el estado del pago en el detalle.");
                return;
            }
            let mensaje = campoRespuesta(resultados, "MENSAJE_USUARIO")
                || ("Estado de la reversa: " + campoRespuesta(resultados, "ESTADO_REVERSA"));
            cerrarReversaTpago();
            BSAlert(mensaje);
            if (linkAliasDetalle) {
                mostrarDetalle(linkAliasDetalle);
            }
        },
        function (error) {
            $("#CARGANDO").hide();
            $("#BTN_CONFIRMAR_REVERSA").prop("disabled", false);
            let detalle = (error && error.message ? error.message : String(error));
            // Si el WS corre una version de LINKS_TPAGOS sin reversa, ignora ACCION y trata de generar
            // un link de pago con monto 0: Bancard responde InvalidAmount.
            if (detalle.indexOf("InvalidAmount") >= 0) {
                detalle = "el servidor esta usando una version de la funcion externa LINKS_TPAGOS sin la reversa "
                    + "(hay que recompilarla o reiniciar el WS). Detalle: " + detalle;
            }
            BSAlert("No se pudo reversar el pago: " + detalle);
        }
    );
}
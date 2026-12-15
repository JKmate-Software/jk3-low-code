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

// ==================================================================================
// [ACT MONTO TPAGO - 2026-11-24] change dencinaodo-tpagos-validar-montos-contrato
// Solapa "Diferencias de monto" (TAB_DIF_MONTOS): contratos cobrados por TPago cuyo
// IMPORTE difiere del MONTO de la suscripcion vigente (PROC_LIST_DIF_MONTOS_TPAGO) y
// actualizacion del monto en Bancard en segundo plano (cola PROC_INS_LOTE_ACT_MONTO_TPAGO +
// funcion externa LINKS_TPAGOS con ACCION = "PROCESAR_PENDIENTES").
// Que filas se pueden actualizar y la revalidacion de cada
// item las resuelve la base (PRV_GET_CTX_MONTO_TPAGO / PROC_VAL_ACT_MONTO_TPAGO): aca solo
// se junta la seleccion, se confirma en PNL_CONFIRMAR_ACT y se muestra el resultado.
// ==================================================================================
var resumenActMonto = null;
// [BANCARD MONTO TPAGO - 2026-12-02] true mientras corre la consulta a Bancard (evita dos a la vez)
var consultandoBancard = false;
// [BANCARD MONTO TPAGO - 2026-12-08] true desde que se llena la grilla con lo ultimo guardado hasta que
// arranca la consulta a Bancard: asi las filas sin monto dicen "Consultando..." en vez de "Sin consultar".
var bancardPendienteVista = false;

// Lo usa el onPintarCelda de GRILLA_DIF_MONTOS para distinguir "todavia consultando" de "no se consulto".
function bancardEnConsulta() {
    return consultandoBancard || bancardPendienteVista;
}

FuncionesGrillas.modoMultiseleccion(true, "GRILLA_DIF_MONTOS");
$("#PNL_CONFIRMAR_ACT").hide();

function tablaDifMontos() {
    if (!$.fn.dataTable.isDataTable("#GRILLA_DIF_MONTOS table")) {
        return null;
    }
    return $("#GRILLA_DIF_MONTOS table").DataTable();
}

function filasDifMontosSeleccionadas() {
    let tabla = tablaDifMontos();
    if (!tabla) {
        return [];
    }
    return tabla.rows({ "selected": true }).data().toArray();
}

// Las filas con PERMITE_ACTUALIZAR = 0 (casos ambiguos) no se pueden enviar: se desmarcan.
// La base las rechaza igual (PROC_VAL_ACT_MONTO_TPAGO); esto evita confusiones en pantalla.
function deseleccionarFilasBloqueadas() {
    let tabla = tablaDifMontos();
    if (!tabla) {
        return 0;
    }
    let bloqueadas = tabla.rows(function (indice, fila) {
        return fila.PERMITE_ACTUALIZAR != 1;
    }, { "selected": true });
    let cantidad = bloqueadas.count();
    if (cantidad > 0) {
        bloqueadas.deselect();
    }
    return cantidad;
}

// SeleccionFila / SeleccionMultiple de GRILLA_DIF_MONTOS: un cambio de seleccion invalida el
// resumen ya mostrado, asi nunca se confirma un resumen viejo.
function alCambiarSeleccionDifMontos() {
    ocultarConfirmacionActualizacion();
    let quitadas = deseleccionarFilasBloqueadas();
    if (quitadas > 0) {
        BSAlert("Se quitaron de la seleccion " + quitadas
            + " fila(s) que no se pueden actualizar (ver la columna Observacion).");
    }
}

function buscarDiferenciasMontos(silencioso) {
    ocultarConfirmacionActualizacion();
    let textoDias = $.trim($("#TXT_DIAS").val());
    if (!/^[0-9]+$/.test(textoDias) || parseInt(textoDias, 10) <= 0) {
        BSAlert("Los dias son obligatorios y deben ser un numero entero mayor que 0.");
        return;
    }
    let dias = parseInt(textoDias, 10);
    let parametrosBusqueda = { P_DIAS: dias };

    $("#CARGANDO").show();
    WebserviceJKMT.Ejecutar("PROC_LIST_DIF_MONTOS_TPAGO", parametrosBusqueda,
        function (resultados) {
            $("#CARGANDO").hide();
            let filas = resultados || [];
            bancardPendienteVista = !silencioso && !consultandoBancard;
            FuncionesGrillas.llenarGrilla("GRILLA_DIF_MONTOS", filas);
            if (filas.length == 0 && !silencioso) {
                // Sin filas es un resultado valido: no hay diferencias en el periodo.
                BSAlert("No hay contratos cobrados por TPago con monto distinto al de la suscripcion en los ultimos "
                    + dias + " dias.");
            }
            // [BANCARD MONTO TPAGO - 2026-12-02] design.md D10: lo que manda es el monto de Bancard. Se
            // muestra enseguida lo ultimo que hay guardado y, en segundo plano, se lo refresca. Las
            // busquedas silenciosas (despues de actualizar o de consultar) no vuelven a consultar.
            if (!silencioso) {
                consultarBancardTpago(dias);
            }
        },
        function (error) {
            $("#CARGANDO").hide();
            bancardPendienteVista = false;
            BSAlert("Error al buscar las diferencias de monto: "
                + (error && error.message ? error.message : error));
        }
    );
}

function mostrarConfirmacionActualizacion() {
    let quitadas = deseleccionarFilasBloqueadas();
    let filas = filasDifMontosSeleccionadas();
    if (filas.length == 0) {
        BSAlert(quitadas > 0
            ? "Las filas seleccionadas no se pueden actualizar (ver la columna Observacion)."
            : "Seleccione al menos una suscripcion para actualizar.");
        return;
    }
    let sumaDiferencias = 0;
    filas.forEach(function (fila) {
        sumaDiferencias += Number(fila.DIFERENCIA) || 0;
    });
    resumenActMonto = { cantidad: filas.length };
    // LBL_RESUMEN_ACT es STATIC: se dibuja como input de solo lectura, el texto va con val()
    $("#LBL_RESUMEN_ACT").val("Se va a actualizar en Bancard (contra el monto real de Bancard) el monto de " + filas.length
        + " suscripcion(es). Suma de diferencias: " + sumaDiferencias.toFixed(2)
        + (quitadas > 0 ? ". Se quitaron " + quitadas + " fila(s) que no se pueden actualizar." : "."));
    $("#PNL_CONFIRMAR_ACT").show();
    $("#BTN_ACTUALIZAR_BANCARD").prop("disabled", true);
}

function ocultarConfirmacionActualizacion() {
    resumenActMonto = null;
    $("#PNL_CONFIRMAR_ACT").hide();
    $("#BTN_ACTUALIZAR_BANCARD").prop("disabled", false);
}

// [BANCARD MONTO TPAGO - 2026-12-02] Consulta a Bancard (en el servidor) el monto que debita cada
// suscripcion candidata y vuelve a leer la grilla al terminar. No bloquea la pantalla ni impide
// buscar de nuevo. Si falla algo, las filas quedan marcadas "sin consultar" / con el error y no se
// pueden actualizar hasta que la consulta salga bien.
function estadoConsultaBancard(texto) {
    // LBL_CONSULTA_BANCARD es STATIC: se dibuja como input de solo lectura, el texto va con val()
    if ($("#LBL_CONSULTA_BANCARD").length) {
        $("#LBL_CONSULTA_BANCARD").val(texto);
    }
}

function consultarBancardTpago(dias) {
    if (consultandoBancard) {
        return;
    }
    consultandoBancard = true;
    bancardPendienteVista = false;
    estadoConsultaBancard("Consultando los montos en Bancard...");

    let parametrosConsulta = { ACCION: "CONSULTAR_BANCARD", DIAS: dias, COD_USUARIO: _cod_usuario };
    WebserviceJKMT.FuncionExterna("LINKS_TPAGOS", parametrosConsulta,
        function (respuesta) {
            consultandoBancard = false;
            let consultados = Number(campoRespuesta(respuesta, "TOTAL_CONSULTADOS")) || 0;
            let errores = Number(campoRespuesta(respuesta, "TOTAL_CONSULTA_ERRORES")) || 0;
            let omitidos = Number(campoRespuesta(respuesta, "TOTAL_CONSULTA_OMITIDOS")) || 0;
            let texto = "Montos de Bancard actualizados: " + consultados + " consultados";
            if (errores > 0) {
                texto += ", " + errores + " con error (ver la columna Observacion)";
            }
            if (omitidos > 0) {
                texto += ". Quedaron " + omitidos + " para la proxima busqueda (limite por consulta)";
            }
            estadoConsultaBancard(texto);
            // Si el usuario sigue en el formulario, se refresca la grilla con los montos nuevos.
            if ($("#GRILLA_DIF_MONTOS").length) {
                buscarDiferenciasMontos(true);
            }
        },
        function (error) {
            consultandoBancard = false;
            let detalle = (error && error.message ? error.message : String(error));
            estadoConsultaBancard("No se pudo consultar Bancard: " + detalle);
            BSAlert("No se pudo consultar el monto en Bancard: " + detalle
                + "<br>Las filas sin consultar no se pueden actualizar. Vuelva a buscar para reintentar.");
            // Se repinta la grilla: las filas dejan de decir "Consultando..." y quedan como sin consultar.
            if ($("#GRILLA_DIF_MONTOS").length) {
                buscarDiferenciasMontos(true);
            }
        }
    );
}

// [ACT MONTO TPAGO - 2026-11-25] La actualizacion corre en el servidor desde una cola (design.md D9):
// se encola el lote con PROC_INS_LOTE_ACT_MONTO_TPAGO y se dispara LINKS_TPAGOS sin bloquear la
// pantalla. El usuario puede seguir trabajando o cerrar el formulario; el estado de cada fila queda
// en la columna Estado (ULT_ESTADO_ACT).
function actualizarMontosTpago() {
    if (!resumenActMonto) {
        BSAlert("Pulse Actualizar en Bancard y revise el resumen antes de confirmar.");
        return;
    }
    deseleccionarFilasBloqueadas();
    let filas = filasDifMontosSeleccionadas();
    if (filas.length != resumenActMonto.cantidad) {
        ocultarConfirmacionActualizacion();
        BSAlert("La seleccion cambio despues del resumen. Vuelva a pulsar Actualizar en Bancard.");
        return;
    }
    // Una linea por suscripcion: "COD_LINK_TPAGO;COD_CONFIGURACION" (una sola llamada, no una por fila).
    let items = filas.map(function (fila) {
        return fila.COD_LINK_TPAGO + ";" + fila.COD_CONFIGURACION;
    }).join("\n");
    let parametrosLote = { P_ITEMS: items, P_COD_USUARIO: _cod_usuario };

    $("#BTN_CONFIRMAR_ACT").prop("disabled", true);
    $("#CARGANDO").show();
    WebserviceJKMT.Ejecutar("PROC_INS_LOTE_ACT_MONTO_TPAGO", parametrosLote,
        function (resultados) {
            $("#CARGANDO").hide();
            $("#BTN_CONFIRMAR_ACT").prop("disabled", false);
            ocultarConfirmacionActualizacion();
            if (!resultados || resultados.length == 0) {
                BSAlert("No se pudo enviar la actualizacion: el servidor no devolvio resultado.");
                return;
            }
            let lote = resultados[0];
            if (lote.RESULTADO != 1) {
                BSAlert(lote.MENSAJE_ERROR || "No se pudo enviar la actualizacion.");
                buscarDiferenciasMontos(true);
                return;
            }
            let mensaje = "Se enviaron " + lote.ENCOLADOS + " suscripcion(es) a actualizar en Bancard (lote "
                + lote.COD_LOTE + ").<br>Puede seguir trabajando o cerrar el formulario: el resultado de cada una"
                + " queda en la columna Estado.";
            if (lote.RECHAZADOS > 0) {
                mensaje += "<br><br>No se enviaron " + lote.RECHAZADOS + ":<br>"
                    + $.trim(String(lote.DETALLE_RECHAZOS || "")).split("\n").join("<br>");
            }
            BSAlert(mensaje);
            buscarDiferenciasMontos(true);
            procesarColaTpago(lote.COD_LOTE);
        },
        function (error) {
            $("#CARGANDO").hide();
            $("#BTN_CONFIRMAR_ACT").prop("disabled", false);
            BSAlert("No se pudo enviar la actualizacion: " + (error && error.message ? error.message : error));
        }
    );
}

// Dispara en el servidor el proceso de la cola (un lote, o toda la cola si codLote es null) y no
// bloquea la pantalla: el servidor termina aunque el usuario cierre el formulario.
function procesarColaTpago(codLote) {
    let parametrosProceso = { ACCION: "PROCESAR_PENDIENTES", COD_USUARIO: _cod_usuario };
    if (codLote) {
        parametrosProceso.COD_LOTE = codLote;
    }
    WebserviceJKMT.FuncionExterna("LINKS_TPAGOS", parametrosProceso,
        function (respuesta) {
            // Si el usuario sigue en el formulario, se refresca el estado en silencio.
            if ($("#GRILLA_DIF_MONTOS").length) {
                buscarDiferenciasMontos(true);
            }
        },
        function (error) {
            let detalle = (error && error.message ? error.message : String(error));
            BSAlert("El proceso de actualizacion en Bancard fallo: " + detalle
                + "<br>Las suscripciones que no se llegaron a procesar quedan PENDIENTE: use Reprocesar pendientes.");
            if ($("#GRILLA_DIF_MONTOS").length) {
                buscarDiferenciasMontos(true);
            }
        }
    );
}

function reprocesarPendientesTpago() {
    BSAlert("Se reprocesan en el servidor las actualizaciones pendientes o cortadas."
        + " El resultado queda en la columna Estado.");
    procesarColaTpago(null);
}

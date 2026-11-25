BSConfirm("Esta seguro que desea eliminar todas las cartolas importadas y conciliadas!!!",
       function () {
              WebserviceJKMT.Ejecutar("PROC_ELIMINAR_CONCILIADOS",
                     {
                            COD_CONCILIACION_BANCARIA: $("#ddlConciliaciones").val()
                     },
                     function (resultados) {
                           TraerDatosDeConciliacionesConConciliacionCartolas(); 
                     },
                     function (error) {
                            alert(error);
                     }, false
              );
       },
       function () { });
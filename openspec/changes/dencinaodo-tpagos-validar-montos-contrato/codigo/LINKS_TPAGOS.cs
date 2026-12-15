 using System;                                          
 using System.Text;                                     
 using System.Reflection;                               
 using System.IO;                                       
 using System.Net;                                      
 using System.Net.Http;                                 
 using System.Collections;                              
 using System.Collections.Generic;                      
 using System.Collections.Concurrent;                   
 using System.Text.RegularExpressions;                  
 using System.Threading.Tasks;                          
 using System.Linq;                                     
 using System.Net.Mail;                                 
 using System.Net.Security;                             
 using System.Security.Cryptography.X509Certificates;   
 using WSServidorJK_V3.Models;                          
 using WSServidorJK_V3.Controllers;                     
 using WSServidorJK_V3.models;                          
 using FirebirdSql.Data.FirebirdClient;                 
  using System.Data;           
using Newtonsoft.Json.Linq;     
using Newtonsoft.Json;      
using System.Net.Http.Headers;

/*
 * =====================================================================================
 *  FUNCION EXTERNA: LINKS_TPAGOS
 * =====================================================================================
 *  Integración con la API "Link de Pagos" de TPago / Bancard (doc. API TPago v3.14).
 *  Se invoca desde el formulario LINKS_TPAGOS.js con:
 *      WebserviceJKMT.FuncionExterna("LINKS_TPAGOS", { ...ParametroEntrada... }, ok, error)
 *
 *  ACCIONES SOPORTADAS (campo ParametroEntrada.ACCION):
 *  -------------------------------------------------------------------------------------
 *   ACCION vacía / no enviada  -> COMPORTAMIENTO ORIGINAL (sin cambios):
 *                                  · ES_SUSCRIPCION = 1 -> genera Link de Suscripción
 *                                  · ES_SUSCRIPCION = 0 -> genera Link de Pago con monto
 *                                  y graba el resultado con INS_LINKS_TPAGOS.
 *
 *   ACCION = "REVERSAR"         -> NUEVO (05/10/2026). Reversa de un pago de Link de Pago.
 *                                  Ver la región "REVERSA DE PAGOS" más abajo y el
 *                                  documento TPago/DOC_REVERSA_TPAGO.md.
 *
 *   ACCION = "PROCESAR_PENDIENTES" -> NUEVO (25/11/2026). Procesa la cola de actualizacion
 *                                  del monto de suscripciones (ACT_MONTOS_TPAGOS). Ver la
 *                                  region "ACTUALIZACION DEL MONTO DE SUSCRIPCIONES".
 *
 *   ACCION = "CONSULTAR_BANCARD" -> NUEVO (02/12/2026). Consulta a Bancard el monto REAL que debita
 *                                  cada suscripcion (GET subscribers_report/{link_alias}) y lo guarda
 *                                  en BANCARD_MONTOS_TPAGOS. Ver la region "MONTO REAL EN BANCARD".
 *
 *   Cualquier otro valor de ACCION -> se rechaza con excepción (para no generar un link
 *                                  por error si el JS manda una acción mal escrita).
 *
 *  HISTORIAL DE CAMBIOS
 *  -------------------------------------------------------------------------------------
 *   05/10/2026  [REVERSA TPAGO - Paso 1: C#]
 *      + ParametroEntrada: campos ACCION, HOOK_ALIAS, MOTIVO_REVERSA y campos de
 *        resultado de la reversa (ESTADO_REVERSA, REVERSA_EXITOSA, REVERSA_*).
 *      + Messages: se agrega la propiedad "description" (algunas respuestas de TPago
 *        usan "description" en lugar de "dsc").
 *      + Clases nuevas ReversaTpago y RespuestaTpagoReversa (respuesta del PUT revert).
 *      + Ejecutar(): despacho por ACCION. Si ACCION está vacía se ejecuta exactamente
 *        la misma lógica que antes (compatibilidad total con el JS actual).
 *      + Métodos nuevos: EjecutarReversa, ApiReversaPago, InterpretarRespuestaReversa,
 *        grabaReversa, FormatearMensajesTpago, Recortar.
 *      * El log ya NO escribe la clave privada PASSAPITP en texto plano (se enmascara).
 *      ! Requiere crear el procedimiento INS_LINKS_TPAGOS_REVERSA (Paso 2: Base de datos).
 *        Mientras no exista, la reversa en Bancard se ejecuta igual, pero el resultado
 *        vuelve con REVERSA_GRABADA = false y el detalle en REVERSA_ERROR_GRABACION.
 *
 *   04/11/2026  [REVERSA TPAGO - change dencinaodo-links-tpagos-reversa-pagos]
 *      Base: funcion externa mod 4 de DESARROLLO (identica al .bak del 05/10/2026).
 *      * La reversa se pide por COD_LOG_TPAGO_API (fila RECIBIDO del detalle).
 *      + Antes de Bancard valida con PROC_VAL_REVERSA_TPAGO (si falla, no se llama a Bancard).
 *      + Estados SIN_HOOK (pago sin hook_alias) y SIMULADA (macro TPAGREVSIM = 1, sin HTTP).
 *      * Registra con PROC_INS_REVERSA_TPAGO, que ademas revierte el movimiento (camino
 *        estandar PROC_SET_REVERTIR_MOV_FONDO_JK3). Reemplaza a INS_LINKS_TPAGOS_REVERSA,
 *        que nunca se creo. Si la reversion interna falla, repite con P_SOLO_REGISTRAR = 1.
 *      * ERROR_API / ERROR_COMUNICACION ya no lanzan excepcion: vuelven en MENSAJE_USUARIO.
 *      - grabaReversa reemplazado por validarReversa / registrarReversa / ArmarMensajeUsuario
 *        / ObtenerMacroBooleana.
 *
 *   25/11/2026  [ACT MONTO TPAGO - change dencinaodo-tpagos-validar-montos-contrato]
 *      Base: funcion externa mod 5 de DESARROLLO (la de la reversa, publicada el 04/11/2026).
 *      + ACCION "PROCESAR_PENDIENTES": procesa la cola ACT_MONTOS_TPAGOS (lote COD_LOTE o toda
 *        la cola) con PROC_LIST_PEND_ACT_MONTO_TPAGO / PROC_SET_ACT_MONTO_TPAGO_INI /
 *        PROC_SET_ACT_MONTO_TPAGO_FIN y PUT .../links/update-subscription-link (attrs.amount).
 *      + Macro TPAGACTSIM (simulacion, sin HTTP). Clases ActMontoTpago, AtributosActMontoTpago,
 *        RespuestaTpagoActMonto y ResultadoActMonto. Metodos EjecutarProcesarPendientes,
 *        ListarPendientesActMonto, ProcesarItemActMonto, InterpretarRespuestaActMonto, ApiPutJson.
 *      * La generacion de links y la reversa no cambian.
 *
 *   02/12/2026  [BANCARD MONTO TPAGO - change dencinaodo-tpagos-validar-montos-contrato, design.md D10]
 *      + ACCION "CONSULTAR_BANCARD": por cada suscripcion candidata (PROC_LIST_CAND_BANCARD_TPAGO)
 *        hace GET .../subscribers_report/{link_alias} y guarda subscription_link.amount con
 *        PROC_SET_MONTO_BANCARD_TPAGO. Los items se guardan de a uno: si la peticion se corta, lo
 *        consultado queda guardado y lo demas se retoma en la proxima busqueda.
 *      + Clases SubscriptionLinkBancard, SubscriberReportItem y RespuestaSubscribersReport; metodos
 *        EjecutarConsultarBancard, InterpretarRespuestaConsultaBancard y ApiPostJson.
 *      * La actualizacion (PROCESAR_PENDIENTES) no cambia: ahora parte del monto de Bancard porque lo
 *        resuelven los procedures PROC_VAL_ACT_MONTO_TPAGO / PROC_SET_ACT_MONTO_TPAGO_*.
 * =====================================================================================
 */

namespace WSServidorJK_V3.Models                        
{      

     public class ParametroEntrada
    {
        
        public int ES_SUSCRIPCION { get; set; }
        public float MONTO { get; set; }
        public float MONTO_INICIAL { get; set; }
        public string DESCRIPCION { get; set; }
        public int PERIODICIDAD { get; set; }
        public int DIA_COBRO { get; set; }
        public bool ILIMITADO { get; set; }
        public string FECHA_INICIO { get; set; }
        public string FECHA_FIN { get; set; }
        public string NRO_DOCUMENTO { get; set; }
        public string NOMBRE { get; set; }
        public string EMAIL { get; set; }
        public int CONTRATO { get; set; }
        public int ID { get; set; }
        public string LINK_ALIAS { get; set; }
        public string LINK_URL { get; set; }
        public string FECHA_HORA_CREADO { get; set; }
        public int COD_USUARIO { get; set; }

        // =============================================================================
        // [REVERSA TPAGO - 05/10/2026] Campos para la operación de reversa.
        // -----------------------------------------------------------------------------
        // ENTRADA (los envía el JS):
        //   ACCION          : "REVERSAR" para reversar un pago. Vacío = comportamiento
        //                     original (generar link de pago / suscripción).
        //   HOOK_ALIAS      : identificador del PAGO que TPago informa en el callback
        //                     (campo payment.hook_alias). OJO: NO es el LINK_ALIAS; un
        //                     mismo link puede tener varios pagos (hook_alias).
        //   MOTIVO_REVERSA  : texto libre con el motivo (máx. 200, se recorta). Opcional.
        //   LINK_ALIAS      : (campo ya existente) opcional en la reversa, sólo para
        //                     trazabilidad / grabar a qué link pertenecía el pago.
        //   COD_USUARIO     : (campo ya existente) OBLIGATORIO en la reversa (auditoría).
        //
        // SALIDA (los completa el C# y vuelven al JS en el objeto resultado):
        //   ESTADO_REVERSA          : REVERSADA | RECHAZADA | ERROR_API | ERROR_COMUNICACION
        //   REVERSA_EXITOSA         : true sólo si reverse.status = success y código "00".
        //   REVERSA_STATUS          : reverse.status devuelto por TPago (success / error).
        //   REVERSA_CODIGO          : reverse.response_code ("00" = reversa exitosa).
        //   REVERSA_DESCRIPCION     : reverse.response_description o el error obtenido.
        //   FECHA_HORA_REVERSA      : fecha/hora local en que se pidió la reversa.
        //   REVERSA_GRABADA         : true si se pudo registrar en INS_LINKS_TPAGOS_REVERSA.
        //   REVERSA_ERROR_GRABACION : mensaje de error de la base si no se pudo registrar.
        //
        // NOTA para el JS: el serializador del WS convierte los nombres a "camelCase" de
        // Newtonsoft (igual que hoy LINK_URL llega como "linK_URL"). Ver la tabla de
        // nombres exactos en TPago/DOC_REVERSA_TPAGO.md.
        // =============================================================================
        public string ACCION { get; set; }
        public string HOOK_ALIAS { get; set; }
        public string MOTIVO_REVERSA { get; set; }
        public string ESTADO_REVERSA { get; set; }
        public bool REVERSA_EXITOSA { get; set; }
        public string REVERSA_STATUS { get; set; }
        public string REVERSA_CODIGO { get; set; }
        public string REVERSA_DESCRIPCION { get; set; }
        public string FECHA_HORA_REVERSA { get; set; }
        public bool REVERSA_GRABADA { get; set; }
        public string REVERSA_ERROR_GRABACION { get; set; }

        // [REVERSA TPAGO - 2026-11-04] change dencinaodo-links-tpagos-reversa-pagos.
        // ENTRADA: el JS manda COD_LOG_TPAGO_API (fila RECIBIDO del pago); el HOOK_ALIAS ya no
        //          viene del JS, lo devuelve PROC_VAL_REVERSA_TPAGO.
        // SALIDA:  REVERSA_INTERNA (se revirtio el movimiento en el sistema),
        //          COD_MOVIMIENTO_REVERSION, NRO_INTENTO, COMPROBANTES_GENERADOS (NC/ND),
        //          MENSAJE_SISTEMA (motivo si no se revirtio) y MENSAJE_USUARIO (texto final).
        //          Estados nuevos: SIN_HOOK y SIMULADA.
        public int COD_LOG_TPAGO_API { get; set; }
        public bool REVERSA_INTERNA { get; set; }
        public int COD_MOVIMIENTO_REVERSION { get; set; }
        public int NRO_INTENTO { get; set; }
        public bool COMPROBANTES_GENERADOS { get; set; }
        public string MENSAJE_SISTEMA { get; set; }
        public string MENSAJE_USUARIO { get; set; }

        // [ACT MONTO TPAGO - 2026-11-25] change dencinaodo-tpagos-validar-montos-contrato.
        // ENTRADA: ACCION = "PROCESAR_PENDIENTES", COD_LOTE (0 / ausente = toda la cola) y COD_USUARIO.
        // SALIDA:  RESULTADOS (un ResultadoActMonto por item procesado) y totales por estado.
        //          El JS no espera esta respuesta (el proceso corre aunque se cierre el formulario);
        //          el estado de cada item queda en ACT_MONTOS_TPAGOS.
        public int COD_LOTE { get; set; }
        public List<ResultadoActMonto> RESULTADOS { get; set; }
        public int TOTAL_ACTUALIZADOS { get; set; }
        public int TOTAL_SIMULADOS { get; set; }
        public int TOTAL_NO_VALIDOS { get; set; }
        public int TOTAL_ERRORES { get; set; }

        // [BANCARD MONTO TPAGO - 2026-12-02] design.md D10.
        // ENTRADA de ACCION = "CONSULTAR_BANCARD": DIAS (mismo valor que la busqueda de la solapa) y
        //   COD_USUARIO. SALIDA: TOTAL_CONSULTADOS (monto obtenido), TOTAL_CONSULTA_ERRORES y
        //   TOTAL_CONSULTA_OMITIDOS (links que quedaron para la proxima busqueda por el tope por llamada).
        public int DIAS { get; set; }
        public int TOTAL_CONSULTADOS { get; set; }
        public int TOTAL_CONSULTA_ERRORES { get; set; }
        public int TOTAL_CONSULTA_OMITIDOS { get; set; }
    }


     public class RespuestaTpago
    {
        public string status { get; set; }
        public Subscription_Link subscription_link { get; set; }
        public List<Messages> messages  { get; set; }

    }


    public class Messages
    {
        public string level { get; set; }
        public string key { get; set; }
        public string dsc { get; set; }
        // [REVERSA TPAGO - 05/10/2026] Algunas respuestas de TPago traen el texto en
        // "description" en lugar de "dsc". Se mapean ambos (ver FormatearMensajesTpago).
        public string description { get; set; }
        
    }


    public class Subscription_Link
    {
        public int id { get; set; }
        public string amount { get; set; }
        public int currency { get; set; }
        public bool editable { get; set; }
        public string expiration_datetime { get; set; }
        public bool available { get; set; }
        public string link_alias { get; set; }
        public string description { get; set; }
        public string type { get; set; }
        public int commerce_id { get; set; }
        public string commerce_name { get; set; }
        public int commerce_branch_id { get; set; }
        public string commerce_branch_name { get; set; }
        public DateTime created_at { get; set; }
        public DateTime updated_at { get; set; }
        public string photo_link { get; set; }
        public string link_url { get; set; }
        public string periodicity { get; set; }
        public int debit_day { get; set; }
        public bool unlimited { get; set; }
        public DateTime start_date { get; set; }
        public DateTime end_date { get; set; }
        public bool with_different_first_installment { get; set; }
        public string first_installment_amount { get; set; }
    }

     public class DataTpago
    {
        public float amount { get; set; }
        public float first_installment_amount { get; set; }
        public string description { get; set; }
        public int periodicity { get; set; }
        public int debit_day { get; set; }
        public bool unlimited { get; set; }
        public string start_date { get; set; }
        public string end_date { get; set; }
    }


    public class DataTpagoLink
    {
        public float amount { get; set; }        
        public string description { get; set; }
        public string reference_id { get; set; }

    }


    public class Payment_link
    {
      
        public string amount { get; set; }     
        public string link_alias { get; set; }
        public string description { get; set; }   
        public string link_url { get; set; }
        public string created_at { get; set; }
        public string type { get; set; }      
       
    }



     public class RespuestaTpagolink
    {
        public string status { get; set; }
        public Payment_link payment_link { get; set; }
        public List<Messages> messages  { get; set; }

    }


    // =================================================================================
    // [REVERSA TPAGO - 05/10/2026] Modelos de la respuesta del servicio de reversa.
    // ---------------------------------------------------------------------------------
    // Servicio (doc. API TPago v3.14, "Operación de reversa", págs. 25-29):
    //   PUT {URLBTPAGO}/external-commerce/api/0.1/commerces/{TPAGCOMER}/branches/
    //       {TPAGOSUCU}/links/payments/revert/{hook_alias}
    //   Sin body. Autenticación Basic "apps/{USUAAPITP}:{PASSAPITP}" (igual que el resto).
    //
    // Respuesta APROBADA (según doc):
    //   { "status":"success",
    //     "reverse": { "status":"success", "response_code":"00",
    //                  "response_description":"Reversa exitosa" } }
    //
    // Respuesta RECHAZADA (según doc; OJO que el objeto viene como "payment" y no
    // como "reverse"; por eso se mapean los DOS y se usa el que venga informado):
    //   { "status":"success",
    //     "payment": { "status":"error", "response_code":"31",
    //                  "response_description":"La entidad no pudo reversar la operación" } }
    //
    // IMPORTANTE: el "status" de primer nivel sólo indica que TPago RECIBIÓ la petición;
    // NO indica si la reversa fue exitosa. El resultado real está en reverse/payment.
    // La reversa NO genera callback: el resultado llega únicamente en esta respuesta.
    // =================================================================================
    public class ReversaTpago
    {
        public string status { get; set; }                 // success | error
        public string response_code { get; set; }          // "00" = reversa exitosa
        public string response_description { get; set; }   // texto descriptivo
    }

    public class RespuestaTpagoReversa
    {
        public string status { get; set; }                 // recepción de la petición
        public ReversaTpago reverse { get; set; }          // caso documentado como aprobado
        public ReversaTpago payment { get; set; }          // caso documentado como rechazado
        public List<Messages> messages { get; set; }       // errores de validación / auth
    }


    // =================================================================================
    // [ACT MONTO TPAGO - 2026-11-25] Body y respuesta de PUT .../links/update-subscription-link
    // (doc. API TPago v3.14, pags. 40-45). Solo se envia attrs.amount: el resto de los atributos
    // del link (debit_day, end_date, descripcion) no se tocan.
    //   Exito: { "status": "success", "subscription_link": { ..., "amount": "200000.0", ... } }
    //   Error: { "status": "error", "messages": [ { "level", "key", "dsc" } ] }
    // =================================================================================
    public class AtributosActMontoTpago
    {
        public long amount { get; set; }                    // guaranies, sin decimales
    }

    public class ActMontoTpago
    {
        public string subscription_link_alias { get; set; }
        public AtributosActMontoTpago attrs { get; set; }
    }

    public class RespuestaTpagoActMonto
    {
        public string status { get; set; }
        public JObject subscription_link { get; set; }      // no se usa: solo se loguea la respuesta cruda
        public List<Messages> messages { get; set; }
    }

    // Resultado de un item de la cola (vuelve en ParametroEntrada.RESULTADOS).
    public class ResultadoActMonto
    {
        public int COD_ACT_MONTO_TPAGO { get; set; }
        public int COD_LINK_TPAGO { get; set; }
        public int COD_CONFIGURACION { get; set; }
        public string LINK_ALIAS { get; set; }
        public string ESTADO { get; set; }
        public string MENSAJE { get; set; }
    }


    // =================================================================================
    // [BANCARD MONTO TPAGO - 2026-12-02] Respuesta de GET .../subscribers_report/{link_alias}
    // (doc. API TPago v3.14, pags. 75-77). Solo interesa subscription_link.amount (el monto que
    // Bancard debita HOY por la suscripcion, viene como texto: "5000.0"); es el mismo para todos
    // los suscriptores del link, por eso alcanza con el primero.
    //   Exito: { "status": "success", "subscribers_report": [ { "subscription_link": { "amount": "5000.0",
    //            "link_alias": "...", "debit_day": 8, ... }, "payment": { ... } } ] }
    //   Link sin suscriptores: "subscribers_report": [] (no se puede saber el monto por esta via).
    // =================================================================================
    public class SubscriptionLinkBancard
    {
        public string amount { get; set; }
        public string link_alias { get; set; }
    }

    public class SubscriberReportItem
    {
        public SubscriptionLinkBancard subscription_link { get; set; }
    }

    public class RespuestaSubscribersReport
    {
        public string status { get; set; }
        public List<SubscriberReportItem> subscribers_report { get; set; }
        public List<Messages> messages { get; set; }
    }


	public class FuncionesCSharp :BaseFuncionesCSharp     
	{                                                     
                                                        
		public object Ejecutar()                          
		{    

            try
            {

                LogjK3.log.Add("Parametros recibidos:" + base.Parametro);  

                ParametroEntrada  mParametro =  JsonConvert.DeserializeObject<ParametroEntrada>(base.Parametro);  

            // return   mParametro;
                //var URLBTPAGO = "https://comercios.bancard.com.py:8888";

                var URLBTPAGO = ObtenerMacro("URLBTPAGO");
                var USUAAPITP = ObtenerMacro("USUAAPITP");
                var PASSAPITP = ObtenerMacro("PASSAPITP");

                var TPAGCOMER = ObtenerMacro("TPAGCOMER");
                var TPAGOSUCU = ObtenerMacro("TPAGOSUCU");

                LogjK3.log.Add("URLBTPAGO:" + URLBTPAGO); 
                LogjK3.log.Add("USUAAPITP:" + USUAAPITP); 
                // [REVERSA TPAGO - 05/10/2026] Ya no se escribe la clave privada en el log (antes: "PASSAPITP:" + PASSAPITP).
                LogjK3.log.Add("PASSAPITP:" + (String.IsNullOrEmpty(PASSAPITP) ? "(vacia)" : "****** (oculta, largo " + PASSAPITP.Length + ")")); 
                LogjK3.log.Add("TPAGCOMER:" + TPAGCOMER); 
                LogjK3.log.Add("TPAGOSUCU:" + TPAGOSUCU); 


                // =====================================================================
                // [REVERSA TPAGO - 05/10/2026] Despacho por ACCION.
                // ---------------------------------------------------------------------
                // · ACCION vacía  -> sigue de largo y ejecuta la lógica ORIGINAL de
                //                    generación de links (no se tocó nada de abajo).
                // · "REVERSAR"    -> reversa de un pago (EjecutarReversa) y retorna.
                // · otro valor    -> excepción. Es preferible cortar antes que generar
                //                    un link nuevo por una acción mal escrita en el JS.
                // El try/catch/finally de este método sigue aplicando: cualquier error
                // queda en el log y LogjK3.Save() se ejecuta siempre.
                // =====================================================================
                if (!String.IsNullOrWhiteSpace(mParametro.ACCION))
                {
                    var accion = mParametro.ACCION.Trim().ToUpper();
                    LogjK3.log.Add("ACCION recibida:" + accion);

                    if (accion == ACCION_REVERSAR)
                    {
                        return EjecutarReversa(mParametro, URLBTPAGO, USUAAPITP, PASSAPITP, TPAGCOMER, TPAGOSUCU);
                    }

                    // [ACT MONTO TPAGO - 2026-11-25] cola de actualizacion del monto de suscripciones
                    if (accion == ACCION_PROCESAR_PENDIENTES)
                    {
                        return EjecutarProcesarPendientes(mParametro, URLBTPAGO, USUAAPITP, PASSAPITP, TPAGCOMER, TPAGOSUCU);
                    }

                    // [BANCARD MONTO TPAGO - 2026-12-02] consulta del monto real en Bancard
                    if (accion == ACCION_CONSULTAR_BANCARD)
                    {
                        return EjecutarConsultarBancard(mParametro, URLBTPAGO, USUAAPITP, PASSAPITP, TPAGCOMER, TPAGOSUCU);
                    }

                    throw new Exception("ACCION no soportada por LINKS_TPAGOS: '" + mParametro.ACCION + "'. Valores válidos: vacío (generar link), '" + ACCION_REVERSAR + "', '" + ACCION_PROCESAR_PENDIENTES + "' o '" + ACCION_CONSULTAR_BANCARD + "'.");
                }
                // ---- fin despacho por ACCION: desde acá, lógica original sin cambios ----



                if(mParametro.ES_SUSCRIPCION==1){

                        var url = URLBTPAGO + "/external-commerce/api/0.1/commerces/"+TPAGCOMER+"/branches/"+TPAGOSUCU+"/links/generate-subscription-link";  
                        LogjK3.log.Add("url:" + url); 
                        var d = new DataTpago();
                        d.amount = mParametro.MONTO;
                        d.first_installment_amount= mParametro.MONTO_INICIAL;
                        d.description = mParametro.DESCRIPCION;
                        d.periodicity = 1;
                        d.debit_day = mParametro.DIA_COBRO;
                        d.unlimited = false;
                        d.start_date = mParametro.FECHA_INICIO;
                        d.end_date = mParametro.FECHA_FIN;
                        mParametro.PERIODICIDAD = 1;
                        mParametro.ILIMITADO = true;                            
                        var result = ApiAutBearer(url,d,"apps/" + USUAAPITP ,PASSAPITP); 
                        if(result!=null){
                            
                            if(result.status == "error"){

                                var ResultadoErro = "";
                                foreach (Messages me in result.messages)
                                {
                                    ResultadoErro += "level:" + me.level + "---";
                                    ResultadoErro += "key:" + me.key + "---";
                                    ResultadoErro += "dsc:" + me.dsc + "---";   
                                }
                                LogjK3.log.Add("respuesta de api esta en estado error , throw :" + ResultadoErro);  

                                throw new Exception(ResultadoErro);
                            }else{

                                mParametro.ID = result.subscription_link.id;
                                mParametro.LINK_ALIAS = result.subscription_link.link_alias;
                                mParametro.LINK_URL = result.subscription_link.link_url;   

                                grabaResultado(mParametro);
                              

                            }      
                        }

                }else{


                        
                        var url = URLBTPAGO + "/external-commerce/api/0.1/commerces/"+TPAGCOMER+"/branches/"+TPAGOSUCU+"/links/generate-payment-link";  
                         LogjK3.log.Add("url:" + url); 
                        var d = new DataTpagoLink();
                        d.amount = mParametro.MONTO;                       
                        d.description = mParametro.DESCRIPCION;
                        d.reference_id = mParametro.NRO_DOCUMENTO;
                                            
                        var result = ApiAutBearerLink(url,d,"apps/" + USUAAPITP ,PASSAPITP); 
                        if(result!=null){
                            
                            if(result.status == "error"){

                                var ResultadoErro = "";
                                foreach (Messages me in result.messages)
                                {
                                    ResultadoErro += "level:" + me.level + "---";
                                    ResultadoErro += "key:" + me.key + "---";
                                    ResultadoErro += "dsc:" + me.dsc + "---";   
                                }
                                LogjK3.log.Add("respuesta de api esta en estado error , throw :" + ResultadoErro);  

                                throw new Exception(ResultadoErro);
                            }else{

                                //mParametro.ID = result.subscription_link.id;
                                mParametro.LINK_ALIAS = result.payment_link.link_alias;
                                mParametro.LINK_URL = result.payment_link.link_url;   

                                grabaResultado(mParametro);
                              

                            }      
                        }


                }
              

                return mParametro;


                
            }
            catch (Exception ex)
            {
                 LogjK3.log.Add("Error:"+ex.Message);  
                 throw  ex;

            }
            finally
            {
                LogjK3.Save();
            } 
                                        
		} 


        public String ObtenerMacro(String macro)
        {

               var mDBHelperFB = new cDBHelperFB(base.ConnectionString); 
                FbParameter[] dbParams = new FbParameter[]
                {
                    cDBHelperFB.MakeParam("@MACRO_ENTRA", FbDbType.VarChar, 100, macro),
                };
				cRespuestaLlamada rl_macro  = mDBHelperFB.ExecuteDataSetSP("PROC_GET_CONFIG_GENERAL_X_MACRO", dbParams);  
                
                if (((DataSet)rl_macro.resultado).Tables[0].Rows.Count == 0)
                {
                    rl_macro.codError = -99;
                    rl_macro.error = "La Macro con el nombre " + macro + " no EXISTE por favor crearla";
                }

                if (rl_macro.codError != 0)
                    throw new Exception(rl_macro.error);                        

                DataSet ds_macro = (DataSet)rl_macro.resultado;

                var respuesta = ds_macro.Tables[0].Rows[0]["VALOR_CARACTER"].ToString();

                return respuesta;
        }


        public void grabaResultado(ParametroEntrada pde)
        {                         

                LogjK3.log.Add("graba en INS_LINKS_TPAGOS los siguientes parametros:" + JsonConvert.SerializeObject(pde,Formatting.Indented));  

                var mDBHelperFB = new cDBHelperFB(base.ConnectionString); 
                FbParameter[] dbParams = new FbParameter[]
                {

                    cDBHelperFB.MakeParam("@MONTO", FbDbType.Numeric,20, pde.MONTO),   
                    cDBHelperFB.MakeParam("@MONTO_INICIAL", FbDbType.Numeric,20, pde.MONTO_INICIAL),   
                    cDBHelperFB.MakeParam("@DESCRIPCION", FbDbType.VarChar,100, pde.DESCRIPCION),   
                    cDBHelperFB.MakeParam("@PERIODICIDAD", FbDbType.Integer, 0, pde.PERIODICIDAD),   
                    cDBHelperFB.MakeParam("@DIA_COBRO", FbDbType.Integer, 0, pde.DIA_COBRO),   
                    cDBHelperFB.MakeParam("@ILIMITADO", FbDbType.Integer, 0, pde.ILIMITADO?1:0),   
                    cDBHelperFB.MakeParam("@FECHA_INICIO", FbDbType.Date, 0, pde.FECHA_INICIO==null?null:DateTime.Parse(pde.FECHA_INICIO)),
                    cDBHelperFB.MakeParam("@FECHA_FIN", FbDbType.Date, 0, pde.FECHA_FIN==null?null:DateTime.Parse(pde.FECHA_FIN)),
                    cDBHelperFB.MakeParam("@NRO_DOCUMENTO", FbDbType.VarChar,30, pde.NRO_DOCUMENTO),       
                    cDBHelperFB.MakeParam("@NOMBRE", FbDbType.VarChar,100, pde.NOMBRE),   
                    cDBHelperFB.MakeParam("@EMAIL", FbDbType.VarChar,100, pde.EMAIL),     
                    cDBHelperFB.MakeParam("@CONTRATO", FbDbType.Integer,0, pde.CONTRATO==null?null:pde.CONTRATO),    
                    cDBHelperFB.MakeParam("@ID", FbDbType.Integer, 0, pde.ID),
                    cDBHelperFB.MakeParam("@LINK_ALIAS", FbDbType.VarChar,20, pde.LINK_ALIAS),
                    cDBHelperFB.MakeParam("@LINK_URL", FbDbType.VarChar,300, pde.LINK_URL),
                    cDBHelperFB.MakeParam("@COD_USUARIO", FbDbType.Integer, 0, pde.COD_USUARIO)

                };
				cRespuestaLlamada rl_macro  = mDBHelperFB.ExecuteDataSetSP("INS_LINKS_TPAGOS", dbParams);                  
              
                if (rl_macro.codError != 0)
                    throw new Exception(rl_macro.error);
                else{
                     var resu = (DataSet)rl_macro.resultado;                    
                }   
        }


        private RespuestaTpago ApiAutBearer(string url,object data,string username,string password){

            // Convertir el objeto a JSON
            string json = JsonConvert.SerializeObject(data);

            LogjK3.log.Add("Parametros enviados a api:" + JsonConvert.SerializeObject(data,Formatting.Indented));  

            try{               
                
                using (HttpClient client = new HttpClient())
                {  
                    var byteArray = Encoding.ASCII.GetBytes($"{username}:{password}");
                    client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Basic", Convert.ToBase64String(byteArray));
                    HttpContent content = new StringContent(json, Encoding.UTF8, "application/json");
                    HttpResponseMessage response = client.PostAsync(url, content).Result;               
                    string responseContent = response.Content.ReadAsStringAsync().Result;  


                    LogjK3.log.Add("respuesta de api string:" + responseContent);  

                    RespuestaTpago mRespuestaTpago = JsonConvert.DeserializeObject<RespuestaTpago>(responseContent);

                     LogjK3.log.Add("respuesta de api:" + JsonConvert.SerializeObject(mRespuestaTpago,Formatting.Indented)) ;  

                    return mRespuestaTpago;   

                }               

            } 
            catch (Exception ex)
            {
                 LogjK3.log.Add("error consumiendo api:");  
                 string scatch = JsonConvert.SerializeObject(ex);
                 LogjK3.log.Add("error:" + scatch); 
                 throw  ex;
            }    

	    }

         private RespuestaTpagolink ApiAutBearerLink(string url,object data,string username,string password){

            // Convertir el objeto a JSON
            string json = JsonConvert.SerializeObject(data);

            LogjK3.log.Add("Parametros enviados a api:" + JsonConvert.SerializeObject(data,Formatting.Indented));  

            try{               
                
                using (HttpClient client = new HttpClient())
                {  
                    var byteArray = Encoding.ASCII.GetBytes($"{username}:{password}");
                    client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Basic", Convert.ToBase64String(byteArray));
                    HttpContent content = new StringContent(json, Encoding.UTF8, "application/json");
                    HttpResponseMessage response = client.PostAsync(url, content).Result;               
                    string responseContent = response.Content.ReadAsStringAsync().Result;  

                    RespuestaTpagolink mRespuestaTpago = JsonConvert.DeserializeObject<RespuestaTpagolink>(responseContent);

                     LogjK3.log.Add("respuesta de api:" + JsonConvert.SerializeObject(mRespuestaTpago,Formatting.Indented)) ;  

                    return mRespuestaTpago;   

                }               

            } 
            catch (Exception ex)
            {
                 LogjK3.log.Add("error consumiendo api:");  
                 string scatch = JsonConvert.SerializeObject(ex);
                 LogjK3.log.Add("error:" + scatch); 
                 throw  ex;
            }    

	    }



        // #############################################################################
        // #############################################################################
        // ##                                                                         ##
        // ##   REVERSA DE PAGOS  (agregado 05/10/2026 - [REVERSA TPAGO - Paso 1])    ##
        // ##                                                                         ##
        // #############################################################################
        // #############################################################################
        //
        // ¿CUÁNDO SE USA? (doc. API TPago v3.14, pág. 25)
        //   La reversa es OBLIGATORIA de invocar cuando:
        //     a) el cajero / usuario cancela la venta desde nuestro sistema, o
        //     b) no se recibió el callback con el resultado del pago en un tiempo X
        //        (la doc sugiere que X sea configurable del lado del comercio).
        //   Este paso implementa la llamada en sí. El "cuándo" (botón manual en el
        //   formulario y/o proceso automático por timeout) se resuelve en pasos siguientes.
        //
        // REGLA DE NEGOCIO DE BANCARD (doc. pág. 27, punto 2)
        //   "En caso de que el comercio envíe una solicitud de reversa debe marcar
        //    obligatoriamente como una transacción No válida en su backend."
        //   => El procedimiento INS_LINKS_TPAGOS_REVERSA debe marcar el pago como NO
        //      válido SIEMPRE que se registre un intento, sin importar el resultado.
        //
        // FLUJO DE EjecutarReversa (2026-11-04, change dencinaodo-links-tpagos-reversa-pagos):
        //   1) Valida la entrada: COD_LOG_TPAGO_API (fila RECIBIDO del pago) y COD_USUARIO.
        //   2) PROC_VAL_REVERSA_TPAGO: valida en la base que el pago se pueda revertir y
        //      devuelve el movimiento y el HOOK_ALIAS. Si falla, NO se llama a Bancard.
        //   3) Determina el estado:
        //        · macro TPAGREVSIM = 1      -> SIMULADA (no hay llamada HTTP; solo pruebas)
        //        · pago sin HOOK_ALIAS       -> SIN_HOOK (no hay llamada HTTP)
        //        · si no                     -> PUT revert/{hook_alias} (ApiReversaPago) y
        //                                       InterpretarRespuestaReversa:
        //                                       REVERSADA | RECHAZADA | ERROR_API | ERROR_COMUNICACION
        //   4) PROC_INS_REVERSA_TPAGO: registra el intento y, con REVERSADA / SIN_HOOK /
        //      SIMULADA, revierte el movimiento con el camino estandar
        //      (PROC_SET_REVERTIR_MOV_FONDO_JK3). Si falla, se vuelve a llamar con
        //      P_SOLO_REGISTRAR = 1 para que quede el intento con el error.
        //   5) Devuelve SIEMPRE el resultado al JS (no lanza excepcion por ERROR_API /
        //      ERROR_COMUNICACION): el JS muestra MENSAJE_USUARIO. Solo lanza excepcion
        //      si la validacion previa falla o faltan datos de entrada.
        //
        // TABLA DE ESTADOS (ESTADO_REVERSA):
        //   REVERSADA          Bancard respondio reverse.status=success con codigo "00".
        //   RECHAZADA          Bancard respondio, pero la entidad no pudo reversar (ej. 31).
        //   ERROR_API          Bancard respondio status=error o sin detalle.
        //   ERROR_COMUNICACION No hubo respuesta interpretable: estado DESCONOCIDO.
        //   SIN_HOOK           El pago no tiene hook_alias: solo se revierte en el sistema.
        //   SIMULADA           Modo prueba (TPAGREVSIM = 1): equivale a REVERSADA sin Bancard.
        // #############################################################################

        // Valor de ParametroEntrada.ACCION que dispara la reversa.
        private const string ACCION_REVERSAR = "REVERSAR";

        // Valores posibles de ParametroEntrada.ESTADO_REVERSA (se graban en REVERSAS_TPAGOS).
        public const string ESTADO_REVERSA_REVERSADA          = "REVERSADA";
        public const string ESTADO_REVERSA_RECHAZADA          = "RECHAZADA";
        public const string ESTADO_REVERSA_ERROR_API          = "ERROR_API";
        public const string ESTADO_REVERSA_ERROR_COMUNICACION = "ERROR_COMUNICACION";
        public const string ESTADO_REVERSA_SIN_HOOK           = "SIN_HOOK";
        public const string ESTADO_REVERSA_SIMULADA           = "SIMULADA";

        // Codigo de respuesta de TPago que indica reversa exitosa.
        private const string CODIGO_REVERSA_OK = "00";

        // Procedimientos de la reversa (db-scripts/LINKS_TPAGOS).
        private const string SP_VALIDA_REVERSA = "PROC_VAL_REVERSA_TPAGO";
        private const string SP_GRABA_REVERSA  = "PROC_INS_REVERSA_TPAGO";

        // Macro de modo simulacion (CONFIGURACION_GENERAL, Logico).
        private const string MACRO_SIMULACION = "TPAGREVSIM";


        /// <summary>
        /// Orquesta la reversa de UN pago de TPago identificado por COD_LOG_TPAGO_API
        /// (fila RECIBIDO de LOG_TPAGOS_API). Ver el bloque "REVERSA DE PAGOS".
        /// </summary>
        private ParametroEntrada EjecutarReversa(ParametroEntrada p, string urlBase, string usuario, string password, string comercio, string sucursal)
        {
            LogjK3.log.Add("[REVERSA] ===== INICIO REVERSA DE PAGO TPAGO =====");

            // 1) VALIDACIONES DE ENTRADA
            if (p.COD_LOG_TPAGO_API <= 0)
                throw new Exception("Para reversar un pago se requiere COD_LOG_TPAGO_API (fila del pago en el detalle del link).");

            if (p.COD_USUARIO <= 0)
                throw new Exception("Para reversar un pago se requiere COD_USUARIO (auditoria de la reversa).");

            p.MOTIVO_REVERSA = Recortar(p.MOTIVO_REVERSA == null ? null : p.MOTIVO_REVERSA.Trim(), 200);
            if (String.IsNullOrWhiteSpace(p.MOTIVO_REVERSA))
                throw new Exception("El motivo de la reversa es obligatorio.");

            p.ESTADO_REVERSA = null;
            p.REVERSA_EXITOSA = false;
            p.REVERSA_INTERNA = false;
            p.REVERSA_STATUS = null;
            p.REVERSA_CODIGO = null;
            p.REVERSA_DESCRIPCION = null;
            p.REVERSA_GRABADA = false;
            p.REVERSA_ERROR_GRABACION = null;
            p.COD_MOVIMIENTO_REVERSION = 0;
            p.MENSAJE_USUARIO = null;
            p.FECHA_HORA_REVERSA = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss");

            LogjK3.log.Add("[REVERSA] COD_LOG_TPAGO_API:" + p.COD_LOG_TPAGO_API
                         + " | COD_USUARIO:" + p.COD_USUARIO
                         + " | MOTIVO:" + p.MOTIVO_REVERSA);

            // 2) VALIDACION PREVIA EN LA BASE (antes de tocar Bancard)
            validarReversa(p);

            // 3) ESTADO: simulacion, sin hook o llamada real a Bancard
            string respuestaCruda = null;
            int httpStatus = 0;

            if (ObtenerMacroBooleana(MACRO_SIMULACION))
            {
                p.ESTADO_REVERSA = ESTADO_REVERSA_SIMULADA;
                p.REVERSA_EXITOSA = true;
                p.REVERSA_DESCRIPCION = "Reversa SIMULADA (macro " + MACRO_SIMULACION + " = 1): no se llamo a Bancard";
                LogjK3.log.Add("[REVERSA] Modo simulacion activo: no se llama a Bancard.");
            }
            else if (String.IsNullOrWhiteSpace(p.HOOK_ALIAS))
            {
                p.ESTADO_REVERSA = ESTADO_REVERSA_SIN_HOOK;
                p.REVERSA_EXITOSA = false;
                p.REVERSA_DESCRIPCION = "El pago no tiene hook_alias: no se puede reversar en Bancard";
                LogjK3.log.Add("[REVERSA] Pago sin hook_alias: solo se revierte en el sistema.");
            }
            else
            {
                p.HOOK_ALIAS = p.HOOK_ALIAS.Trim();

                // El hook_alias va dentro de la URL: solo letras, numeros, "_" y "-".
                if (!Regex.IsMatch(p.HOOK_ALIAS, "^[A-Za-z0-9_-]{1,50}$"))
                    throw new Exception("HOOK_ALIAS con formato invalido: '" + p.HOOK_ALIAS + "'.");

                var url = urlBase + "/external-commerce/api/0.1/commerces/" + comercio
                        + "/branches/" + sucursal
                        + "/links/payments/revert/" + Uri.EscapeDataString(p.HOOK_ALIAS);

                RespuestaTpagoReversa respuesta = null;
                Exception errorComunicacion = null;

                try
                {
                    respuestaCruda = ApiReversaPago(url, "apps/" + usuario, password, out httpStatus);

                    if (String.IsNullOrWhiteSpace(respuestaCruda))
                    {
                        errorComunicacion = new Exception("TPago devolvio una respuesta vacia (HTTP " + httpStatus + ").");
                    }
                    else
                    {
                        try
                        {
                            respuesta = JsonConvert.DeserializeObject<RespuestaTpagoReversa>(respuestaCruda);
                        }
                        catch (Exception exJson)
                        {
                            LogjK3.log.Add("[REVERSA] La respuesta no es JSON valido: " + exJson.Message);
                            errorComunicacion = new Exception("La respuesta de TPago no es un JSON valido (HTTP " + httpStatus + "): " + Recortar(respuestaCruda, 300));
                        }
                    }
                }
                catch (Exception exHttp)
                {
                    var exReal = exHttp.GetBaseException();
                    LogjK3.log.Add("[REVERSA] Error de comunicacion con TPago: " + exHttp.ToString());
                    errorComunicacion = new Exception("Error de comunicacion con TPago: " + exReal.Message, exHttp);
                }

                InterpretarRespuestaReversa(p, respuesta, errorComunicacion, httpStatus);
            }

            LogjK3.log.Add("[REVERSA] Resultado Bancard -> ESTADO_REVERSA:" + p.ESTADO_REVERSA
                         + " | EXITOSA:" + p.REVERSA_EXITOSA
                         + " | STATUS:" + p.REVERSA_STATUS
                         + " | CODIGO:" + p.REVERSA_CODIGO
                         + " | DESCRIPCION:" + p.REVERSA_DESCRIPCION);

            // 4) REGISTRO + REVERSION INTERNA
            string errorSistema = null;
            try
            {
                registrarReversa(p, respuestaCruda, httpStatus, false, p.REVERSA_DESCRIPCION);
                p.REVERSA_GRABADA = true;
            }
            catch (Exception exGraba)
            {
                // La reversion interna fallo y Firebird deshizo todo (incluido el intento).
                // Se vuelve a registrar SOLO el intento, con el error, para no perderlo.
                errorSistema = exGraba.Message;
                LogjK3.log.Add("[REVERSA] Fallo la reversion interna: " + exGraba.ToString());
                try
                {
                    registrarReversa(p, respuestaCruda, httpStatus, true,
                                     Recortar("[ERROR SISTEMA] " + errorSistema + " | " + (p.REVERSA_DESCRIPCION ?? ""), 300));
                    p.REVERSA_GRABADA = true;
                }
                catch (Exception exGraba2)
                {
                    p.REVERSA_GRABADA = false;
                    p.REVERSA_ERROR_GRABACION = exGraba2.Message;
                    LogjK3.log.Add("[REVERSA] ¡ATENCION! Tampoco se pudo registrar el intento: " + exGraba2.ToString());
                }
            }

            // 5) MENSAJE PARA EL USUARIO
            p.MENSAJE_USUARIO = ArmarMensajeUsuario(p, errorSistema);
            LogjK3.log.Add("[REVERSA] " + p.MENSAJE_USUARIO);
            LogjK3.log.Add("[REVERSA] ===== FIN REVERSA (" + p.ESTADO_REVERSA + ", interna=" + p.REVERSA_INTERNA + ") =====");
            return p;
        }


        /// <summary>
        /// Ejecuta el PUT de reversa contra TPago y devuelve el body crudo de la respuesta.
        /// No lanza excepcion por codigos 4xx/5xx (TPago manda el detalle en el body);
        /// solo ante fallas de comunicacion (timeout, DNS, TLS, etc.).
        /// </summary>
        private string ApiReversaPago(string url, string username, string password, out int httpStatus)
        {
            httpStatus = 0;
            LogjK3.log.Add("[REVERSA] PUT a api: " + url);

            using (HttpClient client = new HttpClient())
            {
                var byteArray = Encoding.ASCII.GetBytes($"{username}:{password}");
                client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Basic", Convert.ToBase64String(byteArray));
                client.DefaultRequestHeaders.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));

                HttpContent content = new StringContent(String.Empty, Encoding.UTF8, "application/json");

                HttpResponseMessage response = client.PutAsync(url, content).Result;
                httpStatus = (int)response.StatusCode;

                string responseContent = response.Content.ReadAsStringAsync().Result;

                LogjK3.log.Add("[REVERSA] respuesta de api HTTP " + httpStatus + " string:" + responseContent);

                return responseContent;
            }
        }


        /// <summary>
        /// Traduce la respuesta de TPago a ESTADO_REVERSA / REVERSA_* de <paramref name="p"/>.
        /// </summary>
        private void InterpretarRespuestaReversa(ParametroEntrada p, RespuestaTpagoReversa respuesta, Exception errorComunicacion, int httpStatus)
        {
            if (errorComunicacion != null || respuesta == null)
            {
                var detalle = errorComunicacion != null ? errorComunicacion.Message : "Respuesta nula de TPago (HTTP " + httpStatus + ").";
                p.ESTADO_REVERSA = ESTADO_REVERSA_ERROR_COMUNICACION;
                p.REVERSA_EXITOSA = false;
                p.REVERSA_DESCRIPCION = Recortar(detalle, 300);
                return;
            }

            // TPago devuelve el detalle en "reverse" o en "payment" segun el caso.
            ReversaTpago detalleReversa = respuesta.reverse ?? respuesta.payment;
            bool statusGeneralError = String.Equals(respuesta.status, "error", StringComparison.OrdinalIgnoreCase);

            if (statusGeneralError || detalleReversa == null)
            {
                var mensajes = FormatearMensajesTpago(respuesta.messages);
                if (String.IsNullOrEmpty(mensajes))
                    mensajes = statusGeneralError
                             ? "TPago respondio status=error sin mensajes (HTTP " + httpStatus + ")."
                             : "TPago respondio status=" + (respuesta.status ?? "(nulo)") + " sin el detalle de la reversa (HTTP " + httpStatus + ").";

                p.ESTADO_REVERSA = ESTADO_REVERSA_ERROR_API;
                p.REVERSA_EXITOSA = false;
                p.REVERSA_STATUS = respuesta.status;
                p.REVERSA_DESCRIPCION = Recortar(mensajes, 300);
                return;
            }

            p.REVERSA_STATUS = detalleReversa.status;
            p.REVERSA_CODIGO = detalleReversa.response_code;
            p.REVERSA_DESCRIPCION = Recortar(detalleReversa.response_description, 300);

            // Exitosa SOLO si status=success Y codigo "00".
            p.REVERSA_EXITOSA = String.Equals(detalleReversa.status, "success", StringComparison.OrdinalIgnoreCase)
                             && detalleReversa.response_code != null
                             && detalleReversa.response_code.Trim() == CODIGO_REVERSA_OK;

            p.ESTADO_REVERSA = p.REVERSA_EXITOSA ? ESTADO_REVERSA_REVERSADA : ESTADO_REVERSA_RECHAZADA;
        }


        /// <summary>
        /// PROC_VAL_REVERSA_TPAGO: valida el pago y completa HOOK_ALIAS / LINK_ALIAS.
        /// Lanza excepcion (y no se llama a Bancard) si RESULTADO != 1.
        /// </summary>
        private void validarReversa(ParametroEntrada p)
        {
            var mDBHelperFB = new cDBHelperFB(base.ConnectionString);
            FbParameter[] dbParams = new FbParameter[]
            {
                cDBHelperFB.MakeParam("@P_COD_LOG_TPAGO_API", FbDbType.Integer, 0, p.COD_LOG_TPAGO_API)
            };
            cRespuestaLlamada rl = mDBHelperFB.ExecuteDataSetSP(SP_VALIDA_REVERSA, dbParams);
            if (rl.codError != 0)
                throw new Exception("No se pudo validar la reversa: " + rl.error);

            var ds = (DataSet)rl.resultado;
            if (ds.Tables.Count == 0 || ds.Tables[0].Rows.Count == 0)
                throw new Exception("No se pudo validar la reversa: " + SP_VALIDA_REVERSA + " no devolvio resultado.");

            var fila = ds.Tables[0].Rows[0];
            if (Convert.ToInt32(fila["RESULTADO"]) != 1)
            {
                var msg = fila["MENSAJE_ERROR"].ToString();
                LogjK3.log.Add("[REVERSA] Validacion previa rechazada: " + msg);
                throw new Exception(msg);
            }

            p.HOOK_ALIAS = fila["HOOK_ALIAS"] == DBNull.Value ? null : fila["HOOK_ALIAS"].ToString();
            p.LINK_ALIAS = fila["LINK_ALIAS"] == DBNull.Value ? p.LINK_ALIAS : fila["LINK_ALIAS"].ToString();
            LogjK3.log.Add("[REVERSA] Validacion OK. Movimiento:" + fila["COD_MOVIMIENTO_FONDO"].ToString()
                         + " | HOOK_ALIAS:" + (p.HOOK_ALIAS ?? "(sin hook)"));
        }


        /// <summary>
        /// PROC_INS_REVERSA_TPAGO: registra el intento y, segun el estado, revierte el
        /// movimiento. Lanza excepcion si la llamada falla o RESULTADO != 1.
        /// </summary>
        private void registrarReversa(ParametroEntrada p, string respuestaCruda, int httpStatus, bool soloRegistrar, string descripcion)
        {
            LogjK3.log.Add("[REVERSA] " + SP_GRABA_REVERSA + " COD_LOG_TPAGO_API:" + p.COD_LOG_TPAGO_API
                         + " ESTADO:" + p.ESTADO_REVERSA + " SOLO_REGISTRAR:" + soloRegistrar);

            var mDBHelperFB = new cDBHelperFB(base.ConnectionString);
            FbParameter[] dbParams = new FbParameter[]
            {
                cDBHelperFB.MakeParam("@P_COD_LOG_TPAGO_API", FbDbType.Integer, 0, p.COD_LOG_TPAGO_API),
                cDBHelperFB.MakeParam("@P_MOTIVO", FbDbType.VarChar, 200, p.MOTIVO_REVERSA),
                cDBHelperFB.MakeParam("@P_ESTADO_REVERSA", FbDbType.VarChar, 30, p.ESTADO_REVERSA),
                cDBHelperFB.MakeParam("@P_RESPONSE_STATUS", FbDbType.VarChar, 20, Recortar(p.REVERSA_STATUS, 20)),
                cDBHelperFB.MakeParam("@P_RESPONSE_CODE", FbDbType.VarChar, 10, Recortar(p.REVERSA_CODIGO, 10)),
                cDBHelperFB.MakeParam("@P_RESPONSE_DESCRIPTION", FbDbType.VarChar, 300, Recortar(descripcion, 300)),
                cDBHelperFB.MakeParam("@P_HTTP_STATUS", FbDbType.Integer, 0, httpStatus),
                cDBHelperFB.MakeParam("@P_RESPUESTA_JSON", FbDbType.VarChar, 4000, Recortar(respuestaCruda, 4000)),
                cDBHelperFB.MakeParam("@P_COD_USUARIO", FbDbType.Integer, 0, p.COD_USUARIO),
                cDBHelperFB.MakeParam("@P_SOLO_REGISTRAR", FbDbType.SmallInt, 0, soloRegistrar ? 1 : 0)
            };

            cRespuestaLlamada rl = mDBHelperFB.ExecuteDataSetSP(SP_GRABA_REVERSA, dbParams);
            if (rl.codError != 0)
                throw new Exception(rl.error);

            var ds = (DataSet)rl.resultado;
            if (ds.Tables.Count == 0 || ds.Tables[0].Rows.Count == 0)
                throw new Exception(SP_GRABA_REVERSA + " no devolvio resultado.");

            var fila = ds.Tables[0].Rows[0];
            if (Convert.ToInt32(fila["RESULTADO"]) != 1)
                throw new Exception(fila["MENSAJE_ERROR"].ToString());

            p.NRO_INTENTO = Convert.ToInt32(fila["NRO_INTENTO"]);
            p.REVERSA_INTERNA = Convert.ToInt32(fila["REVERSA_INTERNA"]) == 1;
            p.COD_MOVIMIENTO_REVERSION = fila["COD_MOVIMIENTO_REVERSION"] == DBNull.Value ? 0 : Convert.ToInt32(fila["COD_MOVIMIENTO_REVERSION"]);
            p.COMPROBANTES_GENERADOS = fila["FILTRO_COMP_GENERADOS"] != DBNull.Value && Convert.ToInt32(fila["FILTRO_COMP_GENERADOS"]) > 0;
            p.MENSAJE_SISTEMA = fila["MENSAJE"] == DBNull.Value ? null : fila["MENSAJE"].ToString();
        }


        /// <summary>
        /// Arma el texto que el formulario muestra con BSAlert.
        /// </summary>
        private string ArmarMensajeUsuario(ParametroEntrada p, string errorSistema)
        {
            var sb = new StringBuilder();

            switch (p.ESTADO_REVERSA)
            {
                case ESTADO_REVERSA_REVERSADA:
                    sb.Append("Bancard reverso el pago. ");
                    break;
                case ESTADO_REVERSA_SIMULADA:
                    sb.Append("Reversa SIMULADA (modo prueba, no se llamo a Bancard). ");
                    break;
                case ESTADO_REVERSA_SIN_HOOK:
                    sb.Append("El pago no tiene identificador de Bancard (hook_alias): la reversa en Bancard hay que gestionarla aparte. ");
                    break;
                case ESTADO_REVERSA_RECHAZADA:
                    sb.Append("Bancard RECHAZO la reversa (" + p.REVERSA_CODIGO + " - " + p.REVERSA_DESCRIPCION + "). El pago sigue cobrado. ");
                    break;
                case ESTADO_REVERSA_ERROR_API:
                    sb.Append("Bancard no acepto la solicitud de reversa: " + p.REVERSA_DESCRIPCION + ". El pago sigue cobrado. ");
                    break;
                default:
                    sb.Append("No se pudo confirmar la reversa con Bancard (estado DESCONOCIDO, reintentar): " + p.REVERSA_DESCRIPCION + ". ");
                    break;
            }

            if (p.REVERSA_INTERNA)
            {
                sb.Append("En el sistema se revirtio el movimiento (contramovimiento " + p.COD_MOVIMIENTO_REVERSION + ").");
                if (p.COMPROBANTES_GENERADOS)
                    sb.Append(" Se generaron notas de credito/debito por cuotas ya facturadas: revisarlas.");
            }
            else if (errorSistema != null)
            {
                sb.Append("ATENCION: no se pudo revertir en el sistema (" + errorSistema + "). Revertir el movimiento a mano.");
            }
            else if (!String.IsNullOrEmpty(p.MENSAJE_SISTEMA))
            {
                sb.Append(p.MENSAJE_SISTEMA);
            }
            else
            {
                sb.Append("En el sistema no se modifico nada.");
            }

            if (!p.REVERSA_GRABADA)
                sb.Append(" ATENCION: no se pudo registrar el intento en la base: " + p.REVERSA_ERROR_GRABACION);

            return sb.ToString();
        }


        /// <summary>
        /// Lee una macro Logica (VALOR_BOOLEANO) de CONFIGURACION_GENERAL.
        /// Si la macro no existe devuelve false (modo real).
        /// </summary>
        private bool ObtenerMacroBooleana(String macro)
        {
            var mDBHelperFB = new cDBHelperFB(base.ConnectionString);
            FbParameter[] dbParams = new FbParameter[]
            {
                cDBHelperFB.MakeParam("@MACRO_ENTRA", FbDbType.VarChar, 100, macro),
            };
            cRespuestaLlamada rl_macro = mDBHelperFB.ExecuteDataSetSP("PROC_GET_CONFIG_GENERAL_X_MACRO", dbParams);

            if (rl_macro.codError != 0)
                throw new Exception(rl_macro.error);

            var ds = (DataSet)rl_macro.resultado;
            if (ds.Tables.Count == 0 || ds.Tables[0].Rows.Count == 0)
                return false;

            var valor = ds.Tables[0].Rows[0]["VALOR_BOOLEANO"];
            return valor != DBNull.Value && Convert.ToInt32(valor) == 1;
        }


        /// <summary>
        /// Arma un texto legible con los mensajes de error de TPago.
        /// Mismo formato que se usa en Ejecutar() ("level:..---key:..---dsc:..---"),
        /// contemplando que el texto puede venir en "dsc" o en "description".
        /// </summary>
        private string FormatearMensajesTpago(List<Messages> mensajes)
        {
            if (mensajes == null || mensajes.Count == 0)
                return String.Empty;

            var sb = new StringBuilder();
            foreach (Messages me in mensajes)
            {
                if (me == null) continue;
                sb.Append("level:" + me.level + "---");
                sb.Append("key:" + me.key + "---");
                sb.Append("dsc:" + (me.dsc ?? me.description) + "---");
            }
            return sb.ToString();
        }


        /// <summary>
        /// Recorta un texto al largo máximo indicado (para no exceder el tamaño de los
        /// parámetros VARCHAR de Firebird). Devuelve null si el texto es null.
        /// </summary>
        private static string Recortar(string texto, int largoMaximo)
        {
            if (texto == null) return null;
            return texto.Length <= largoMaximo ? texto : texto.Substring(0, largoMaximo);
        }

        // ######################## FIN REVERSA DE PAGOS ###############################


        // #############################################################################
        // [ACT MONTO TPAGO - 2026-11-25] ACTUALIZACION DEL MONTO DE SUSCRIPCIONES
        // change dencinaodo-tpagos-validar-montos-contrato (design.md D5 / D9)
        // -----------------------------------------------------------------------------
        // ACCION = "PROCESAR_PENDIENTES": procesa la cola ACT_MONTOS_TPAGOS que arma el
        // formulario abm/LINKS_TPAGOS (solapa "Diferencias de monto") con
        // PROC_INS_LOTE_ACT_MONTO_TPAGO. COD_LOTE > 0 procesa ese lote; sin lote, toda la cola
        // (boton "Reprocesar pendientes"). El JS no espera esta respuesta: el usuario puede
        // cerrar el formulario y la peticion termina igual en el servidor.
        //
        // Por cada item (PROC_LIST_PEND_ACT_MONTO_TPAGO):
        //   1. PROC_SET_ACT_MONTO_TPAGO_INI: lo toma (EN_PROCESO) y lo revalida. Si ya no
        //      corresponde lo cierra NO_VALIDO; si otro proceso lo tomo, se saltea (OMITIDO).
        //   2. PUT {URLBTPAGO}/external-commerce/api/0.1/commerces/{TPAGCOMER}/branches/
        //      {TPAGOSUCU}/links/update-subscription-link con
        //      {"subscription_link_alias": LINK_ALIAS, "attrs": {"amount": MONTO_NUEVO}}
        //      (doc. API TPago v3.14, pags. 40-45). Con la macro TPAGACTSIM = 1 no se llama a
        //      Bancard (SIMULADO).
        //   3. PROC_SET_ACT_MONTO_TPAGO_FIN: cierra el item; solo con ACTUALIZADO pasa
        //      LINKS_TPAGOS.MONTO al monto nuevo.
        // Un error en un item no corta los demas. Si algo falla despues de tomarlo, el item
        // queda EN_PROCESO y "Reprocesar pendientes" lo retoma a los 10 minutos (reenviar el
        // mismo amount a Bancard es inocuo).
        // #############################################################################

        // Valor de ParametroEntrada.ACCION que procesa la cola.
        private const string ACCION_PROCESAR_PENDIENTES = "PROCESAR_PENDIENTES";

        // Procedimientos de la cola (db-scripts/validar_montos_tpago).
        private const string SP_LISTA_PEND_ACT_MONTO = "PROC_LIST_PEND_ACT_MONTO_TPAGO";
        private const string SP_INI_ACT_MONTO        = "PROC_SET_ACT_MONTO_TPAGO_INI";
        private const string SP_FIN_ACT_MONTO        = "PROC_SET_ACT_MONTO_TPAGO_FIN";

        // Macro de modo simulacion propia de esta accion (no se comparte con TPAGREVSIM: design.md D7).
        private const string MACRO_SIMULACION_ACT_MONTO = "TPAGACTSIM";

        // Estados de un item (los de la tabla, mas OMITIDO que solo vuelve en la respuesta).
        public const string ESTADO_ACT_ACTUALIZADO        = "ACTUALIZADO";
        public const string ESTADO_ACT_SIMULADO           = "SIMULADO";
        public const string ESTADO_ACT_NO_VALIDO          = "NO_VALIDO";
        public const string ESTADO_ACT_ERROR_API          = "ERROR_API";
        public const string ESTADO_ACT_ERROR_COMUNICACION = "ERROR_COMUNICACION";
        public const string ESTADO_ACT_OMITIDO            = "OMITIDO";


        /// <summary>
        /// Procesa los items PENDIENTE (o EN_PROCESO colgados) de la cola de actualizacion de
        /// montos: del lote p.COD_LOTE, o de toda la cola si p.COD_LOTE es 0.
        /// </summary>
        private ParametroEntrada EjecutarProcesarPendientes(ParametroEntrada p, string urlBase, string usuario, string password, string comercio, string sucursal)
        {
            LogjK3.log.Add("[ACT MONTO] ===== INICIO PROCESO DE LA COLA (lote "
                         + (p.COD_LOTE > 0 ? p.COD_LOTE.ToString() : "todos") + ", COD_USUARIO " + p.COD_USUARIO + ") =====");

            p.RESULTADOS = new List<ResultadoActMonto>();
            p.TOTAL_ACTUALIZADOS = 0;
            p.TOTAL_SIMULADOS = 0;
            p.TOTAL_NO_VALIDOS = 0;
            p.TOTAL_ERRORES = 0;

            bool simulacion = ObtenerMacroBooleana(MACRO_SIMULACION_ACT_MONTO);
            var url = urlBase + "/external-commerce/api/0.1/commerces/" + comercio
                    + "/branches/" + sucursal + "/links/update-subscription-link";

            List<int> pendientes = ListarPendientesActMonto(p.COD_LOTE);
            LogjK3.log.Add("[ACT MONTO] Items a procesar: " + pendientes.Count + " | simulacion (" + MACRO_SIMULACION_ACT_MONTO + "): " + simulacion);

            foreach (int codAct in pendientes)
            {
                var r = new ResultadoActMonto { COD_ACT_MONTO_TPAGO = codAct };
                try
                {
                    ProcesarItemActMonto(r, simulacion, url, "apps/" + usuario, password);
                }
                catch (Exception ex)
                {
                    // Un error en un item no corta los demas. Si el item ya estaba EN_PROCESO,
                    // "Reprocesar pendientes" lo retoma a los 10 minutos.
                    r.ESTADO = r.ESTADO ?? "ERROR";
                    r.MENSAJE = Recortar("Error del proceso: " + ex.Message, 500);
                    LogjK3.log.Add("[ACT MONTO] Item " + codAct + " con error: " + ex.ToString());
                }
                p.RESULTADOS.Add(r);

                switch (r.ESTADO)
                {
                    case ESTADO_ACT_ACTUALIZADO: p.TOTAL_ACTUALIZADOS++; break;
                    case ESTADO_ACT_SIMULADO:    p.TOTAL_SIMULADOS++;    break;
                    case ESTADO_ACT_NO_VALIDO:   p.TOTAL_NO_VALIDOS++;   break;
                    case ESTADO_ACT_OMITIDO:                             break;
                    default:                     p.TOTAL_ERRORES++;      break;
                }
            }

            LogjK3.log.Add("[ACT MONTO] ===== FIN PROCESO DE LA COLA: actualizados " + p.TOTAL_ACTUALIZADOS
                         + ", simulados " + p.TOTAL_SIMULADOS + ", no validos " + p.TOTAL_NO_VALIDOS
                         + ", con error " + p.TOTAL_ERRORES + " =====");
            return p;
        }


        /// <summary>
        /// PROC_LIST_PEND_ACT_MONTO_TPAGO: codigos de los items a procesar.
        /// </summary>
        private List<int> ListarPendientesActMonto(int codLote)
        {
            var mDBHelperFB = new cDBHelperFB(base.ConnectionString);
            FbParameter[] dbParams = new FbParameter[]
            {
                cDBHelperFB.MakeParam("@P_COD_LOTE", FbDbType.Integer, 0, codLote > 0 ? (object)codLote : DBNull.Value)
            };
            cRespuestaLlamada rl = mDBHelperFB.ExecuteDataSetSP(SP_LISTA_PEND_ACT_MONTO, dbParams);
            if (rl.codError != 0)
                throw new Exception("No se pudo leer la cola de actualizaciones: " + rl.error);

            var lista = new List<int>();
            var ds = (DataSet)rl.resultado;
            if (ds.Tables.Count > 0)
            {
                foreach (DataRow fila in ds.Tables[0].Rows)
                    lista.Add(Convert.ToInt32(fila["COD_ACT_MONTO_TPAGO"]));
            }
            return lista;
        }


        /// <summary>
        /// Procesa UN item de la cola: lo toma, llama a Bancard (o simula) y lo cierra.
        /// Completa r.ESTADO / r.MENSAJE; lanza excepcion solo si falla la base.
        /// </summary>
        private void ProcesarItemActMonto(ResultadoActMonto r, bool simulacion, string url, string usuarioApi, string password)
        {
            // 1) Tomar el item y revalidarlo (PROC_SET_ACT_MONTO_TPAGO_INI)
            var mDBHelperFB = new cDBHelperFB(base.ConnectionString);
            FbParameter[] paramsIni = new FbParameter[]
            {
                cDBHelperFB.MakeParam("@P_COD_ACT_MONTO_TPAGO", FbDbType.Integer, 0, r.COD_ACT_MONTO_TPAGO)
            };
            cRespuestaLlamada rlIni = mDBHelperFB.ExecuteDataSetSP(SP_INI_ACT_MONTO, paramsIni);
            if (rlIni.codError != 0)
                throw new Exception(SP_INI_ACT_MONTO + ": " + rlIni.error);

            var dsIni = (DataSet)rlIni.resultado;
            if (dsIni.Tables.Count == 0 || dsIni.Tables[0].Rows.Count == 0)
                throw new Exception(SP_INI_ACT_MONTO + " no devolvio resultado.");

            var filaIni = dsIni.Tables[0].Rows[0];
            r.COD_LINK_TPAGO = filaIni["COD_LINK_TPAGO"] == DBNull.Value ? 0 : Convert.ToInt32(filaIni["COD_LINK_TPAGO"]);
            r.COD_CONFIGURACION = filaIni["COD_CONFIGURACION"] == DBNull.Value ? 0 : Convert.ToInt32(filaIni["COD_CONFIGURACION"]);

            if (Convert.ToInt32(filaIni["RESULTADO"]) != 1)
            {
                bool finalizado = filaIni["FINALIZADO"] != DBNull.Value && Convert.ToInt32(filaIni["FINALIZADO"]) == 1;
                r.ESTADO = finalizado ? ESTADO_ACT_NO_VALIDO : ESTADO_ACT_OMITIDO;
                r.MENSAJE = filaIni["MENSAJE_ERROR"] == DBNull.Value ? null : filaIni["MENSAJE_ERROR"].ToString();
                LogjK3.log.Add("[ACT MONTO] Item " + r.COD_ACT_MONTO_TPAGO + " " + r.ESTADO + ": " + r.MENSAJE);
                return;
            }

            r.LINK_ALIAS = filaIni["LINK_ALIAS"].ToString().Trim();
            decimal montoNuevo = Convert.ToDecimal(filaIni["MONTO_NUEVO"]);

            // 2) Bancard (o simulacion)
            string estado;
            string mensaje;
            string respuestaCruda = null;
            int httpStatus = 0;

            if (simulacion)
            {
                estado = ESTADO_ACT_SIMULADO;
                mensaje = "Actualizacion SIMULADA (macro " + MACRO_SIMULACION_ACT_MONTO + " = 1): no se llamo a Bancard";
            }
            else if (!Regex.IsMatch(r.LINK_ALIAS, "^[A-Za-z0-9_-]{1,20}$"))
            {
                estado = ESTADO_ACT_ERROR_API;
                mensaje = "LINK_ALIAS con formato invalido: '" + r.LINK_ALIAS + "'";
            }
            else
            {
                // Guaranies sin decimales: Bancard espera un numero entero.
                var body = new ActMontoTpago
                {
                    subscription_link_alias = r.LINK_ALIAS,
                    attrs = new AtributosActMontoTpago { amount = (long)Math.Round(montoNuevo, 0, MidpointRounding.AwayFromZero) }
                };
                try
                {
                    respuestaCruda = ApiPutJson(url, JsonConvert.SerializeObject(body), usuarioApi, password, out httpStatus);
                    InterpretarRespuestaActMonto(respuestaCruda, httpStatus, out estado, out mensaje);
                }
                catch (Exception exHttp)
                {
                    LogjK3.log.Add("[ACT MONTO] Error de comunicacion con TPago: " + exHttp.ToString());
                    estado = ESTADO_ACT_ERROR_COMUNICACION;
                    mensaje = Recortar("Error de comunicacion con TPago: " + exHttp.GetBaseException().Message, 500);
                }
            }

            r.ESTADO = estado;
            r.MENSAJE = mensaje;
            LogjK3.log.Add("[ACT MONTO] Item " + r.COD_ACT_MONTO_TPAGO + " (" + r.LINK_ALIAS + " -> " + montoNuevo + "): " + estado + " " + mensaje);

            // 3) Cerrar el item (PROC_SET_ACT_MONTO_TPAGO_FIN). Si falla, el item queda EN_PROCESO.
            FbParameter[] paramsFin = new FbParameter[]
            {
                cDBHelperFB.MakeParam("@P_COD_ACT_MONTO_TPAGO", FbDbType.Integer, 0, r.COD_ACT_MONTO_TPAGO),
                cDBHelperFB.MakeParam("@P_ESTADO", FbDbType.VarChar, 30, estado),
                cDBHelperFB.MakeParam("@P_HTTP_STATUS", FbDbType.Integer, 0, httpStatus),
                cDBHelperFB.MakeParam("@P_RESPUESTA", FbDbType.Text, 0, respuestaCruda == null ? (object)DBNull.Value : respuestaCruda),
                cDBHelperFB.MakeParam("@P_MENSAJE_ERROR", FbDbType.VarChar, 500, Recortar(mensaje, 500))
            };
            cRespuestaLlamada rlFin = mDBHelperFB.ExecuteDataSetSP(SP_FIN_ACT_MONTO, paramsFin);
            if (rlFin.codError != 0)
                throw new Exception(SP_FIN_ACT_MONTO + ": " + rlFin.error);

            var dsFin = (DataSet)rlFin.resultado;
            if (dsFin.Tables.Count == 0 || dsFin.Tables[0].Rows.Count == 0)
                throw new Exception(SP_FIN_ACT_MONTO + " no devolvio resultado.");
            if (Convert.ToInt32(dsFin.Tables[0].Rows[0]["RESULTADO"]) != 1)
                throw new Exception(SP_FIN_ACT_MONTO + ": " + dsFin.Tables[0].Rows[0]["MENSAJE_ERROR"].ToString());
        }


        /// <summary>
        /// Traduce la respuesta del PUT update-subscription-link a un estado del item.
        /// status = "success" -> ACTUALIZADO; status = "error" -> ERROR_API con los mensajes;
        /// cuerpo vacio o no JSON -> ERROR_COMUNICACION.
        /// </summary>
        private void InterpretarRespuestaActMonto(string respuestaCruda, int httpStatus, out string estado, out string mensaje)
        {
            if (String.IsNullOrWhiteSpace(respuestaCruda))
            {
                estado = ESTADO_ACT_ERROR_COMUNICACION;
                mensaje = "TPago devolvio una respuesta vacia (HTTP " + httpStatus + ").";
                return;
            }

            RespuestaTpagoActMonto respuesta;
            try
            {
                respuesta = JsonConvert.DeserializeObject<RespuestaTpagoActMonto>(respuestaCruda);
            }
            catch (Exception exJson)
            {
                LogjK3.log.Add("[ACT MONTO] La respuesta no es JSON valido: " + exJson.Message);
                estado = ESTADO_ACT_ERROR_COMUNICACION;
                mensaje = Recortar("La respuesta de TPago no es un JSON valido (HTTP " + httpStatus + "): " + respuestaCruda, 500);
                return;
            }

            if (respuesta != null && String.Equals(respuesta.status, "success", StringComparison.OrdinalIgnoreCase))
            {
                estado = ESTADO_ACT_ACTUALIZADO;
                mensaje = "Monto actualizado en Bancard";
                return;
            }

            var mensajes = FormatearMensajesTpago(respuesta == null ? null : respuesta.messages);
            estado = ESTADO_ACT_ERROR_API;
            mensaje = Recortar(String.IsNullOrEmpty(mensajes)
                ? "TPago respondio status=" + (respuesta == null ? "(nulo)" : (respuesta.status ?? "(nulo)")) + " (HTTP " + httpStatus + ")."
                : mensajes, 500);
        }


        /// <summary>
        /// PUT con body JSON contra TPago; devuelve el body crudo de la respuesta. Igual que
        /// ApiReversaPago (no lanza por 4xx/5xx, solo ante fallas de comunicacion).
        /// </summary>
        private string ApiPutJson(string url, string bodyJson, string username, string password, out int httpStatus)
        {
            httpStatus = 0;
            LogjK3.log.Add("[ACT MONTO] PUT a api: " + url + " body: " + bodyJson);

            using (HttpClient client = new HttpClient())
            {
                var byteArray = Encoding.ASCII.GetBytes($"{username}:{password}");
                client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Basic", Convert.ToBase64String(byteArray));
                client.DefaultRequestHeaders.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));

                HttpContent content = new StringContent(bodyJson, Encoding.UTF8, "application/json");

                HttpResponseMessage response = client.PutAsync(url, content).Result;
                httpStatus = (int)response.StatusCode;

                string responseContent = response.Content.ReadAsStringAsync().Result;

                LogjK3.log.Add("[ACT MONTO] respuesta de api HTTP " + httpStatus + " string:" + responseContent);

                return responseContent;
            }
        }

        // ################ FIN ACTUALIZACION DEL MONTO DE SUSCRIPCIONES ################


        // #############################################################################
        // [BANCARD MONTO TPAGO - 2026-12-02] MONTO REAL EN BANCARD
        // change dencinaodo-tpagos-validar-montos-contrato (design.md D10)
        // -----------------------------------------------------------------------------
        // El monto de LINKS_TPAGOS no esta bien actualizado: lo que manda es lo que Bancard debita.
        // ACCION = "CONSULTAR_BANCARD" lo trae. La dispara la solapa "Diferencias de monto" cada vez
        // que se busca, sin bloquear la pantalla, y la grilla se vuelve a leer al terminar.
        //
        // Por cada suscripcion candidata (PROC_LIST_CAND_BANCARD_TPAGO, que ya deja afuera las
        // consultadas hace menos de 15 minutos):
        //   POST {URLBTPAGO}/external-commerce/api/0.1/commerces/{TPAGCOMER}/branches/{TPAGOSUCU}/
        //        subscribers_report/{link_alias}   con body {"page":1,"per_page":1}
        //   (doc. API TPago v3.17: el metodo es POST; con GET Bancard responde 403 Forbidden). subscription_link.amount es el monto vigente.
        //   Resultado -> PROC_SET_MONTO_BANCARD_TPAGO: OK / NO_ENCONTRADO / ERROR_API / ERROR_COMUNICACION.
        // Cada link se guarda apenas se consulta: si la peticion se corta (timeout), lo hecho queda
        // y el resto se retoma en la proxima busqueda. Tope por llamada: MAX_CONSULTAS_BANCARD.
        // #############################################################################

        // Valor de ParametroEntrada.ACCION que consulta los montos en Bancard.
        private const string ACCION_CONSULTAR_BANCARD = "CONSULTAR_BANCARD";

        private const string SP_LISTA_CAND_CONSULTA   = "PROC_LIST_CAND_BANCARD_TPAGO";
        private const string SP_GRABA_MONTO_BANCARD   = "PROC_SET_MONTO_BANCARD_TPAGO";

        // Una consulta repetida antes de estos minutos se saltea (cache).
        private const int MINUTOS_CACHE_BANCARD = 15;

        // Tope de consultas por llamada, para no pasar el tiempo maximo de la peticion.
        private const int MAX_CONSULTAS_BANCARD = 150;

        // Estados de la consulta (se graban en BANCARD_MONTOS_TPAGOS.ESTADO_CONSULTA).
        public const string CONSULTA_OK                 = "OK";
        public const string CONSULTA_NO_ENCONTRADO      = "NO_ENCONTRADO";
        public const string CONSULTA_ERROR_API          = "ERROR_API";
        public const string CONSULTA_ERROR_COMUNICACION = "ERROR_COMUNICACION";


        /// <summary>
        /// Consulta a Bancard el monto de las suscripciones candidatas de los ultimos p.DIAS dias y
        /// lo guarda en BANCARD_MONTOS_TPAGOS. No modifica nada en Bancard (solo GET).
        /// </summary>
        private ParametroEntrada EjecutarConsultarBancard(ParametroEntrada p, string urlBase, string usuario, string password, string comercio, string sucursal)
        {
            LogjK3.log.Add("[BANCARD MONTO] ===== INICIO CONSULTA DE MONTOS (dias " + p.DIAS + ") =====");

            p.TOTAL_CONSULTADOS = 0;
            p.TOTAL_CONSULTA_ERRORES = 0;
            p.TOTAL_CONSULTA_OMITIDOS = 0;

            // Links candidatos, sin repetir (un cliente con varios contratos comparte el link)
            var candidatos = new List<KeyValuePair<int, string>>();
            var vistos = new HashSet<int>();
            foreach (var c in ListarCandidatosConsultaBancard(p.DIAS))
            {
                if (vistos.Add(c.Key))
                    candidatos.Add(c);
            }

            LogjK3.log.Add("[BANCARD MONTO] Links a consultar: " + candidatos.Count + " (tope por llamada: " + MAX_CONSULTAS_BANCARD + ")");

            int hechos = 0;
            foreach (var c in candidatos)
            {
                if (hechos >= MAX_CONSULTAS_BANCARD)
                {
                    p.TOTAL_CONSULTA_OMITIDOS = candidatos.Count - hechos;
                    break;
                }
                hechos++;

                int codLink = c.Key;
                string alias = c.Value.Trim();
                string estado;
                decimal? monto = null;
                string mensaje = null;
                int httpStatus = 0;

                try
                {
                    if (!Regex.IsMatch(alias, "^[A-Za-z0-9_-]{1,20}$"))
                    {
                        estado = CONSULTA_ERROR_API;
                        mensaje = "LINK_ALIAS con formato invalido: '" + alias + "'";
                    }
                    else
                    {
                        var url = urlBase + "/external-commerce/api/0.1/commerces/" + comercio
                                + "/branches/" + sucursal + "/subscribers_report/" + Uri.EscapeDataString(alias);
                        string cruda = null;
                        try
                        {
                            cruda = ApiPostJson(url, "{\"page\":1,\"per_page\":1}", "apps/" + usuario, password, out httpStatus);
                            InterpretarRespuestaConsultaBancard(cruda, httpStatus, out estado, out monto, out mensaje);
                        }
                        catch (Exception exHttp)
                        {
                            LogjK3.log.Add("[BANCARD MONTO] Error de comunicacion con TPago (" + alias + "): " + exHttp.ToString());
                            estado = CONSULTA_ERROR_COMUNICACION;
                            mensaje = Recortar("Error de comunicacion con TPago: " + exHttp.GetBaseException().Message, 500);
                        }
                    }

                    GuardarMontoBancard(codLink, monto, estado, httpStatus, mensaje);
                    LogjK3.log.Add("[BANCARD MONTO] " + alias + " -> " + estado + (monto.HasValue ? " " + monto.Value : "") + (mensaje == null ? "" : " | " + mensaje));

                    if (estado == CONSULTA_OK) p.TOTAL_CONSULTADOS++;
                    else p.TOTAL_CONSULTA_ERRORES++;
                }
                catch (Exception ex)
                {
                    // Un error en un link (por ejemplo al grabar) no corta los demas.
                    p.TOTAL_CONSULTA_ERRORES++;
                    LogjK3.log.Add("[BANCARD MONTO] Link " + alias + " con error: " + ex.ToString());
                }
            }

            LogjK3.log.Add("[BANCARD MONTO] ===== FIN CONSULTA DE MONTOS: ok " + p.TOTAL_CONSULTADOS
                         + ", con error " + p.TOTAL_CONSULTA_ERRORES + ", para la proxima " + p.TOTAL_CONSULTA_OMITIDOS + " =====");
            return p;
        }


        /// <summary>
        /// PROC_LIST_CAND_BANCARD_TPAGO: (COD_LINK_TPAGO, LINK_ALIAS) a consultar.
        /// </summary>
        private List<KeyValuePair<int, string>> ListarCandidatosConsultaBancard(int dias)
        {
            var mDBHelperFB = new cDBHelperFB(base.ConnectionString);
            FbParameter[] dbParams = new FbParameter[]
            {
                cDBHelperFB.MakeParam("@P_DIAS", FbDbType.Integer, 0, dias),
                cDBHelperFB.MakeParam("@P_MINUTOS_CACHE", FbDbType.Integer, 0, MINUTOS_CACHE_BANCARD)
            };
            cRespuestaLlamada rl = mDBHelperFB.ExecuteDataSetSP(SP_LISTA_CAND_CONSULTA, dbParams);
            if (rl.codError != 0)
                throw new Exception("No se pudo leer los links a consultar en Bancard: " + rl.error);

            var lista = new List<KeyValuePair<int, string>>();
            var ds = (DataSet)rl.resultado;
            if (ds.Tables.Count > 0)
            {
                foreach (DataRow fila in ds.Tables[0].Rows)
                    lista.Add(new KeyValuePair<int, string>(Convert.ToInt32(fila["COD_LINK_TPAGO"]), fila["LINK_ALIAS"].ToString()));
            }
            return lista;
        }


        /// <summary>
        /// PROC_SET_MONTO_BANCARD_TPAGO: guarda el resultado de la consulta de UN link.
        /// Lanza excepcion si la llamada falla o RESULTADO != 1.
        /// </summary>
        private void GuardarMontoBancard(int codLink, decimal? monto, string estado, int httpStatus, string mensaje)
        {
            var mDBHelperFB = new cDBHelperFB(base.ConnectionString);
            FbParameter[] dbParams = new FbParameter[]
            {
                cDBHelperFB.MakeParam("@P_COD_LINK_TPAGO", FbDbType.Integer, 0, codLink),
                cDBHelperFB.MakeParam("@P_MONTO_BANCARD", FbDbType.Decimal, 0, monto.HasValue ? (object)monto.Value : DBNull.Value),
                cDBHelperFB.MakeParam("@P_ESTADO_CONSULTA", FbDbType.VarChar, 30, estado),
                cDBHelperFB.MakeParam("@P_HTTP_STATUS", FbDbType.Integer, 0, httpStatus),
                cDBHelperFB.MakeParam("@P_MENSAJE_ERROR", FbDbType.VarChar, 500, Recortar(mensaje, 500))
            };
            cRespuestaLlamada rl = mDBHelperFB.ExecuteDataSetSP(SP_GRABA_MONTO_BANCARD, dbParams);
            if (rl.codError != 0)
                throw new Exception(SP_GRABA_MONTO_BANCARD + ": " + rl.error);

            var ds = (DataSet)rl.resultado;
            if (ds.Tables.Count == 0 || ds.Tables[0].Rows.Count == 0)
                throw new Exception(SP_GRABA_MONTO_BANCARD + " no devolvio resultado.");
            if (Convert.ToInt32(ds.Tables[0].Rows[0]["RESULTADO"]) != 1)
                throw new Exception(SP_GRABA_MONTO_BANCARD + ": " + ds.Tables[0].Rows[0]["MENSAJE_ERROR"].ToString());
        }


        /// <summary>
        /// Traduce la respuesta de subscribers_report a un estado de consulta y al monto.
        /// success con suscriptores -> OK (subscription_link.amount); success sin suscriptores ->
        /// NO_ENCONTRADO; status = error -> ERROR_API con los mensajes; vacio o no JSON ->
        /// ERROR_COMUNICACION.
        /// </summary>
        private void InterpretarRespuestaConsultaBancard(string cruda, int httpStatus, out string estado, out decimal? monto, out string mensaje)
        {
            monto = null;
            mensaje = null;

            if (String.IsNullOrWhiteSpace(cruda))
            {
                estado = CONSULTA_ERROR_COMUNICACION;
                mensaje = "TPago devolvio una respuesta vacia (HTTP " + httpStatus + ").";
                return;
            }

            RespuestaSubscribersReport respuesta;
            try
            {
                respuesta = JsonConvert.DeserializeObject<RespuestaSubscribersReport>(cruda);
            }
            catch (Exception exJson)
            {
                LogjK3.log.Add("[BANCARD MONTO] La respuesta no es JSON valido: " + exJson.Message);
                estado = CONSULTA_ERROR_COMUNICACION;
                mensaje = Recortar("La respuesta de TPago no es un JSON valido (HTTP " + httpStatus + "): " + cruda, 500);
                return;
            }

            if (respuesta == null || !String.Equals(respuesta.status, "success", StringComparison.OrdinalIgnoreCase))
            {
                var msgs = FormatearMensajesTpago(respuesta == null ? null : respuesta.messages);
                estado = CONSULTA_ERROR_API;
                mensaje = Recortar(String.IsNullOrEmpty(msgs)
                    ? "TPago respondio status=" + (respuesta == null ? "(nulo)" : (respuesta.status ?? "(nulo)")) + " (HTTP " + httpStatus + ")."
                    : msgs, 500);
                return;
            }

            var primero = (respuesta.subscribers_report ?? new List<SubscriberReportItem>())
                          .FirstOrDefault(s => s != null && s.subscription_link != null && !String.IsNullOrWhiteSpace(s.subscription_link.amount));
            if (primero == null)
            {
                estado = CONSULTA_NO_ENCONTRADO;
                mensaje = "Bancard no informa suscriptores para este alias: no se puede conocer el monto";
                return;
            }

            decimal valor;
            if (!Decimal.TryParse(primero.subscription_link.amount.Trim(),
                                  System.Globalization.NumberStyles.Number,
                                  System.Globalization.CultureInfo.InvariantCulture, out valor) || valor < 0)
            {
                estado = CONSULTA_ERROR_API;
                mensaje = "Monto con formato invalido en la respuesta de Bancard: '" + primero.subscription_link.amount + "'";
                return;
            }

            estado = CONSULTA_OK;
            monto = valor;
        }


        /// <summary>
        /// POST contra TPago; devuelve el body crudo. Igual que ApiPutJson (no lanza por 4xx/5xx,
        /// solo ante fallas de comunicacion).
        /// </summary>
        private string ApiPostJson(string url, string jsonBody, string username, string password, out int httpStatus)
        {
            httpStatus = 0;
            LogjK3.log.Add("[BANCARD MONTO] POST a api: " + url + " body:" + jsonBody);

            using (HttpClient client = new HttpClient())
            {
                var byteArray = Encoding.ASCII.GetBytes($"{username}:{password}");
                client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Basic", Convert.ToBase64String(byteArray));
                client.DefaultRequestHeaders.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));

                HttpResponseMessage response = client.PostAsync(url, new StringContent(jsonBody, Encoding.UTF8, "application/json")).Result;
                httpStatus = (int)response.StatusCode;

                string responseContent = response.Content.ReadAsStringAsync().Result;

                LogjK3.log.Add("[BANCARD MONTO] respuesta de api HTTP " + httpStatus + " string:" + Recortar(responseContent, 1500));

                return responseContent;
            }
        }

        // ###################### FIN MONTO REAL EN BANCARD ######################


    } 



    public static class LogjK3
    {       
       
        public static List<string> log { get; set; } = new List<string>();        
       
        public static void Save()
        {   
            Type myType = typeof(WSServidorJK_V3.Models.cChatDA);
            var path = System.IO.Path.GetDirectoryName(myType.Assembly.Location) + "\\DLLExternas\\LogTPagoSubscription.txt";    
            using(StreamWriter sw = File.AppendText(path))
            {
                sw.WriteLine("---- " + DateTime.Now.ToString("dd/MM/yyyy HH:mm:ss")  + " ----");    
                foreach(String l in log)
                {
                    sw.WriteLine(" Log--"  + l); 
                }  

                 log  = new List<string>();     
                             
            }


        }



    }

}                                                       
-- Change: dm-ticket-75525-propuesta-personalizada-cotizacion | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-16
/*
  Change: dm-ticket-75525-propuesta-personalizada-cotizacion | Task: 1.1
  Macro nueva de CONFIGURACION_GENERAL para el reporte de cotizacion del CRM:
    CRMREPCOTZ: nombre del reporte que abre verPDF() de abm/widget_envio_cotizacion_crm.
                Vacia = crm_cotizacion_valle_angeles (comportamiento actual).
  En DESARROLLO queda vacia. En el cliente se carga al desplegar.
  COD_CONFIGURACION lo asigna CRE_CONFIGURACION_GENERAL.
  Idempotente: no inserta si la macro ya existe. 1 sentencia.
  Inverso: DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'CRMREPCOTZ';
*/

INSERT INTO CONFIGURACION_GENERAL (MODULO, ETIQUETA, DESCRIPCION, TIPO_DATO, VALOR_CARACTER,
  VALOR_BOOLEANO, MACRO)
SELECT 'MOD_VENTAS', 'Reporte de cotizacion CRM',
  'Nombre del reporte web que abre el widget de envio de cotizacion del CRM. Vacio: crm_cotizacion_valle_angeles.',
  'Caracter', '', 0, 'CRMREPCOTZ'
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'CRMREPCOTZ');

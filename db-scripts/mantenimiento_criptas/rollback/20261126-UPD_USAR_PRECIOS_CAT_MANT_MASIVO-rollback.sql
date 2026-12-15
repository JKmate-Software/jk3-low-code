/* ROLLBACK de UPD_USAR_PRECIOS_CAT_MANT_MASIVO.sql (change
   amo-ticket-69365-precio-categoria-y-nichos-mant-criptas, task 1.1).

   Control previo en DESARROLLO (2026-11-26, query_database de jk3-DESARROLLO): 0 configuraciones
   a corregir. El UPDATE no cambia filas en esta base, asi que aca no hay nada que revertir.

   Para Tepic (corrida manual): guardar el resultado del control previo y, si hubiera que revertir,
   usar el UPDATE inverso del encabezado del script filtrado por esos COD_CONFIGURACION:
   UPDATE CONFIG_CUOTAS_PERIODICAS SET USAR_PRECIOS_CATEGORIA = 0
   WHERE COD_CONFIGURACION IN (<codigos del control previo>);
*/

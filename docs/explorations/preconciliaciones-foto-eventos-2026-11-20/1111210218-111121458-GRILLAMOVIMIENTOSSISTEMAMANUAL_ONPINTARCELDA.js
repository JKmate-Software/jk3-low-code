if (columna == "FECHA") {
    if (valor)
        return (moment(valor).format('DD/MM/YYYY'));
}
if(!existePrecompilador("PRJ_SANTA_ROSA")){
    if (columna == "IMPORTE_S")
        if (valor)
            if (!isNaN(valor))
                return "<th> <div style=\"text-align: right;font-weight: bold;\">" + formatearNumeroinicio(valor) + "</div></th>";
                //return "<th> <div style=\"text-align: right;font-weight: bold;\">" + SeparadordeMiles(valor.toFixed()) + "</div></th>";
        else
            return "<th> <div style=\"text-align: right;font-weight: bold;\">0</div></th>";
    if (columna == "UNIDADES_S")
        if (valor)
            if (!isNaN(valor))
                return "<th> <div style=\"text-align: right;font-weight: bold;\">" + formatearNumeroinicio(valor) + "</div></th>";           
        else
            return "<th> <div style=\"text-align: right;font-weight: bold;\">0</div></th>";

}

return valor;
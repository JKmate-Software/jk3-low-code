if (columna == "FECHA") {
    if (valor)
        return (moment(valor).format('DD/MM/YYYY'));
}

if (columna == "DEBE")
    if (valor)
        if (!isNaN(valor))
            return "<th> <div style=\"text-align: right;font-weight: bold;\">" + SeparadordeMiles(valor.toFixed()) + "</div></th>";
    else
        return "<th> <div style=\"text-align: right;font-weight: bold;\">0</div></th>";
if (columna == "HABER")
    if (valor)
        if (!isNaN(valor))
            return "<th> <div style=\"text-align: right;font-weight: bold;\">" + SeparadordeMiles(valor.toFixed()) + "</div></th>";
    else
        return "<th> <div style=\"text-align: right;font-weight: bold;\">0</div></th>";
return valor;
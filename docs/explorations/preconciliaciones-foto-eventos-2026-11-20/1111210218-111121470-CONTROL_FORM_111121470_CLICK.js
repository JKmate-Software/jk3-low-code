const selMovSistema = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSSISTEMAMANUAL") || [];
const selMovBanco = FuncionesGrillas.seleccionado("GRILLAMOVIMIENTOSCARTOLAMANUAL") || [];

const dataMovSistema = (FuncionesGrillas.data("GRILLAMOVIMIENTOSSISTEMAMANUAL") || {}).filas || [];
const dataMovBanco = (FuncionesGrillas.data("GRILLAMOVIMIENTOSCARTOLAMANUAL") || {}).filas || [];

let importeMovSistema = 0;
let importeMovBanco = 0;

/* ===============================
   Sumar importes sistema
================================ */
selMovSistema.forEach(idx => {
    const fila = dataMovSistema[idx];
    if (fila && !isNaN(fila.UNIDADES_S)) {
        importeMovSistema += Number(fila.UNIDADES_S);
    }
});

/* ===============================
   Sumar importes banco
================================ */
selMovBanco.forEach(idx => {
    const fila = dataMovBanco[idx];
    if (fila && !isNaN(fila.IMPORTE_S)) {
        if(fila.TIPO_SALDO == "Debe"){
            importeMovBanco += Number(fila.IMPORTE_S);
        }else{
            importeMovBanco -= Number(fila.IMPORTE_S);
        }
        
    }
});

/* ===============================
   Validar tipos de saldo
================================ */
let tipoSaldoIguales = false;

for (const i of selMovSistema) {
    const movSistema = dataMovSistema[i];
    if (!movSistema || !movSistema.TIPO_SALDO) continue;

    for (const j of selMovBanco) {
        const movBanco = dataMovBanco[j];
        if (!movBanco || !movBanco.TIPO_SALDO) continue;

        if (
            movSistema.TIPO_SALDO.trim() ===
            movBanco.TIPO_SALDO.trim()
        ) {
            tipoSaldoIguales = true;
            break;
        }
    }

    if (tipoSaldoIguales) break;
}

/* ===============================
   Validaciones finales
================================ */
if (!existePrecompilador("PRJ_AREVALO")) {
    console.log(importeMovSistema.toFixed(2))

    console.log(importeMovBanco.toFixed(2))
    
    console.log(Math.abs(importeMovBanco).toFixed(2))
    if (importeMovSistema.toFixed(2) !== Math.abs(importeMovBanco).toFixed(2)) {
        BSAlert("Los importes a conciliar no son iguales.");
        return;
    }
    if (!existePrecompilador("PRJ_SANTA_ROSA")) {
        if (tipoSaldoIguales) {
            BSAlert("Los tipos de saldo no deben ser iguales.");
            return;
        }
        if (selMovSistema.length > 1 && selMovBanco.length > 1) {
            BSAlert("No se pueden conciliar los registros seleccionados.");
            return;
        }
    }

    


   
}

/* ===============================
   Generar conciliación
================================ */
GenerarConciliaciones();
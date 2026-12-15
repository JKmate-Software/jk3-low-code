"""
Change: apt-isr-intelsis-cruce-cobros-act (design D3)

Genera los lotes de carga de TMP_ISR_INTELSIS (tepic-prod) a partir del Excel ISR de Intelisis.

Uso (siempre con -I):
    python -I cargar_isr_intelsis.py "<ruta .xlsx>" "<carpeta de salida>"

- Lee la hoja 'BD COBROS actual': nombres de columna en la fila 2, datos desde la fila 4.
- Por fila arma un INSERT con las 40 columnas + NRO_FILA, CONTRATO_NORM y MOVID_EXCEL.
- Agrupa 200 INSERT por EXECUTE BLOCK, un bloque por archivo carga-NNN.sql.
- La carpeta de salida contiene datos personales de clientes: debe estar gitignorada
  (workspace/ISR/carga/). Este script no escribe en ninguna base.
"""
import datetime
import math
import os
import sys

import openpyxl

HOJA = 'BD COBROS actual'
FILA_NOMBRES = 2
FILA_DATOS = 4
FILAS_POR_LOTE = 200

# Columnas del Excel (fila 2) con el tipo y largo de TMP_ISR_INTELSIS (01-tmp-tablas.sql)
COLUMNAS = [
    ('CONTRATO', 'V', 50),
    ('CESION', 'V', 50),
    ('ESTATUS_PRODUCTOS_CESION', 'V', 50),
    ('FACTURA_CFDI', 'V', 100),
    ('TIPO_CONTRATO', 'V', 50),
    ('CATEGORIA', 'V', 100),
    ('FECHA_DE_VENTA', 'D', None),
    ('CLIENTE', 'V', 50),
    ('NOMBRE_DEL_CLIENTE', 'V', 150),
    ('PLAZO', 'V', 20),
    ('TIPO_CLIENTE', 'V', 100),
    ('ESTATUS', 'V', 50),
    ('FECHACANCELACION', 'D', None),
    ('ULT_FECHA_DE_VENC_PAGA', 'D', None),
    ('FECHA_DE_VENCI_ULT_PAGARE', 'D', None),
    ('FECHA_ULTIMO_ABONO', 'D', None),
    ('PRECIO_DE_VENTA_SIN_IVA', 'F', None),
    ('IVA', 'F', None),
    ('TOTAL_DEL_PRODUCTO', 'F', None),
    ('SALDO_TOTAL', 'F', None),
    ('PERIODO_PAGO', 'V', 30),
    ('ANTIGUEDAD_DE_DIAS', 'I', None),
    ('ESTATUS_OTORGAMIENTO', 'V', 50),
    ('ESTATUS_OTORGAMIENTO2', 'V', 50),
    ('FECHA_DE_OTORGAMIENTO', 'D', None),
    ('SUCURSAL', 'V', 50),
    ('RUTA', 'V', 50),
    ('FORMAPAGOTIPO', 'V', 50),
    ('ABONOS_SIN_IVA_ANT', 'F', None),
    ('IVA_ANT', 'F', None),
    ('ABONOS_TOTAL_ANT', 'F', None),
    ('ABONOS_SIN_IVA_ANIO_ACT', 'F', None),
    ('IVA_ANIO_ACT', 'F', None),
    ('ABONOS_TOTAL_ANIO_ACT', 'F', None),
    ('BONIFICACIONES_ANIO_ANT', 'F', None),
    ('BONIFICACIONES_ANIO_ACT', 'F', None),
    ('DEVOLUCIONCONTRATOSINIVA', 'F', None),
    ('DEVOLUCIONCONTRATOIVA', 'F', None),
    ('IMPORTECANCELACIONSINIVA', 'F', None),
    ('IMPORTECANCELACIONIVA', 'F', None),
]
LARGO_CONTRATO_NORM = 50
LARGO_MOVID = 20


class ErrorCarga(Exception):
    pass


def texto_sql(valor):
    return "'" + valor.replace("'", "''") + "'"


def lit_varchar(valor, largo, ubic):
    if valor is None:
        return 'NULL'
    if isinstance(valor, (datetime.datetime, datetime.date)):
        raise ErrorCarga(f'{ubic}: fecha en columna de texto ({valor!r})')
    if isinstance(valor, float) and valor.is_integer():
        valor = int(valor)
    s = str(valor)
    if s.strip() == '':
        return 'NULL'
    if len(s) > largo:
        raise ErrorCarga(f'{ubic}: {len(s)} caracteres, maximo {largo}')
    return texto_sql(s)


FECHAS_CON_HORA = {}


def lit_fecha(valor, ubic):
    if valor is None:
        return 'NULL'
    if isinstance(valor, datetime.datetime):
        if valor.time() != datetime.time(0, 0):
            # La columna es DATE (design D3: 'AAAA-MM-DD'): se descarta la hora y se informa
            columna = ubic.split(', ', 1)[1]
            FECHAS_CON_HORA[columna] = FECHAS_CON_HORA.get(columna, 0) + 1
        return f"'{valor.date().isoformat()}'"
    if isinstance(valor, datetime.date):
        return f"'{valor.isoformat()}'"
    if isinstance(valor, str) and valor.strip() == '':
        return 'NULL'
    raise ErrorCarga(f'{ubic}: no es fecha ({valor!r})')


def lit_double(valor, ubic):
    if valor is None:
        return 'NULL'
    if isinstance(valor, bool) or not isinstance(valor, (int, float)):
        if isinstance(valor, str) and valor.strip() == '':
            return 'NULL'
        raise ErrorCarga(f'{ubic}: no es numero ({valor!r})')
    if isinstance(valor, float) and (math.isnan(valor) or math.isinf(valor)):
        raise ErrorCarga(f'{ubic}: numero no finito ({valor!r})')
    return repr(valor) if isinstance(valor, float) else str(valor)


def lit_integer(valor, ubic):
    if valor is None:
        return 'NULL'
    if isinstance(valor, float) and valor.is_integer():
        valor = int(valor)
    if isinstance(valor, bool) or not isinstance(valor, int):
        if isinstance(valor, str) and valor.strip() == '':
            return 'NULL'
        raise ErrorCarga(f'{ubic}: no es entero ({valor!r})')
    return str(valor)


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    ruta_xlsx, carpeta = sys.argv[1], sys.argv[2]

    wb = openpyxl.load_workbook(ruta_xlsx, read_only=True, data_only=True)
    ws = wb[HOJA]

    nombres = next(ws.iter_rows(min_row=FILA_NOMBRES, max_row=FILA_NOMBRES, values_only=True))
    nombres = [str(n).strip() if n is not None else None for n in nombres[:len(COLUMNAS)]]
    esperados = [c[0] for c in COLUMNAS]
    if nombres != esperados:
        raise ErrorCarga(f'Encabezado de la fila {FILA_NOMBRES} distinto del esperado: {nombres}')

    lista_cols = ', '.join(['NRO_FILA'] + esperados + ['CONTRATO_NORM', 'MOVID_EXCEL'])
    inserts = []
    contratos = set()
    palabras_distintas_de_3 = set()
    no_ascii = set()

    for nro_fila, fila in enumerate(ws.iter_rows(min_row=FILA_DATOS, values_only=True), FILA_DATOS):
        fila = list(fila[:len(COLUMNAS)]) + [None] * (len(COLUMNAS) - len(fila[:len(COLUMNAS)]))
        if all(v is None or (isinstance(v, str) and v.strip() == '') for v in fila):
            continue
        valores = [str(nro_fila)]
        for (nombre, tipo, largo), valor in zip(COLUMNAS, fila):
            ubic = f'Fila {nro_fila}, {nombre}'
            if tipo == 'V':
                valores.append(lit_varchar(valor, largo, ubic))
            elif tipo == 'D':
                valores.append(lit_fecha(valor, ubic))
            elif tipo == 'F':
                valores.append(lit_double(valor, ubic))
            else:
                valores.append(lit_integer(valor, ubic))

        contrato = fila[0]
        if contrato is None or str(contrato).strip() == '':
            raise ErrorCarga(f'Fila {nro_fila}: CONTRATO vacio')
        contrato_norm = str(contrato).strip().upper()
        if len(contrato_norm) > LARGO_CONTRATO_NORM:
            raise ErrorCarga(f'Fila {nro_fila}: CONTRATO_NORM excede {LARGO_CONTRATO_NORM}')
        palabras = contrato_norm.split()
        movid = str(contrato).strip().split()[-1]
        if len(movid) > LARGO_MOVID:
            raise ErrorCarga(f'Fila {nro_fila}: MOVID_EXCEL excede {LARGO_MOVID}')
        if len(palabras) != 3:
            palabras_distintas_de_3.add(contrato_norm)
        if not contrato_norm.isascii():
            no_ascii.add(contrato_norm)
        contratos.add(contrato_norm)
        valores += [texto_sql(contrato_norm), texto_sql(movid)]

        inserts.append(f'  INSERT INTO TMP_ISR_INTELSIS ({lista_cols})\n'
                       f'  VALUES ({", ".join(valores)});')

    os.makedirs(carpeta, exist_ok=True)
    existentes = [f for f in os.listdir(carpeta) if f.startswith('carga') and f.endswith('.sql')]
    if existentes:
        raise ErrorCarga(f'La carpeta de salida ya tiene {len(existentes)} lotes carga-*.sql: '
                         'borrarlos antes de regenerar')

    archivos = 0
    bloques = []
    for i in range(0, len(inserts), FILAS_POR_LOTE):
        archivos += 1
        lote = inserts[i:i + FILAS_POR_LOTE]
        contenido = ('EXECUTE BLOCK AS\nBEGIN\n' + '\n'.join(lote) + '\nEND\n')
        bloques.append(contenido)
        with open(os.path.join(carpeta, f'carga-{archivos:03d}.sql'), 'w', encoding='utf-8',
                  newline='\n') as f:
            f.write(contenido)

    # Script unico para correr a mano (isql/IBExpert, conexion con charset UTF8): un COMMIT por lote
    with open(os.path.join(carpeta, 'carga-todo.sql'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('/* Carga de TMP_ISR_INTELSIS en tepic-prod - change apt-isr-intelsis-cruce-cobros-act.\n'
                '   Conectar con charset UTF8. Un COMMIT por lote: si falla, los lotes previos quedan. */\n'
                'SET TERM ^ ;\n')
        for n, contenido in enumerate(bloques, 1):
            f.write(f'\n/* Lote {n:03d}/{len(bloques):03d} */\n{contenido.rstrip()}^\nCOMMIT^\n')
        f.write('\nSET TERM ; ^\n')

    print(f'Filas: {len(inserts)}')
    print(f'Contratos distintos: {len(contratos)}')
    print(f'Archivos generados: {archivos}')
    print(f'Contratos con cantidad de palabras distinta de 3: {len(palabras_distintas_de_3)}')
    print(f'Contratos con caracteres no ASCII: {len(no_ascii)}')
    print(f'Fechas con hora (hora descartada, columna DATE): {FECHAS_CON_HORA or 0}')
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except ErrorCarga as e:
        print(f'ERROR: {e}', file=sys.stderr)
        sys.exit(2)

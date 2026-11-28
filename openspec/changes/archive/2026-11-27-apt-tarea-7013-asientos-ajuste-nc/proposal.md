**Tarea JKmate:** #7013 -- Cargar asientos de ajuste contable por NC dobles (#6957) y NC por descuento mal prorrateadas (#6979)
**Ticket JKmate:** #72215 -- Reportes Fiscales - ISR

# Proposal

## Why

Las NC corregidas por las tareas #6957 (NC dobles, 1.787) y #6979 (NC por descuento sin prorrateo, 1.782) ya
están reemitidas, pero el mayor de 2026 sigue mostrando los asientos contables de las NC originales:

- **#6957:** la 4104 CLIENTES CONTADO tiene 732.500,08 de más, entre enero y agosto.
- **#6979:** el descuento está mal repartido entre las cuentas de bonificación por concepto y las de IVA,
  por 237.134,36 entre enero y noviembre.

Los dos análisis ya calcularon, en la copia `tepic-test` (backup de prod del 25/11/2026), cómo está y cómo
debió ser cada asiento. Los Excel para la contadora están en `docs/explorations/`. Falta cargar en
tepic-prod un asiento de ajuste por período y origen, con sus centros de costo, para que el mayor quede
alineado con los asientos regenerados.

## What Changes

- **Cálculo en la copia (`tepic-test`, solo lectura):** diferencia entre el asiento debió ser y el vigente,
  por origen, período y cuenta, y además por centro de costo y sucursal. Se usa la regla de
  `PROC_IMPORTAR_ASIENTOS_CONTAB`. A nivel cuenta tiene que dar lo mismo que los Excel.
- **Staging en tepic-prod:**
  - las diferencias se copian a dos tablas `TMP_T7013_*`, con un script de `INSERT` generado desde la copia;
  - un SP `TMP_T7013_CARGAR_AJUSTE` arma cada asiento.
- **19 asientos de ajuste en tepic-prod** (8 de la #6957, de 2026-01 a 2026-08, y 11 de la #6979, de 2026-01
  a 2026-11):
  - fecha: último día del mes;
  - `TIPO_ASIENTO = 'Diario'`, `CODIGO` correlativo y descripción `AJUSTE T7013 NC DOBLES AAAA-MM` /
    `AJUSTE T7013 NC DESC AAAA-MM`;
  - `DET_ASIENTOS`: neto por cuenta;
  - `IMPUTACIONES_DET_ASIENTOS`: neto por centro de costo.
- **Traza y rollback:** `TEPIC_AJUSTES_NC_T7013` guarda el `COD_ASIENTO` de cada asiento cargado. El rollback
  borra esos asientos, y el detalle y las imputaciones se van en cascada.
- **Controles:**
  - antes de cargar: los asientos vigentes del universo en prod siguen iguales a la copia, cada período
    cierra y la suma de centros de costo coincide con la cuenta;
  - después: el neto vigente más el ajuste es igual al debió ser, por cuenta y período.

Las diferencias que la contadora encuentre después las corrige ella editando el asiento.

## Capabilities

### New Capabilities

Ninguna. Es una corrección de datos contables puntual: no cambia el comportamiento del sistema
(`skip_specs: true`, igual que #6957 y #6979).

### Modified Capabilities

Ninguna.

## Impact

- **Formularios:** ninguno. Los asientos se ven en el mayor y en el formulario de asientos contables como
  cualquier otro asiento manual.
- **Tools MCP de estructura:** no aplica.
- **Base de datos:** tepic-prod, por `firebird-clientes`, con ok puntual. La excepción vigente de tepic-prod
  no cubre la carga de asientos.
  - **Objetos nuevos descartables:** `TMP_T7013_AJ_CUENTA`, `TMP_T7013_AJ_CC`, `TMP_T7013_CARGAR_AJUSTE` y
    `TMP_EX_T7013_CONTROL`. Se anotan en `apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md`.
  - **Objeto que queda como traza:** `TEPIC_AJUSTES_NC_T7013`, igual que `TEPIC_NCDOBLES_REHACER` y
    `TEPIC_NCDESC_REHACER`.
  - **Datos:** 19 filas en `ASIENTOS`, más su detalle e imputaciones. No se modifica ningún asiento
    existente.
  - **Copia `tepic-test`:** solo consultas.
- **Dependencias (`dependencias.json`):** ninguna.
- **Scripts:** `db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/`. Son bases de cliente, así que quedan fuera
  del flujo de `pendientes/`.
- **Riesgos que quedan:**
  - **Asientos de módulo en prod:** los de las NC corregidas siguen con el detalle viejo, porque solo se
    regeneraron en la copia. Esas NC no se tienen que volver a importar a contabilidad ni regenerar, o el
    ajuste quedaría contado dos veces.
  - **Cuentas a revisar por la contadora:**
    - los casos que van a la 3974: N-0001-00005591, N-0002-00000679 y N-0000-00000259;
    - las cuentas que aparecen en el asiento regenerado (543, 570, 573 y 548) y las que dejan de aparecer
      (50, 249, 1313/1316 y 812/818);
    - el exceso de la 4104 en 9 asientos de la #6979 (2.775,26).

    Todo se carga igual, y ella edita lo que corresponda.
- **Fuera de alcance:**
  - timbrado y cancelaciones de la #6979;
  - las 8 NC dobles de agosto que no están en `TEPIC_NCDOBLES_REHACER`;
  - corregir las reglas contables que derivan a 3974;
  - regenerar los asientos de módulo en prod.

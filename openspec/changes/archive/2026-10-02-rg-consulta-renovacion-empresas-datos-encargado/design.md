## Context

- Para la motivación y el alcance, ver `proposal.md`.
- **Circuito actual:** `BTNBUSCAR_CLICK` → `WebserviceJKMT.Ejecutar("PROC_GET_VENC_RENOV_CONT_SS",
  {FECHA_DESDE, FECHA_HASTA})` → webservice cod. 111741449 (`DATASET_SQL`,
  `SELECT * FROM PROC_GET_VENC_RENOV_CONT_SS(...)`) → `FuncionesGrillas.llenarGrillaConPost` sobre
  `GRILLA_RENOVACIONES_EMPRESAS` (15 columnas visibles). `BTNEXPORTAR_CLICK` exporta las columnas
  visibles con `eliminarDatosInnecesarios` (`FORM_SCRIPTS`).
- **SP actual (DESARROLLO):**
  - Tiene 17 columnas de salida: las 15 de la grilla más `PORC_DESCUENTO_CONTRATO_SS` y
    `DESCUENTO_ACUMULADO`, que no se muestran.
  - El `FOR` principal recorre `CONTRATOS_SS C` con `INNER JOIN ENTIDADES E` / `VENDEDOR V` /
    `TIPOS_VENCIMIENTOS T` / `SUCURSALES S`.
  - Dentro de ese `FOR`, un `FOR` anidado recorre los planes (`CONS_PLANES_CERTIF_CONT_SS`) y hace
    `SUSPEND` por cada plan. Por eso **sale una fila por contrato y plan**.
  - Las variables por contrato se resetean a `NULL` al inicio de cada iteración.
- **Relaciones verificadas en DESARROLLO:**
  - `ENTIDADES.COD_EMPLEADO_RESPONSABLE` → `EMPLEADOS` (FK).
  - `CONFIG_CUOTA_PER_RENOVA.COD_CONFIGURACION` → `CONFIG_CUOTAS_PERIODICAS` (FK), que tiene
    `COD_CONTRATO_SS`.
  - `VENDEDOR.COD_EQUIPO` → `EQUIPO_VENDEDORES.COD_JEFE_EQUIPO`. **Esta relación no tiene FK.** Los
    datos indican que el jefe es un `COD_VENDEDOR`: el equipo "SUAREZ ORLANDO" tiene como jefe a
    "ORLANDO SUAREZ" en `VENDEDOR`, y buscado en `EMPLEADOS` el mismo código no coincide.
- **Tipos de origen:**
  - `ENTIDADES.TELEFONO` / `FAX`: `VARCHAR(50)`.
  - `ENTIDADES.EMAIL` / `EMAIL2` / `EMAIL3`: `VARCHAR(100)`.
  - `EMPLEADOS.APELLIDO_NOMBRE`: `VARCHAR(71)`.
  - `VENDEDOR.NOMBRE`: `VARCHAR(50)`.
  - `FECHA_HORA_REALIZO`: `TIMESTAMP`.

## Goals / Non-Goals

**Goals:**
- Agregar las 8 columnas solo como **columnas de salida nuevas al final** del SP. Los parámetros,
  las columnas actuales y la cantidad de filas no cambian.

**Non-Goals:**
- El cargo del encargado (descartado por el cliente).
- Cargar o editar los datos de la empresa: se leen los que ya existen.
- Cambiar los filtros, el layout de los filtros, la exportación o el webservice.

## Decisions

1. **Modificar el SP existente en lugar de crear uno nuevo.** El webservice hace `SELECT *` y el
   único consumidor es este formulario, así que agregar columnas al final tiene riesgo BAJO.
   - Alternativa descartada: un SP aparte para los datos nuevos, con una segunda llamada desde el JS
     y el cruce hecho en el cliente. Agrega complejidad y no aporta nada.

2. **Encargado y contacto salen directo de `ENTIDADES E`**, que ya está en el `FOR` principal. Hay
   que sumar al select `E.COD_EMPLEADO_RESPONSABLE`, `E.TELEFONO`, `E.FAX`, `E.EMAIL`, `E.EMAIL2` y
   `E.EMAIL3` en variables locales.
   - El nombre sale de `EMPLEADOS.APELLIDO_NOMBRE` con un `LEFT JOIN` o un subselect, para que una
     empresa sin responsable no se pierda del resultado (con un `INNER JOIN` se perdería).
   - **Sin concatenación** (pedido del cliente, reemplaza la versión inicial que concatenaba con
     ` / `): cada campo de `ENTIDADES` va a su propia columna — `TELEFONO` → `TELEFONO_ENCARGADO`,
     `FAX` → `FAX_ENCARGADO`, `EMAIL` → `EMAIL_ENCARGADO`, `EMAIL2` → `EMAIL2_ENCARGADO`, `EMAIL3` →
     `EMAIL3_ENCARGADO`. Un valor vacío (`TRIM(...) = ''`) se devuelve como `NULL`. Los nombres
     espejan el campo de origen para que sea obvio de dónde sale cada uno.
   - El nombre del responsable se expone como `GESTOR_DE_CARTERA` (antes `NOMBRE_ENCARGADO`, renombrado
     a pedido del cliente). Teléfonos y correos conservan el sufijo `_ENCARGADO`.
   - Fuentes descartadas: `RESPONSABLES_CLIENTES` y `ENTIDADES_CONTACTOS`, porque el cliente indicó
     que los datos salen de `ENTIDADES`.

3. **`FECHA_ULT_RENOVACION` se calcula por contrato** (confirmado por el desarrollador). Se usa un
   subselect `MAX(R.FECHA_HORA_REALIZO)` sobre `CONFIG_CUOTAS_PERIODICAS CO JOIN
   CONFIG_CUOTA_PER_RENOVA R ON R.COD_CONFIGURACION = CO.COD_CONFIGURACION`, filtrando
   `CO.COD_CONTRATO_SS = :COD_CONTRATO_SS AND CO.FECHA_BAJA IS NULL`. El filtro `FECHA_BAJA` es el
   mismo que usa `CONS_PLANES_CERTIF_CONT_SS`. Se calcula una vez por contrato, fuera del `FOR` de
   planes, y se repite en cada fila de ese contrato.
   - Se devuelve como `TIMESTAMP` (el tipo de origen). El JS lo formatea como `DD/MM/YYYY`.

4. **`JEFE_VENDEDOR` es el jefe del vendedor por defecto del contrato** (confirmado por el
   desarrollador): `C.COD_VENDEDOR_X_DEFECTO` → `VENDEDOR.COD_EQUIPO` → `EQUIPO_VENDEDORES.COD_JEFE_EQUIPO`
   → `VENDEDOR.NOMBRE`. Se calcula con un subselect por contrato.
   - No se filtra por `EQUIPO_VENDEDORES.FECHA_BAJA`: se muestra el jefe del equipo asignado hoy al
     vendedor, aunque el equipo tenga fecha de baja, para no ocultar datos.

5. **Reset de variables.** Las 8 variables nuevas se ponen en `NULL` al inicio de cada iteración del
   `FOR` principal, igual que `TELEFONO`, `DOMICILIO` y el resto. Un `SELECT ... INTO` sin filas no
   pisa el valor anterior, y sin el reset una fila podría arrastrar los datos del contrato anterior.

6. **Tipos de salida** (según `firebird-conventions`):
   - `GESTOR_DE_CARTERA VARCHAR(71)`
   - `TELEFONO_ENCARGADO VARCHAR(50)`
   - `FAX_ENCARGADO VARCHAR(50)`
   - `EMAIL_ENCARGADO VARCHAR(100)`
   - `EMAIL2_ENCARGADO VARCHAR(100)`
   - `EMAIL3_ENCARGADO VARCHAR(100)`
   - `FECHA_ULT_RENOVACION TIMESTAMP`
   - `JEFE_VENDEDOR VARCHAR(50)`

   Ningún nombre es palabra reservada y todos tienen menos de 31 caracteres.

7. **Cambios en JS.** En `BTNBUSCAR_CLICK` solo se agrega el formateo de `FECHA_ULT_RENOVACION`,
   con el mismo patrón de las otras fechas (`moment(...).format("DD/MM/YYYY")`). `BTNEXPORTAR_CLICK`
   y `FORM_SCRIPTS` no se tocan.

8. **Grilla.** Las 8 columnas nuevas van en el control 111749826, visibles y de solo lectura, **entre
   "Cantidad solicitudes" y "Total plan"**: las nuevas en `POSICION` 15 a 22 (en el orden de salida
   del SP) y `TOTAL_PLAN` (`CONTROL_GRID_111749826_14`) en `POSICION` 23, último lugar. Encabezados:
   "Gestor de cartera", "Teléfono", "Fax", "Email", "Email 2", "Email 3", "Última renovación" y
   "Jefe vendedor". El orden
   visual de una columna de grilla lo define `POSICION`, no `ORDEN`, que es un identificador interno
   y no se cambia. Las columnas en `POSICION` 1 a 14 quedan igual.
   - La exportación a Excel no se toca: arma las columnas en el orden de los campos que devuelve el
     SP, no en el de la grilla. Que siga el orden de la grilla queda fuera de alcance porque no se
     pidió.

9. **Ajuste sobre lo ya implementado.** La primera versión ya está aplicada (SP en DESARROLLO y 5
   columnas de grilla: órdenes 16 a 20). Para llegar a las 8 columnas:
   - **SP:** un segundo `ALTER PROCEDURE` (`alter_proc_get_venc_renov_cont_ss_v2.sql`) que parte del
     DDL hoy aplicado: reemplaza `NOMBRE_ENCARGADO`/`TELEFONOS_ENCARGADO`/`CORREOS_ENCARGADO` por las
     6 columnas nuevas y deja `FECHA_ULT_RENOVACION` y `JEFE_VENDEDOR` al final. Las 17 columnas
     originales no cambian.
   - **Grilla:** se reutilizan las columnas ya creadas cambiando `CAMPO` y título con
     `modificar_columna_grilla` (orden 16 → `GESTOR_DE_CARTERA`, 17 → `TELEFONO_ENCARGADO`, 18 →
     `EMAIL_ENCARGADO`) y se agregan 3 con `agregar_columna_grilla` (`FAX_ENCARGADO`,
     `EMAIL2_ENCARGADO`, `EMAIL3_ENCARGADO`). Si `modificar_columna_grilla` no permite cambiar
     `CAMPO`, se eliminan esas 3 columnas con `eliminar_columna_grilla` y se crean las 6 de nuevo.
   - **JS:** `BTNBUSCAR_CLICK` no cambia (solo formatea `FECHA_ULT_RENOVACION`, que se mantiene).

## Risks / Trade-offs

- [`EQUIPO_VENDEDORES.COD_JEFE_EQUIPO` no tiene FK y su significado se infiere de los datos] → Se
  valida en la tarea 2.2 contra equipos reales de DESARROLLO (por ejemplo, el equipo 2 debe dar
  "ORLANDO SUAREZ"). Si en Plenitud el jefe resultara ser un empleado, se cambia el subselect a
  `EMPLEADOS` antes de aplicar.
- [Hay pocos datos de prueba en DESARROLLO] → De los 43 contratos activos, 28 tienen correo, 2 tienen
  jefe de equipo, 1 tiene renovación registrada y ninguno tiene `COD_EMPLEADO_RESPONSABLE`. El nombre
  del encargado no se puede ver con datos reales de DESARROLLO; se valida en Plenitud o con un dato
  de prueba que confirme el desarrollador. Queda anotado en tasks.
- [Ocho columnas nuevas ensanchan la grilla] → Se acepta: es lo que pidió el cliente (campos
  separados en vez de concatenados).

## Migration Plan

1. Guardar el DDL actual del SP como rollback y aplicar el `ALTER PROCEDURE`, con confirmación del
   desarrollador.
2. Agregar las columnas de la grilla, ajustar el evento y compilar el formulario.
3. **Ajuste (Decisión 9):** guardar el DDL hoy aplicado como rollback del ajuste, aplicar el script v2
   con confirmación del desarrollador, ajustar la grilla y compilar.
4. **Rollback:** reaplicar el DDL guardado (versión aplicada o el original, según hasta dónde se
   quiera volver). Las columnas de grilla sin datos quedan vacías y
   se pueden quitar con `eliminar_columna_grilla`.

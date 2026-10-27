# Consultas pendientes — Consulta de afectación de cuentas contables

Change `amo-consulta-afectacion-cuentas-contables` · Tarea #D-6416 · Ticket #74780 (Inmobiliaria de Cortés)

El SP `PROC_LIST_AFECTACION_CUENTAS` no se aplica hasta tener respuesta de la consulta 2. La 3 se necesita
antes de probar el Excel. Cada consulta es un mensaje independiente, listo para enviar por el canal habitual.

| Consulta | Estado |
|---|---|
| 1. APELAEZ — `_TRAS` y filtro por cuenta | **Resuelta el 2026-10-26** por el desarrollador: se excluyen las `_TRAS` y el filtro es por cuentas imputables, con coincidencia exacta. Se deja como registro de la evidencia. |
| 2. RGOMEZ — contrato del SP | **Conformidad provisoria el 2026-10-26**: todavía no empezó el reporte, las siete columnas probablemente alcanzan y avisará si necesita otra. La compatibilidad se verifica cuando desarrolle el reporte (task 5.6) |
| 3. Runtime web — `WebapiJKMT.exportar` | Pendiente |
| 4. Responsable funcional — cuentas no imputables | Se envía **después del pase**, con los datos del cliente |

---

## 1. Para APELAEZ — columnas `*_VENTA_*_TRAS` y filtro por cuenta (resuelta, no enviar)

**Asunto:** Tarea #D-6416 — ¿excluimos las cuentas de traslado (`_TRAS`) del listado?

Hola Andrés. Antes de crear el SP de la consulta de afectación de cuentas necesito confirmar dos puntos de la
tarea.

**a) Las 10 columnas `COD_CUENTA_VENTA_DEBE_TRAS` / `COD_CUENTA_VENTA_HABER_TRAS`** (de artículos, alícuotas,
descuentos, recargos y gastos). La tarea las incluye y pide validar con datos que coincidan con `CUENTAS`. Lo
validé y no coinciden: son cuentas de fondos, igual que `ALICUOTAS.COD_CUENTA_FONDO_1`, que la tarea ya deja
afuera.

- **Relaciones:** 8 de las 10 tienen FK a `CUENTAS_FONDOS` y las otras 2 no tienen FK. Ninguna apunta a
  `CUENTAS`.
- **Carga en los ABM JK3:** en `abm/articulos`, `abm/alicuotas`, `abm/cat_descuentos`, `abm/cat_gastos` y
  `abm/cat_recargos`, las `_TRAS` se eligen de cuentas de fondos (`CUENTAS_FONDOS`, `PROC_GET_CUENTAS_FONDOS`,
  `PROC_GET_CUENTA_FONDO_IMP_CONT`). Las demás columnas de cuenta, en esos mismos ABM, se eligen del plan
  contable.
- **Uso:** `PROC_DAR_ASIENTO_TRASLADO` → `PROC_GEN_MOV_FONDOS_ASOC_VTA_SC` las graba en
  `DET_MOVIMIENTOS_FONDOS.COD_CUENTA`, cuya FK es a `CUENTAS_FONDOS`. Es el movimiento de fondos "TRAS. MOV.".
  La cuenta contable afectada es la contable de ese fondo, no el valor de la columna.
- **Datos (DESARROLLO):** hay 8 valores cargados, todos en categorías. 6 no existen en `CUENTAS`. El de
  `CAT_RECARGOS` (1073741830) existe en los dos planes, pero es otra cosa en cada uno: en fondos, "RETIRO
  DIRECTOR SR DAGLIO"; cruzado con `CUENTAS`, "9.1.54.00 Reserva Legal GND". El listado mostraría esa cuenta
  contable, que es incorrecta.

Opciones:

1. **Excluirlas (lo que propongo).** Mismo criterio que `COD_CUENTA_FONDO_1`. El listado queda solo con cuentas
   del plan contable.
2. Dejarlas como dice la tarea. Salen como "(No existe en el plan de cuentas)" o con una cuenta equivocada.
3. Traducirlas a la cuenta contable del fondo (`CUENTAS_FONDOS.COD_CUENTA_CONTABLE`). Muestra lo que termina
   afectado, pero es una regla nueva que la tarea no pide.

**b) Filtro por cuenta.** Lo dejé por coincidencia exacta, como dice la tarea. Si el usuario elige un rubro (una
cuenta padre), no ve nada, porque las entidades apuntan a cuentas de movimiento. ¿Alcanza así, o el cliente
necesita elegir un rubro y ver todas sus subcuentas?

¿Me confirmás a) y b)? Hasta tener tu respuesta, no aplico nada en la base.

---

## 2. Para RGOMEZ — contrato del SP para el reporte Stimulsoft

**Asunto:** Tarea #D-6416 — contrato de `PROC_LIST_AFECTACION_CUENTAS` para tu reporte

Hola. El reporte Stimulsoft de la consulta de afectación de cuentas (tu tarea) va a usar el mismo SP que el
formulario, así que te paso el contrato antes de crearlo, para que no haya que cambiarlo después.

```
PROC_LIST_AFECTACION_CUENTAS (
    P_COD_CUENTA INTEGER,      -- opcional, cuenta exacta (sin subcuentas); el form ofrece solo imputables
    P_TABLA VARCHAR(31),       -- opcional: ARTICULOS, ALICUOTAS, CAT_DESCUENTOS, CAT_RECARGOS, CAT_GASTOS,
                               --           CONCEPTOS, CONCEPTOS_COMPRAS, GASTOS, CUENTAS_FONDOS
    P_ENTIDAD VARCHAR(100)     -- opcional, texto contenido en la descripción, sin distinguir mayúsculas
)
RETURNS (
    TABLA VARCHAR(31),             -- tabla de origen
    COD_ENTIDAD VARCHAR(50),       -- PK de la entidad, como texto (COD_ARTICULO es alfanumérico)
    ENTIDAD VARCHAR(100),          -- descripción (CATEGORIA en las CAT_*)
    ROL_CUENTA VARCHAR(31),        -- columna de origen sin COD_CUENTA_ (ej. COMPRA_2, IVA_ARTICULO)
    COD_CUENTA INTEGER,            -- valor asignado
    CODIGO_JERARQUICO VARCHAR(50), -- de CUENTAS (nulo si la cuenta no existe en el plan)
    DESCRIPCION_CUENTA VARCHAR(50) -- de CUENTAS, o '(No existe en el plan de cuentas)'
)
```

- **Filas:** una por entidad y columna de cuenta con valor, incluidas las entidades dadas de baja. Ordenadas por
  código jerárquico, cuenta, tabla, entidad y rol.
- **Columnas de cuenta:** 53. No entran las columnas de traslado `*_VENTA_*_TRAS` (son cuentas de fondos), las
  NIF ni las cuentas de fondos de alícuotas y cuentas de fondos.
- **Volumen:** en DESARROLLO, sin filtros, 4.859 filas.
- **Sin columnas técnicas:** no devuelve `RESULTADO`/`MENSAJE_ERROR`, así que el Excel y el reporte reciben
  solo estas siete columnas.

Preguntas:

1. ¿Te sirven estas columnas y tipos para el reporte?
2. ¿Necesitás alguna más? Por ejemplo, el `CODIGO` de la cuenta (el número que se ve en los combos), la fecha
   de baja de la entidad o un total.
3. ¿El reporte usa los mismos tres filtros, o necesita otros?

---

## 3. Para el responsable del runtime web — publicación de `WebapiJKMT.exportar`

**Asunto:** ¿Cuándo se publica `WebapiJKMT.exportar` (Excel del servidor) en DESARROLLO y en Inmobiliaria de
Cortés?

Hola. La tarea #D-6416 pide exportar a Excel con `WebapiJKMT.exportar`, que llama a `Export/GenerarExcel` de la
API. Lo que verifiqué el 26/10/2026 en DESARROLLO:

- El runtime web (`http://telemedicina.jakemate.net:7950`) sirve `/js/cWebapiJKMT.js?nocache=5`, con
  Last-Modified del 04/09/2025 y 7.075 bytes. Esa versión solo tiene `llamada` y `capturarDebug`, no
  `exportar`.
- La versión que trae `exportar` (10.969 bytes) es la que proyecta el ADA VFS
  (`C:\Jakemate\ADA_VFS\Resources\api\cWebapiJKMT.js`). Es más nueva que la publicada.
- La API de esta instancia es `http://telemedicina.jakemate.net:7951/api`.
- En Plenitud, el 21/10, `exportar` ya existía y llegaba al servidor, pero fallaba con: "No se encontró la
  carpeta solicitada 'temp' en FilesConfig.FolderAttachments". Falta configurar esa carpeta en el appsettings de
  la API.

Preguntas:

1. ¿Cuándo se publica la versión nueva de `cWebapiJKMT.js` en DESARROLLO y en el servidor de Inmobiliaria de
   Cortés?
2. ¿La API de esos servidores ya tiene el controlador `Export/GenerarExcel` y la carpeta `temp` configurada en
   `FilesConfig.FolderAttachments`?
3. ¿`exportar` es la convención prevista para los Excel nuevos, o hay que seguir usando `XLSX` en el navegador
   (como `abm/informe_egresos_motivo`) hasta que se publique? No voy a implementar la alternativa sin esta
   respuesta.

### Cómo verificarlo en el entorno del cliente

No hace falta modificar nada; son solo lecturas y una prueba manual:

1. **Front (JS publicado).** Abrir cualquier formulario del cliente y, en la consola del navegador, ejecutar
   `typeof WebapiJKMT.exportar`. Tiene que dar `'function'`. Otra forma: abrir
   `<url del runtime>/js/cWebapiJKMT.js` y buscar `exportar(` y `GenerarExcel`.
2. **API.** En un formulario que ya use `exportar` (`abm/consulta_saldos`, 100841200, o `abm/mayor_contabilidad`,
   100841194), hacer una exportación real. Tiene que descargar el archivo. Si aparece el error de la carpeta
   `temp`, falta la configuración del punto 2.
3. **Columnas.** Abrir el archivo y confirmar que trae las columnas de salida del SP, con los nombres del SP como
   títulos.

---

## 4. Para el responsable funcional (después del pase) — asignaciones a cuentas no imputables

**Antes de enviarla:** correr en la base del cliente esta consulta de solo lectura, que necesita el SP ya
aplicado, y completar el mensaje con el resultado.

```sql
SELECT P.TABLA, P.COD_ENTIDAD, P.ENTIDAD, P.ROL_CUENTA, P.COD_CUENTA, P.CODIGO_JERARQUICO, P.DESCRIPCION_CUENTA
FROM PROC_LIST_AFECTACION_CUENTAS(NULL, NULL, NULL) P
JOIN CUENTAS C ON C.COD_CUENTA = P.COD_CUENTA
WHERE C.DE_MOVIMIENTO = 0
ORDER BY P.TABLA, P.ENTIDAD, P.ROL_CUENTA;
```

Si devuelve cero filas, no hace falta enviar la consulta: el selector de imputables cubre todas las asignaciones.

**Asunto:** Consulta de afectación de cuentas — ¿alcanza el filtro por cuentas imputables?

Hola. En la nueva Consulta de Afectación de Cuentas Contables, el filtro "Cuenta" ofrece solo cuentas
imputables (de movimiento), y busca por coincidencia exacta.

En su base hay `<N>` configuraciones que tienen asignada una cuenta **no imputable** (un rubro), por ejemplo:
`<pegar 2 o 3 filas del resultado>`.

Esas configuraciones aparecen en la consulta si se busca sin elegir cuenta, o filtrando por tabla o por el nombre
de la entidad. Lo que no se puede es encontrarlas eligiendo esa cuenta en el filtro, porque no figura entre las
imputables.

Preguntas:

1. ¿Alcanza con verlas así, o necesitan poder buscar también por esas cuentas?
2. ¿Esas asignaciones a un rubro son correctas, o son configuraciones a corregir en el ABM correspondiente?
   La consulta solo informa; no cambia nada.

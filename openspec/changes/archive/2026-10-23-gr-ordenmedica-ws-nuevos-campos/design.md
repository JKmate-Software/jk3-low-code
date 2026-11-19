## Context

Ver proposal.md - Why. Estado verificado en `AREVALO64_FINISHED` con `firebird-lectura` el
2026-10-23:

- Los 4 webservices son `DATASET_SQL` y tienen sus parámetros registrados con tipo y largo
  (`consultar_parametros_webservice`; corregido en la implementación, 2026-10-23: una primera
  consulta directa a `PARAMS_METODOS_WEBSERV` había dado vacío por un filtro mal armado). Cada `@`
  nuevo del SQL necesita su parámetro registrado. Los que el JS no envía llegan en NULL. Así
  funcionan hoy `COD_COBERTURA_MEDICA`, `COD_CONFIGURACION`, `ORDEN`, `COD_SANATORIO` y
  `COD_ATENCION` de `setInsertaOrdenMed`, que ninguna pantalla manda.
  - `setInsertaOrdenMed`: 14 parámetros (incluye un `PCOD_ORDEN_MEDICA` que el SQL no usa).
  - `setInsertaDetOrMed`: 6 parámetros, con `PRACTICA` y `DIAGNOSTICO` como `VarChar 100`.
  - `getDetOrdenesMed`: solo `PCOD_ORDEN_MEDICA`.
  - `setInsertaOrdenMed` (1000047) → `PROC_INSERT_ORDEN_MEDICA(13 parámetros)`.
  - `setInsertaDetOrMed` (1000050) → `PROC_INSERTA_DET_ORDEN_MEDICA(6 parámetros)`.
  - `getOrdenMedica` (10000138) → `select * from PROC_GET_ORDEN_MEDICA(@PCOD_ORDEN_MEDICA)`.
  - `getDetOrdenesMed` (10000151) → `SELECT COD_ORDEN_MEDICA, ORDEN, EXAMEN, DIAGNOSTICO, COD_CODIGO_CIE FROM PROC_GET_ORDENES_MEDICAS(@PCOD_ORDEN_MEDICA)`.
- `GRILLADETALLES` de `1000010195-ordenmedica` usa las columnas `EXAMEN`, `DIAGNOSTICO` y
  `OPERACIONES`.
- `PROC_GET_ORDENES_MEDICAS` asigna `R.OBSERVACIONES` y después `D.OBSERVACIONES` a la misma salida
  `OBSERVACIONES`. Por eso hoy devuelve las observaciones del renglón.
- Ningún objeto PSQL depende de los 4 SPs (`RDB$DEPENDENCIES`). El charset por defecto de la base es
  `ISO8859_1`, el mismo que usan los parámetros actuales.

## Goals / Non-Goals

**Goals:**
- Un script `CREATE OR ALTER` por SP, con la firma completa y el resto del cuerpo idéntico al actual,
  para que el diff contra el respaldo muestre solo lo agregado.
- Que ningún llamador actual tenga que cambiar.

**Non-Goals:**
- Cambiar los eventos del formulario o la grilla (otras tareas).
- Corregir el doble `INTO :OBSERVACIONES` de `PROC_GET_ORDENES_MEDICAS` o el
  `COD_SANATORIO = _orden` de teleconsulta: comportamiento existente, fuera de alcance.
- Linkear los webservices en `dependencias/dependencias.json`.

## Decisions

- **Parámetros nuevos al final de la firma, sin `DEFAULT`.** El webservice siempre pasa todos los
  `@` (en NULL si faltan), así que no hacen falta defaults en el SP. Ponerlos al final mantiene la
  posición de los existentes.
- **`CONFIDENCIAL` se graba con `COALESCE(:CONFIDENCIAL, 0)` y se lee con
  `COALESCE(CONFIDENCIAL, 0)`.** La columna es `T_BOOLEAN` y admite NULL. Así la orden queda siempre
  en 0 o 1 aunque el llamador no lo mande. Así lo pedía también el design de
  `ordenmedica-nuevos-campos-bd`. El parámetro de entrada se declara `SMALLINT`, no `T_BOOLEAN`: un
  valor fuera de rango lo rechaza igual el `CHECK` de la columna al insertar.
- **`COD_ARTICULO` no se fuerza a NULL** (decisión del desarrollador). `abm/teleconsulta` lo envía
  (valor de `slTipoExamen`) y forzarlo le haría perder el dato. El ABM no lo envía, así que el
  criterio "renglones del ABM con `COD_ARTICULO` en NULL" se cumple sin tocar esa lógica.
- **Lectura de renglones sobre `PROC_GET_ORDENES_MEDICAS`, no un SP nuevo** (decisión del
  desarrollador). Alternativa descartada: crear `PROC_GET_DET_ORDEN_MEDICA` sin joins, de uso
  exclusivo de `getDetOrdenesMed`. Las salidas nuevas (`COD_PRACTICA`, `COD_DIAGNOSTICO`, `CANTIDAD`)
  van al final, después de `FIRMA_MEDICO`. `EXAMEN` y `DIAGNOSTICO` pasan a `VARCHAR(200)`.
- **`getDetOrdenesMed` devuelve `EXAMEN` y también `EXAMEN AS PRACTICA`.** La grilla actual sigue
  andando con `EXAMEN`, y la tarea del detalle puede usar `PRACTICA`. `OBSERVACIONES` se agrega al
  `SELECT`: por el doble `INTO` ya trae las del renglón.
- **4 scripts separados** (uno por SP) en vez de uno solo. Cada uno tiene su respaldo, y si uno falla
  se sabe exactamente qué quedó aplicado.

## Risks / Trade-offs

- [Los INNER JOIN de `PROC_GET_ORDENES_MEDICAS` con `TIPOS_ORDENES_MEDICAS` (por
  `COD_TIPO_ORDEN_MEDICA`), `PROVEEDORES PRO` (por `COD_PROVEEDOR`) y `USUARIOS` (por `COD_USUARIO`)
  no cambian] → Si el ABM nuevo graba una cabecera sin alguno de esos datos (por ejemplo, el médico
  solo por `COD_MATRICULA_MEDICO`, sin `COD_PROVEEDOR`), sus renglones no aparecen en
  `GRILLADETALLES`. Riesgo aceptado por el desarrollador. Las tareas de cabecera tienen que seguir
  enviando `COD_TIPO_ORDEN_MEDICA`, `COD_PROVEEDOR` y `COD_USUARIO`, o reabrir esta decisión.
- [Ampliar `EXAMEN`/`DIAGNOSTICO` cambia el tipo de una salida usada por 3 formularios y 3 reportes]
  → Es una ampliación: ningún valor actual cambia. Los reportes `SR_OrdenEstudio`,
  `Solicitud de Examenes` y `solicitudExamenes` podrían recortar visualmente textos largos. Se
  verifica abriendo uno de ellos (task de verificación).
- [`CREATE OR ALTER` reemplaza el cuerpo completo] → El script copia el cuerpo actual tal cual y se
  compara contra el respaldo de `rollback/` antes de pedir el ok.
- [Los webservices quedan apuntando a SPs con más parámetros: si se aplica el SQL del webservice
  antes que el SP, falla] → Orden fijo: primero los scripts de BD y después `modificar_webservice`.

## Migration Plan

1. Extraer el estado actual de los 4 SPs a `rollback/`.
2. `jkmate-apply` muestra los 4 scripts con sus respaldos y espera el ok. Después los aplica con
   `firebird-escritura` o los corre el desarrollador.
3. `modificar_webservice` sobre `setInsertaOrdenMed`, `setInsertaDetOrMed` y `getDetOrdenesMed`.
4. Verificar con `firebird-lectura` y con el formulario.

Rollback: volver a correr los `CREATE OR ALTER` de `rollback/` y restaurar el SQL anterior de los 3
webservices (está en el Context de este documento). Si el webservice ya pasa los `@` nuevos y el SP
vuelve a la firma vieja, el webservice falla: hay que revertir los dos juntos.

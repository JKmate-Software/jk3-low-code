# Ticket #74905 / Tarea D-6396 — Estado al 2026-10-30 y cómo seguir

Change: `openspec/changes/rg-articulos-bienes-uso-comprobantes-compra/` (en implementación con
`jkmate-apply`). Formulario: `JK3-ADA/Forms/1111111731-articulos/` (`abm/articulos`).

Para retomar: `/jkmate-apply rg-articulos-bienes-uso-comprobantes-compra` y seguir desde "Próxima
sesión" de este documento.

## Qué cambió respecto de la propuesta original

- Decisión de Andrés Pelaez (2026-10-30): `CONCEPTOS_COMPRAS_BIENES_USO` no se toca. La factura de
  compra y la garantía van en el bien (`BIENES_USO.COD_COMPROBANTE_PROVEEDOR`, columna nueva
  `BIENES_USO.GARANTIA_HASTA`) y los otros comprobantes de la compra (flete, instalación...) en la tabla
  nueva `BIENES_USO_COMP_ASOCIADOS` (no `DET_COMPROBANTES_PROV_ASOCIADOS`: ya existe
  `DET_COMPROBANTES_PROV_ASOC` con otro uso). Pendiente avisarle a Andrés ambas adaptaciones.
- En implementación: los browsers JK3 no muestran campos de filtro, así que los buscadores filtran por
  un único texto (número o proveedor) tomado de un INPUT SEARCH (`PROC_LIST_FACT_COMPRA(P_FILTRO,
  P_CON_LINEAS)`).
- Por la prueba del 2026-10-30: la grilla se valida antes de grabar el artículo
  (`PROC_INS_COMP_ASOC_BIEN_USO(..., P_SOLO_VALIDAR)` desde `verificarCampos`); si es inválida, no se
  guarda nada y el formulario sigue en edición.

## Avance: 26 de 33 tasks

Hechas: base de datos (1.1–1.10), webservices y browsers (2.1–2.4), estructura (3.1–3.5), eventos
(4.1–4.6) y smoke de Playwright (7.1, pasó).

Objetos en DESARROLLO (todo aplicado y registrado en `db-scripts/articulos/aplicados/20261030-*.sql`,
respaldos en `db-scripts/articulos/rollback/20261030-*-rollback.sql`):

| Tipo | Objeto |
|---|---|
| Columna | `BIENES_USO.GARANTIA_HASTA` |
| Tabla | `BIENES_USO_COMP_ASOCIADOS` (+ `GEN_BIENES_USO_COMP_ASOC`, `CRE_BIENES_USO_COMP_ASOC`) |
| SP modificados | `PROC_GET_BIEN_USO` (salida `GARANTIA_HASTA`), `PROC_GRABAR_BIENES_DE_USO_WEB` (parámetro `GARANTIA_HASTA`, COALESCE en columnas no manejadas) |
| SP nuevos | `PROC_LIST_FACT_COMPRA`, `PROC_LIST_COMP_ASOC_BIEN_USO`, `PROC_INS_COMP_ASOC_BIEN_USO` |
| Webservices | `grabarBienesUsoWeb` (34 parámetros), `PROC_LIST_COMP_ASOC_BIEN_USO`, `PROC_INS_COMP_ASOC_BIEN_USO` (3 parámetros) |
| Browsers | `BROW_PROC_LIST_FACT_COMPRA` (11174117), `BROW_PROC_LIST_FACT_COMPRA_LIN` (11174118) |
| Controles | `garantia_hasta` (1117412470), `buscar_comp_asociado` (1117412471), `btnQuitarComprobante` (1117412472), `grillaComprobantesAsociados` (1117412473) |
| Eventos | `FORM_SCRIPTS`, `FORM_ONAFTERINSERTRECORD`, `FORM_ONAFTERUPDATERECORD`, `FORM_ONAFTERNEWRECORD`; `ClickBuscar`/`ClickLimpiar` de `nro_comp_compra`, `ClickBuscar` de `buscar_comp_asociado`, `click` de `btnQuitarComprobante` |

## Pruebas hechas con `E.S001` ("DESCENSOR-IMPORT")

- Prueba 1: factura de compra (g-0001-00000002), garantía 31/12/2027, dos comprobantes asociados
  (completo y línea), edición de monto y observaciones en la grilla, aviso de fila repetida. Grabó bien
  y se conservaron la póliza de prueba y el empleado responsable.
- Prueba 2: reabrir y ver la grilla; el guardado se frena (sin grabar nada) con completo + línea del
  mismo comprobante y con monto 0; quitar filas. Quedó una sola fila.
- Corregido en el camino: columnas editables con `LONGITUD` 0 generaban `maxlength="0"` (no dejaba
  escribir) y anchos de "Monto asociado" y "Observaciones".

## Estado de datos de prueba en DESARROLLO

| Dónde | Valor actual | Original |
|---|---|---|
| `BIENES_USO` `E.S001`: `POLIZA` / `TIPO_POLIZA` / `FACTURA` | `POL-PRUEBA-6396` / `TODO RIESGO` / `FC-PRUEBA-6396` | NULL (limpieza al pie de `db-scripts/articulos/datos-prueba/poliza-bien-uso.sql`) |
| `BIENES_USO` `E.S001`: `COD_COMPROBANTE_PROVEEDOR` / `GARANTIA_HASTA` | 129245 / 2027-12-31 | NULL / NULL |
| `BIENES_USO_COMP_ASOCIADOS` `E.S001` | 1 fila: D-0001-00000001 completo (129244), monto 30.000 | sin filas |

La prueba 3 (abajo) estaba indicada pero **no se ejecutó**: si se hizo algo de ella después del
2026-10-30, consultar la base antes de seguir.

## Próxima sesión

### Prueba 3: modificación y bien compartido (tasks 5.1, 5.2, 5.3)

A. `E.S001` (Editar):
1. Cambiar **Marca** a `PRUEBA 6396` sin tocar la grilla.
2. Elegir una opción en **Tipo de comprobante** (`sel_tipo_comprobante`) y anotarla.
3. **Limpiar** "Nro Comp Compra" (X del buscador) y borrar **Garantía hasta**.
4. Guardar.

Verificar en la base: `COD_COMPROBANTE_PROVEEDOR` y `GARANTIA_HASTA` en NULL, `COD_TIPO_COMPROBANTE_DEP`
con lo elegido, la póliza de prueba conservada y la fila de D-0001 igual.

B. `E.S002` ("FLETE", Editar): asociar "Comprobante completo" de D-0001-00000001 con monto 30500 y
guardar. No debe haber aviso; verificar que D-0001 queda en los dos bienes, cada uno con su monto.

### Prueba 4: altas (tasks 5.1 y 5.4)

- Alta de un bien de uso nuevo con factura de compra, garantía y un comprobante asociado (verifica el
  grabado cuando la fila de `BIENES_USO` todavía no existe).
- Alta de un artículo `Bienes de cambio` y de uno `Servicios`: sin cambios de comportamiento y sin los
  controles nuevos visibles.

### Después de las pruebas

1. Limpieza de datos de prueba: póliza de `E.S001` (UPDATE comentado en `poliza-bien-uso.sql`),
   factura/garantía/marca/tipo de comprobante de `E.S001`, comprobantes asociados de `E.S001` y
   `E.S002`, y los artículos dados de alta en la prueba 4 (o anotar en `tasks.md` qué quedó).
2. 7.2: Claude in Chrome (opcional; las pruebas manuales ya cubren casi todo) y 7.3: revisión visual.
3. 6.1: chequeo previo en la base de Inmobiliaria de Cortes antes de desplegar.
4. Pendientes fuera de tasks:
   - Avisarle a Andrés Pelaez las adaptaciones (columna en `BIENES_USO`, nombre de la tabla nueva,
     filtro por texto) y los supuestos: sin garantía por comprobante asociado, solo comprobantes tipo
     `Factura`, no mezclar completo + línea del mismo comprobante en un bien.
   - Actualizar `docs/explorations/74905-articulos-nro-comp-compra-validacion.md`, que describe la
     solución anterior.
   - Decidir si se agrega a `docs/convenciones/preferencias-formularios.md` la regla de `LONGITUD` en
     columnas editables de grilla.
   - Reflejar el cambio de alcance en la tarea #6396 (quedó ofrecido, sin respuesta).
   - Nada de este change está commiteado.
5. Archivar con `jkmate-archive`.

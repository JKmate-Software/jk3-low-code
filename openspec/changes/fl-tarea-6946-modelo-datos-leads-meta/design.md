# Design

## Context

Ver `proposal.md` (Why). Estado verificado en DESARROLLO (Firebird 3.0.14):

- `PROSPECTOS` (306.737 filas) tiene `COD_FUENTE_LEAD`, `COD_OPORTUNIDAD_COMERCIAL`,
  `COD_ESTADO_OPORTUNIDAD` y `COD_ESTAPA_OPORTUNIDAD`, todas `INTEGER`, sin FK y 100% `NULL`.
  `COD_ESTAPA_OPORTUNIDAD` solo aparecia como columna: ningun procedure, trigger ni vista la nombraba.
  Al 2026-11-26 esa columna ya se llama `COD_ETAPA_OPORTUNIDAD` (renombrada a mano).
- `META_WEBHOOK_LOG` (0 filas): `ID BIGINT` identity, `FECHA TIMESTAMP DEFAULT CURRENT_TIMESTAMP`,
  `FIRMA VARCHAR(100)`, `PAYLOAD BLOB SUB_TYPE TEXT`. Solo la escribe `PROC_META_VERIFICAR`.
- `CAMPANIA`, `CAMPANIA_PREGUNTAS`, `DATOS_CAMPANIAS` (campanias de cobranza) y `MFUENTE` (retenciones) no
  tienen que ver con campanias ni fuentes de Meta: no se reutilizan.
- Patron de tablas con clave del repo: `CREATE SEQUENCE GEN_<TABLA>`, trigger `CRE_<TABLA>` BEFORE INSERT
  que asigna `GEN_ID` y llama a `CONTROLAR_GENERADOR` (ejemplo aplicado:
  `db-scripts/articulos/aplicados/20261030-BIENES_USO_COMP_ASOCIADOS.sql`).

## Goals / Non-Goals

**Goals:**
- Dejar el modelo de datos listo para que una integracion posterior escriba los leads de Meta.
- Que estado, etapa, fuente y oportunidad de `PROSPECTOS` queden validados por FK.

**Non-Goals:**
- Leer el payload, llamar a la Graph API de Meta o dar de alta prospectos.
- Pantallas, y datos historicos.

## Decisions

1. **Estado, etapa, fuente y oportunidad con catalogo y FK, reutilizando las columnas existentes.**
   Alternativa: columnas de texto nuevas. Se descarta porque ya existen las columnas `COD_*` pensadas
   para esto y estan vacias: no hay datos que migrar.
2. **El renombre `COD_ESTAPA_OPORTUNIDAD` -> `COD_ETAPA_OPORTUNIDAD` ya esta hecho** (a mano en DESARROLLO,
   verificado el 2026-11-26), asi que el script 02 solo agrega las FK sobre el nombre correcto. Alternativa
   descartada: reincluir el `ALTER COLUMN ... TO ...` en el script; fallaria porque la columna vieja ya
   no existe y, como el apply para en el primer error, no se crearian ni las FK. En otras bases (cliente)
   el renombre no esta hecho: habria que repetirlo a mano antes de las FK.
3. **`OPORTUNIDADES_COMERCIALES` queda como catalogo minimo** (`COD_OPORTUNIDAD_COMERCIAL`,
   `DESCRIPCION`, `ACTIVO`), porque el pedido fue incluirla y no hay definicion de su estructura. Si
   despues necesita mas campos (monto, fechas, responsable) se amplia en otro change; la FK ya queda.
4. **La fuente vive en `PROSPECTOS_META.COD_FUENTE_LEAD` por lead** y `PROSPECTOS.COD_FUENTE_LEAD` queda
   como fuente principal del prospecto. Un prospecto puede generar leads por mas de una via, asi que la
   fuente de cada lead no puede depender solo de la del prospecto. Se carga en ambos lugares: esa
   duplicacion es intencional.
5. **`PROSPECTOS_META` es 1 a N contra `PROSPECTOS`** (sin unicidad sobre `COD_PROSPECTO`), con
   respuestas en `PROSPECTOS_META_RESPUESTAS` con `ON DELETE CASCADE`. Alternativa descartada:
   preguntas y respuestas en un `BLOB` JSON; no se puede filtrar ni reportar.
6. **`META_WEBHOOK_LOG.ESTADO` es texto con `CHECK`** (`RECIBIDO`, `PROCESADO`, `ERROR`), `DEFAULT 'RECIBIDO'`,
   sin catalogo: son tres valores de flujo interno. `FECHA_RECIBIDO` no se crea porque `FECHA` ya es
   `DEFAULT CURRENT_TIMESTAMP` y duplicarla dejaria dos fechas que decir. `COD_EVENTO` y `PAGE_ID` son
   `VARCHAR` (identificadores de Meta, no enteros). `COD_EVENTO` se toma como el identificador del evento
   que informa Meta; si la integracion decide otro, solo cambia lo que se guarda, no la estructura.
7. **Indices** sobre `PROSPECTOS_META (CAMPANIA_ID)`, `(FORM_ID)` y `(COD_PROSPECTO)`, y sobre
   `META_WEBHOOK_LOG (PAGE_ID)`, `(COD_EVENTO)` y `(ESTADO)`, por los filtros esperables (por campania,
   por pagina, pendientes de procesar).
8. **Los scripts van en `db-scripts/prospectos/pendientes/`**, uno por concern y en este orden:
   catalogos, `PROSPECTOS` (solo FK), tablas de Meta y `META_WEBHOOK_LOG`.

## Risks / Trade-offs

- [El renombre ya hecho rompio algo que no se ve desde la base (JS de eventos, SQL de browsers o reportes)] ->
  La task 2.1 busca `ESTAPA` en los `.js` montados y en la BD antes de aplicar; si aparece, se ajusta
  en este change. Con `NULL` en todas las filas, un consumidor roto no pierde datos, pero si falla.
- [`ALTER TABLE` sobre `PROSPECTOS` con 306 mil filas toma lock] -> Se aplica en DESARROLLO fuera de
  horario de uso; las FK son de catalogo y no reescriben datos.
- [Respuestas o campanias con caracteres fuera de ISO8859_1 (emojis) fallan al guardar] -> Las columnas de
  texto usan `CHARACTER SET ISO8859_1` como el resto de la base; la integracion futura debe limpiar el
  texto antes de insertar. Queda como advertencia, no se resuelve en este change.
- [`ESTADO = 'RECIBIDO'` en las filas de verificacion de `PROC_META_VERIFICAR`] -> Se distinguen por
  `FIRMA = 'VERIFICACION'`; no se tocan.
- [Catalogos sembrados con valores propuestos por el desarrollador] -> Los valores de estado y etapa son
  una propuesta de trabajo, sin validacion de negocio; se revisan con el cliente antes de usarlos.
- [Aplicacion parcial: el apply para en el primer error y no hay rollback automatico] -> Los scripts son
  cortos y estan ordenados para que un corte deje la base consistente (catalogos antes que FK).

## Open Questions

- Que significa exactamente `cod_evento` para quien arme la integracion (ID del evento de Meta, tipo de
  evento). No cambia el modelo de datos.

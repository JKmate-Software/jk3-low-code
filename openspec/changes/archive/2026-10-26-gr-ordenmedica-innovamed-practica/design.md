## Context

Ver proposal.md (Why). Los dos procedures existen con un cuerpo fijo de ejemplo. Su firma (76 salidas
en la cabecera, 8 en el detalle) es la que espera la integración externa, que no está en JK3
(`JKMT_DONDE_SE_USA` no encuentra consumidores). La referencia, `PROC_GET_RECETA_INNOVAMED`, tiene
errores conocidos que no se copian (ver tarea #6466).

## Goals / Non-Goals

**Goals:**
- Reemplazar el cuerpo de los dos procedures sin tocar su firma.
- Que nunca fallen por truncamiento ni por "multiple rows" con datos reales.

**Non-Goals:**
- Corregir los procedures de receta.
- Agregar el contrato `RESULTADO`/`MENSAJE_ERROR`: cambiaría la firma que espera la integración.

## Decisions

- **`FOR SELECT` sobre la orden en la cabecera**: un `SELECT` singleton + `SUSPEND` devuelve una fila
  vacía si la orden no existe. Con `FOR SELECT ... DO BEGIN ... SUSPEND; END` sobre
  `ORDENES_MEDICAS` (PK) devuelve 0 filas si no existe, y 1 si existe.
- **Domicilios en sentencias aparte** con `DOMICILIO_COMPLETO_TODOS_PARAM`, una por domicilio
  (paciente, médico, sanatorio) y solo si el `COD_DOMICILIO` no es NULL. Cada campo se asigna una
  sola vez, para no repetir el error de `DOMICILIO_CALLE` pisado de receta.
- **Cobertura**:
  - el código del financiador y el plan se leen de `ENTIDADES` y `PLANES_OBRAS_SOCIALES` con
    `LEFT JOIN` desde la orden, no desde `CLIENTES_OBRAS_SOCIALES`. Así una relación repetida no
    duplica filas;
  - `COBERTURA_NUMERO` sale de `ORDENES_MEDICAS.NRO_AFILIADO`, que ya guarda el ABM;
  - `ENTIDADES` se une por `COD_ENTIDAD = COD_OBRA_SOCIAL`, igual que en receta.
  - Alternativa descartada: `INNER JOIN` a `CLIENTES_OBRAS_SOCIALES` como en receta (falla con
    filas repetidas y oculta la cobertura si no hay relación).
- **`COBERTURA_PLAN_ID` es INTEGER y `PLANES_OBRAS_SOCIALES.CODIGO` es VARCHAR**: se convierte solo
  si el código es numérico (`SIMILAR TO '[0-9]+'`); si no, queda NULL. Así no hay error de conversión.
- **Recorte explícito** (`LEFT(...)`, `SUBSTRING ... FOR n` sobre BLOB) donde la columna es más larga
  que la salida: `CUIT` -> 13, `TIPOS_MATRICULAS_MEDICOS.CODIGO` -> 2, `MATRICULA` -> 20,
  `RAZON_SOCIAL` -> 40 en `SELLO_LINEA1`, `ENTIDADES.CODIGO` -> 9, `NRO_AFILIADO` -> 40,
  `CODIGO_POSTAL` -> 8, `CODIGOS_CIES_10.CODIGO` -> 10. `OBSERVACIONES` (BLOB) pasa a
  `VARCHAR(1000)` en la cabecera y `VARCHAR(200)` en el detalle.
- **`PAC_DOM_PISO` / `PAC_DOM_DPTO` / `LUG_DOM_PISO` / `LUG_DOM_DPTO` en NULL**: el domicilio solo
  tiene `PISO_DEPARTAMENTO` junto (VARCHAR(20)) y no se puede separar con seguridad. Va completo en
  `*_DOM_OBSERVACION` junto con `OBSERVACIONES` del domicilio.
- **`MEDICO_SEXO = 'O'`**: `PROVEEDORES` no tiene columna de sexo, así que se mantiene el valor de
  receta.
- **Paises**: `PACIENTE_PAIS`, `PAC_DOM_PAIS`, `MEDICO_PAIS` y `LUG_DOM_PAIS` usan `PAIS_CODIGO` del
  domicilio, con `'AR'` si no viene.
- **`PAC_DOM_MUNICIPIO` / `LUG_DOM_MUNICIPIO`** = localidad (no hay municipio en el modelo; el ejemplo
  de Innovamed repite la localidad).
- **Detalle**: `FOR SELECT` sobre `DET_ORDENES_MEDICAS` con `COD_PRACTICA IS NOT NULL`,
  `LEFT JOIN CODIGOS_CIES_10` por `COD_DIAGNOSTICO = COD_CODIGO_CIE` (es lo que graba
  `PROC_SET_INNOVAME_TO_DIAG`), `ORDER BY ORDEN`.

## Risks / Trade-offs

- [La integración recibía siempre el ejemplo y ahora recibe datos reales, posiblemente incompletos (sin
  matrícula, sin domicilio)] -> Probar con una orden real completa y con una incompleta antes de
  usarlo en producción; Innovamed devuelve el error de validación correspondiente.
- [`CLIENTE_APP_ID` fijo en 498 sirve para una sola instalación] -> Decisión del desarrollador; si otro
  cliente usa Innovamed, pasará a configuración en otro change.
- [Detalle vacío si la orden solo tiene renglones viejos] -> Es lo esperado (Innovamed exige un id de
  práctica). La integración debe tratar 0 renglones como "nada para prescribir".

## Migration Plan

1. Extraer el fuente actual de los dos procedures a `db-scripts/ordenmedica/rollback/`.
2. Aplicar los dos scripts de `pendientes/` (vía `jkmate-apply`, con confirmación).
3. Rollback: ejecutar los scripts de `rollback/`. Recrean el ejemplo fijo con la misma firma.

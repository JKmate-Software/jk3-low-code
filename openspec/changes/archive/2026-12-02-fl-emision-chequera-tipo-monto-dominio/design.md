# Design

## Context

Ver `proposal.md` (Why). Estado relevado el 2026-12-02:

- `DOMINIOS` tiene `DOMINIO = 'TIPO_MONTO'` con `CADENA` `Importe` y `Porcentaje` (DESARROLLO: `COD_DOMINIO` 31392/31393; Zunda: 32653/32654).
- `PROC_GET_DOMINIO(NOMBRE_DOMINIO)` devuelve `COD_DOMINIO, DOMINIO, CADENA, VALOR, DESCRIPCION`, ordenado por `VALOR, CADENA`, y tolera el prefijo `T_` (prueba con y sin él). Existe igual en DESARROLLO y Zunda.
- En DESARROLLO hay varias columnas de grilla con `DATASET = SELECT * FROM PROC_GET_DOMINIO('TIPO_MONTO')` y clave/descripción `CADENA` (en `DET_PROCESOS_SIST_CONTROLES`). Las únicas que usan `PROC_GET_TIPOS_MONTO` son `TIPO_MONTO_PUNITORIO` y `TIPO_MONTO_DESCUENTO` de `grillaVencimientos`. El SP no tiene dependencias en `RDB$DEPENDENCIES` ni webservice.
- La migración del change anterior no se subió: sus 7 filas (53-59) están adoptadas a `fl-emision-chequera-vencimientos-datagrid`, sin `COD_MIGRACION`.

## Goals / Non-Goals

**Goals:**
- Que las opciones y la validación de tipo de monto salgan del dominio `TIPO_MONTO`.
- Que `PROC_GET_TIPOS_MONTO` no llegue a ningún cliente.

**Non-Goals:**
- Cambiar el default `Importe` de las filas nuevas ni el del SP para tipo vacío: es el `DEFAULT` del dominio Firebird `T_TIPO_MONTO` de `SEMI_FILTRO_COMPROBANTES_VENC`.
- Tocar otros formularios que usan `TIPO_MONTO`.

## Decisions

### D1. Dataset de las columnas: `SELECT * FROM PROC_GET_DOMINIO('TIPO_MONTO')`
Mismo texto, clave y descripción (`CADENA`) que las otras columnas de `TIPO_MONTO` en DESARROLLO, con `CAMPO_FILTRO = "A"` como estaba. Se mandan los 4 campos juntos en `modificar_columna_grilla` (si no, quedan en NULL). El valor de una fila (`CADENA;CADENA`) no cambia: `"Importe;Importe"` sigue siendo válido.
- Alternativa descartada: mantener `PROC_GET_TIPOS_MONTO` leyendo de `DOMINIOS`. Sería un SP de más para algo que `PROC_GET_DOMINIO` ya resuelve.

### D2. `DROP` de `PROC_GET_TIPOS_MONTO`, después de cambiar las columnas
Si se borra antes, el combo falla al abrir el formulario. Orden: columnas (task 3.1), compilar, `DROP` (task 2.1 se aplica después de 3.1). Se deja el `CREATE` en `rollback/`.

### D3. Validación de tipos con `EXISTS` sobre `PROC_GET_DOMINIO('TIPO_MONTO')`
Reemplaza `NOT IN ('Importe', 'Porcentaje')`. El mensaje queda "tiene un tipo de monto inválido." (sin enumerar valores, porque dependen del dominio). Tipo vacío sigue tomando `'Importe'`, el default del dominio Firebird.

### D4. Migración posterior al script 79
Previsto originalmente como migración conjunta con el change anterior. Al archivar se encontró que las filas 53-59 ya se habían subido como script 79 (migración local 6, 2026-12-02 13:29), con el `CREATE` de `PROC_GET_TIPOS_MONTO` y la validación fija de `PROC_INS_SEMI_FILTRO_COMP_VENC`. Este change sube aparte como script 80 (filas 61 `ALTER` y 62 `DROP`), que corrige ambos objetos sobre el 79: los clientes aplican 79 y después 80.

## Risks / Trade-offs

- [Al subir, la limpieza de ClienteFlutterMigraciones podría dejar un `DROP` de un objeto que el cliente nunca tuvo] -> revisar en la previsualización que `PROC_GET_TIPOS_MONTO` no aparezca; si aparece, se resuelve en ClienteFlutterMigraciones antes de subir.
- [La copia local de Zunda queda con la versión vieja] -> la corrige el desarrollador a mano si la va a seguir usando.

## Migration Plan

1. Rollbacks en `rollback/` (ya armados desde los scripts aplicados; verificar contra la BD).
2. Cambiar las dos columnas, compilar y verificar.
3. Aplicar en DESARROLLO `02-proc-ins-semi-filtro-comp-venc.sql` y después `01-drop-proc-get-tipos-monto.sql`, con el ok del desarrollador en `jkmate-apply`.
4. Probar el formulario y archivar; subir la migración conjunta.
Rollback: `rollback/02-...` y `rollback/01-...` (recrea el SP), y volver el `DATASET` de las columnas.

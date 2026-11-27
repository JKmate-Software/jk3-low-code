# Proposal

## Why

Hasta alrededor del 2026-12-01 hay una excepción: se trabaja directo en tepic-prod sobre las SPs de
DIOT, ISR (`PROC_CONSULTA_ISR_TEPIC`, que reemplaza a `PROC_COBROS_ACT`) y Recupero de IVA. Esos
trabajos dejaron en prod respaldos, tablas de cruce y SPs descartables, que hoy no tienen un lugar
único donde quedar registrados para borrarse. Este change es ese lugar: junta la lista y la limpieza
final, para no tener que buscar los objetos por nombre en la base una vez terminada la excepción.

## What Changes

- [objetos-a-borrar.md](objetos-a-borrar.md) lista los objetos a borrar en tepic-prod:
  - **confirmados:** cada uno con su origen, la condición para borrarlo y la sentencia;
  - **candidatos por confirmar:** inventario del 2026-11-26.
- **Cómo se carga la lista:** cada change que deje un objeto descartable en prod lo anota acá, en vez
  de llevar su propia task de limpieza.
- **Primera carga:** tasks 0.2 y 0.3 de `apt-tarea-6957-ajuste-asientos-nc-dobles`, que esperan el
  timbrado de las NC y después borran el respaldo `TMP_NCD_ALI_3DEC_BKP`.
- **Cuándo se borra:** al terminar la excepción, cada objeto se borra con su condición cumplida, sus
  dependencias revisadas y el ok explícito del desarrollador.

## Capabilities

### New Capabilities

Ninguna. Es limpieza de objetos descartables y no cambia el comportamiento del sistema
(`skip_specs: true`).

### Modified Capabilities

Ninguna.

## Impact

- **BD tepic-prod:** `DROP` de los objetos confirmados, solo con el ok puntual del desarrollador
  (excepción de trabajo en prod). Mientras tanto no se toca nada.
- **DESARROLLO:** ninguno. Los objetos descartables no se crearon ahí.
- **Formularios y dependencias JK3:** ninguno.
- **Fuera de alcance:**
  - los objetos `TMP_*` viejos o ajenos a la excepción;
  - las tablas productivas `ISR_AJUSTES` / `ISR_ABONOS_MIG`;
  - la subida al repositorio de migraciones de lo que sí queda en prod.

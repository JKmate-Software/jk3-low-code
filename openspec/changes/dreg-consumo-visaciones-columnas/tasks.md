# Tasks

## 1. Verificar origen de datos

- [x] 1.1 Con `extract_ddl` de `jk3-DESARROLLO`, confirmar que `PROC_GET_ART_VISACIONES` y `PROC_GET_ART_VISACIONES_SIMPLE` devuelven `CODIGO`, `COD_ATENCION` y `TIPO_ATENCION`; verificarlo en el DDL extraído.

## 2. Mostrar las columnas

- [x] 2.1 Con `modificar_columna_grilla` sobre `GRILLA_TAZA_USO` (100801122), poner `OCULTA = 0` en Expediente (68893), Cód. Atención (68895) y Tipo Atención (68896); verificar en `form.json` tras compilar que las tres tienen `OCULTA` "0".
- [ ] 2.2 Compilar con `compilar_y_previsualizar` (`exitoso: true`) y probar en la vista previa: ingresar a la pestaña, listar el consumo y comprobar que las tres columnas siguen visibles, con precompilador AMSA y con otro proyecto.

## Workflow follow-up

- Confirmar con el cliente que "pestañas" eran estas columnas y no el panel de filtros.
- Archivar con `jkmate-archive` tras la validación del cliente.

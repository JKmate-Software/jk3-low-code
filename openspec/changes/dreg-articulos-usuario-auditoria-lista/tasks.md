# Tasks

## 1. Enviar el usuario en alta y baja

- [ ] 1.1 Con `consultar_parametros_webservice`, confirmar que los WS 10001467 y 10001469 tienen `COD_USUARIO` como parámetro activo; verificarlo en la salida de la tool.
- [ ] 1.2 En `FORM_SCRIPTS` de `1111111731`, agregar `COD_USUARIO: _usuario.COD_USUARIO` en las llamadas a `insertArtEnListaPrecio` y `quitarArtListaPrecio` dentro de `GuardarListadePrecioArticulos()`; escribir el código completo y releerlo en frío contra el original.
- [ ] 1.3 Compilar con `compilar_y_previsualizar` (`exitoso: true`) y probar en la vista previa: incorporar el artículo a una lista, y quitarlo; verificar con un `SELECT` sobre `AUDITORIA_DET_LISTA_PRECIO` (por `firebird-desarrollo`) que las dos filas nuevas tienen `COD_USUARIO` no nulo.

## Workflow follow-up

- Aplicar el mismo cambio en la base de PROMED según su circuito de despliegue.
- Archivar con `jkmate-archive` tras la validación del cliente.

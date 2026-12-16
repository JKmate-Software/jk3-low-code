# Proposal

## Why

En `abm/balance_prueba_tercero_contabilidad` (alias de `abm/mayor_contabilidad`), `btnExportar` trae todas las
filas al navegador con una llamada síncrona y arma el Excel ahí con `XLSX`. Mientras dura, la pantalla queda
congelada y sin ningún aviso. El backend ya tiene una API que genera el Excel en el servidor
(`WebapiJKMT.exportar` → `Export/GenerarExcel`), y otros dos alias del mismo formulario ya la usan.

## What Changes

- Con `FORM_ALIAS_HIDDEN` = `balance_prueba_tercero_contabilidad`, `btnExportar` genera el Excel con
  `WebapiJKMT.exportar('LIST_BALANCE_PRUEBA_3RO_CONTAB', ...)`, con los mismos filtros que hoy.
- Se muestra la pantalla de cargando existente (`#spinner`) hasta que la exportación termina, bien o con error.
- Todo error se informa con `BSAlert`, incluido el caso de un servidor que todavía no tiene la API.
- Cambia el archivo descargado: lo arma el servidor, con una hoja `Datos`, una hoja `Resumen` (totales y
  parámetros usados) y fecha y hora en el nombre. `COD_CUENTA`, que hoy se quita, queda como columna oculta.

Fuera de alcance: los demás alias y el Libro Mayor, que siguen exportando como hoy; `btnListar`; el SP
`LIST_BALANCE_PRUEBA_3RO_CONTAB`; y publicar la API en DESARROLLO.

## Capabilities

### New Capabilities

- `mayor_contabilidad/exportacion-balance-prueba-tercero`: exportación a Excel del Balance de Prueba por Tercero
  (contabilidad), generada en el servidor, con indicador de carga y aviso de errores.

### Modified Capabilities

Ninguna. `mayor_contabilidad/filtros-opcionales-listados-contables` no cambia: los parámetros se siguen armando
con `llenarParametros()`.

## Impact

- **Formulario**: `JK3-ADA/Forms/100841194-mayor_contabilidad/eventos/100841194-FORM_SCRIPTS.js`
  (`generateAsExcel()` y una función nueva). `abm/balance_prueba_tercero_contabilidad` (111741622) es solo un
  alias (`FORM_ALIAS=balance_prueba_tercero_contabilidad`) y no se modifica.
- **Tools MCP de estructura**: ninguna. No se crean controles ni eventos: `btnExportar` (100842740) y `#spinner`
  (100842818) ya existen. Solo `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema ni scripts.
- **Dependencias nuevas**: ninguna. El webservice `LIST_BALANCE_PRUEBA_3RO_CONTAB` (111741673) ya lo usa el
  formulario y no se modifica.
- **API**: requiere en el servidor `WebapiJKMT.exportar` publicado y `Export/GenerarExcel` con la carpeta `temp`
  en `FilesConfig.FolderAttachments`. DESARROLLO no la tiene, así que ahí este Excel deja de descargarse.
- **Bloqueo para implementar**: al 2026-12-16 el formulario está tomado en la central por
  `RGOMEZ-FUTURONUEVO-OFICJK` desde el 2026-10-06.

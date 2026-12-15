## 1. Control PASSWORD de abm/loginclientes

- [x] 1.1 Con `modificar_control` sobre el control `PASSWORD` (`COD_PROCESO_SISTEMA_CONTROL` 100477) de
  `1004711259-loginclientes`, cambiar `LONGITUD` de 6 a 20 y `PLACEHOLDER` de "Contraseña (6
  caracteres)" a "Contraseña (6 a 20 caracteres)", sin tocar `TITULO`, `RESPONSIVE`, `ORDEN` ni
  `REQUERIDO`; verificar que la tool responda OK.
- [x] 1.2 Llamar `compilar_y_previsualizar` y esperar `exitoso: true`; luego releer en frío
  `form.json` (control 100477: `LONGITUD` 20, `PLACEHOLDER` nuevo, resto igual) y `form.html` (buscar
  `id="PASSWORD"`: `maxlength="20"` y `placeholder="Contraseña (6 a 20 caracteres)"`).

## 2. Testing

- [x] 2.1 ~~Testing automatizado (Playwright): `loginclientes` ya está en `playwright/formularios.json`,
  así que lo cubre el smoke genérico; correr `npm test -- -g "loginclientes"` y verificar que pase.~~
  **Anulada por el desarrollador (2026-11-17).** Corrida hecha: el smoke de
  `1004711259-loginclientes` pasó; fallaron `1000110367-loginclientesfallido` (otro formulario, el
  ritual no encontró controles) y `loginclientes.spec.js` (Registrarse no redirigió a
  `/abm/autog_crear_cliente` en 15 s), ninguno sobre el control `PASSWORD`.
- [x] 2.2 Verificación manual en `/abm/loginclientes`: el campo Contraseña muestra el placeholder
  nuevo, admite una clave de 20 caracteres y no deja escribir el caracter 21; una clave de menos de 6
  caracteres se envía sin aviso de largo del front. Requiere confirmación del desarrollador (con
  captura o descripción de lo visto).

#!/usr/bin/env node
// Tests del hook bloquear-append-vfs.js: alimenta el hook por stdin y verifica el exit code.
// Uso: node .claude/hooks/bloquear-append-vfs.test.js

'use strict';

const assert = require('node:assert');
const { spawnSync } = require('node:child_process');
const path = require('node:path');

const HOOK = path.join(__dirname, 'bloquear-append-vfs.js');
const EVENTO = 'JK3-ADA/Forms/100385023-reasignar_articulos/eventos/100385023-FORM_SCRIPTS.js';
const CWD_REPO = 'D:\\Desarrollo\\_Repos\\Jk3OpenSpec';
const CWD_VFS = 'D:\\Desarrollo\\_Repos\\Jk3OpenSpec\\JK3-ADA\\Forms\\100385023-reasignar_articulos';

function correr(entrada) {
  const r = spawnSync(process.execPath, [HOOK], { input: entrada, encoding: 'utf8' });
  return r.status;
}

function caso(tool, command, cwd = CWD_REPO) {
  return correr(JSON.stringify({ tool_name: tool, tool_input: { command }, cwd }));
}

const bloquean = [
  ['Bash', `echo "// x" >> ${EVENTO}`],
  ['Bash', 'cat nuevo.js >> eventos/100385023-FORM_SCRIPTS.js', CWD_VFS],
  ['PowerShell', 'Add-Content -Path Z:\\DESARROLLO\\Forms\\100385023-reasignar_articulos\\eventos\\x.js -Value "x"'],
  ['PowerShell', '"x" | Out-File Z:\\DESARROLLO\\Forms\\100385023-reasignar_articulos\\eventos\\x.js -Append'],
  ['Bash', 'echo x | tee -a JK3-ADA/x.js'],
  ['Bash', `echo x 2>> ${EVENTO}`],
  ['PowerShell', 'Add-Content Z:\\DESARROLLO\\Forms\\x.js "x"'],
  ['Bash', 'echo x >> /z/DESARROLLO/Forms/x.js'],
];

const pasan = [
  ['Bash', 'echo x >> docs/explorations/notas.md'],
  ['Bash', 'cmd 2>> /dev/null'],
  ['Bash', 'cat a.js > JK3-ADA/Forms/100385023-reasignar_articulos/eventos/x.js'],
  ['Bash', `grep -n cargarGrid ${EVENTO}`],
  ['PowerShell', 'Set-Content Z:\\DESARROLLO\\Forms\\100385023-reasignar_articulos\\eventos\\x.js "x"'],
  ['PowerShell', '"x" | Out-File Z:\\DESARROLLO\\Forms\\x.js'],
  ['PowerShell', 'Add-Content -Path docs\\notas.md -Value "JK3-ADA/x"'],
  ['Bash', 'echo x | tee JK3-ADA/x.js'],
  ['Read', `echo x >> ${EVENTO}`],
];

let fallas = 0;
function verificar(descripcion, obtenido, esperado) {
  try {
    assert.strictEqual(obtenido, esperado);
    console.log(`ok    ${descripcion}`);
  } catch (e) {
    fallas++;
    console.log(`FALLA ${descripcion} (exit ${obtenido}, esperado ${esperado})`);
  }
}

for (const [tool, cmd, cwd] of bloquean) verificar(`bloquea [${tool}] ${cmd}`, caso(tool, cmd, cwd), 2);
for (const [tool, cmd, cwd] of pasan) verificar(`pasa    [${tool}] ${cmd}`, caso(tool, cmd, cwd), 0);
verificar('pasa    JSON inválido', correr('{esto no es json'), 0);
verificar('pasa    entrada vacía', correr(''), 0);

console.log(fallas ? `\n${fallas} falla(s)` : '\nTodos los casos OK');
process.exit(fallas ? 1 : 0);

#!/usr/bin/env node
// Tests del hook bloquear-git-vfs.js: alimenta el hook por stdin y verifica el exit code.
// Uso: node .claude/hooks/bloquear-git-vfs.test.js

'use strict';

const assert = require('node:assert');
const { spawnSync } = require('node:child_process');
const path = require('node:path');

const HOOK = path.join(__dirname, 'bloquear-git-vfs.js');
const CWD_REPO = 'D:\\Desarrollo\\_Repos\\Jk3OpenSpec';
const CWD_Z = 'Z:\\DESARROLLO';

function correr(entrada) {
  const r = spawnSync(process.execPath, [HOOK], { input: entrada, encoding: 'utf8' });
  return r.status;
}

function caso(tool, command, cwd = CWD_REPO) {
  return correr(JSON.stringify({ tool_name: tool, tool_input: { command }, cwd }));
}

const bloquean = [
  ['Bash', 'git status --short', CWD_Z],
  ['PowerShell', 'git add -A -- openspec', CWD_Z],
  ['Bash', 'GIT_OPTIONAL_LOCKS=0 git status', CWD_Z],
  ['Bash', 'git -C Z:/DESARROLLO commit -m x'],
  ['PowerShell', 'git -C "Z:\\DESARROLLO" status'],
  ['Bash', 'git -C /z/DESARROLLO log'],
  ['Bash', 'cd Z:/DESARROLLO && git status'],
  ['PowerShell', 'Set-Location Z:\\DESARROLLO; git commit -m x'],
  ['Bash', 'git --git-dir=Z:/DESARROLLO/.git status'],
  ['Bash', 'git -C openspec status', CWD_Z],
  ['Bash', 'echo x | git hash-object --stdin', CWD_Z],
  ['PowerShell', '& git status', CWD_Z],
  ['PowerShell', '& "C:\\Program Files\\Git\\cmd\\git.exe" status', CWD_Z],
];

const pasan = [
  ['Bash', 'git status --short'],
  ['Bash', 'git -C "D:\\Desarrollo\\_Repos\\Jk3OpenSpec" status', CWD_Z],
  ['PowerShell', 'git -C D:/Desarrollo/_Repos/Jk3OpenSpec commit -m "Ticket 1: archivar x" -- openspec', CWD_Z],
  ['Bash', 'cd /d/Desarrollo/_Repos/Jk3OpenSpec && git status', CWD_Z],
  ['Bash', 'ls Z:/DESARROLLO', CWD_REPO],
  ['Bash', 'cat Z:/DESARROLLO/openspec/config.yaml', CWD_Z],
  ['Bash', 'git commit -m "mover de Z:/ a D:"'],
  ['Bash', 'grep -rn git docs', CWD_Z],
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

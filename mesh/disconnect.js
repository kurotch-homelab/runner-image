const { spawnSync } = require('node:child_process');
const path = require('node:path');
if (process.env.STATE_mesh_started === 'true') {
  const result = spawnSync('/bin/bash', [path.join(__dirname, 'macos.sh'), 'disconnect'], { stdio: 'inherit' });
  process.exitCode = result.status ?? 1;
}

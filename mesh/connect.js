const { spawnSync } = require('node:child_process');
const path = require('node:path');

if (process.env.RUNNER_OS !== 'macOS' || process.env.RUNNER_ENVIRONMENT !== 'github-hosted' ||
    !['push', 'workflow_dispatch'].includes(process.env.GITHUB_EVENT_NAME)) {
  throw new Error('Mesh enrollment requires a release push or manual dispatch on GitHub-hosted macOS');
}
const environment = { ...process.env };
for (const name of ['organization', 'vnet', 'client-id', 'client-secret']) {
  const value = environment['INPUT_' + name.toUpperCase()];
  if (!value) throw new Error('Missing input: ' + name);
  environment['MESH_' + name.toUpperCase().replaceAll('-', '_')] = value;
}
const result = spawnSync('/bin/bash', [path.join(__dirname, 'macos.sh'), 'connect'], {
  stdio: 'inherit', env: environment
});
process.exitCode = result.status ?? 1;

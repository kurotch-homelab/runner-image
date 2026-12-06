# ARC runner image

A small, public container image for ephemeral GitHub Actions runners managed by
Actions Runner Controller (ARC).

The Linux amd64 image extends GitHub's ARC runner with CLI tools installed by
mise. Ubuntu packages use the official [ICSCoE mirror][icscoe-mirror].

## Image

```yaml
containers:
  - name: runner
    image: ghcr.io/kurotch-homelab/runner-image:latest
    imagePullPolicy: Always
```

## Tools

`mise.toml` lists the supported versions of Node.js, pnpm, Terraform, Helm,
kubectl, GitHub CLI, CPython and the Temurin JDK. The build installs their
Linux x64 artifacts from `mise.lock`. Node, npm, pnpm, Terraform, Helm, kubectl,
gh and the JDK are available on PATH in non-interactive jobs. Use
`mise exec -- python --version` for the configured Python. The default
`python3` remains Ubuntu's interpreter for scripts that use apt-installed
modules.

The image registers its exact Node and Python versions in
`/opt/hostedtoolcache`, outside the ephemeral ARC work volume. Jobs can keep
using `actions/setup-node` and `actions/setup-python`. Jobs that need Java
distribution selection, Maven settings, pnpm's project version selection,
Terraform output wrappers, cloud authentication or Buildx builders can keep
their respective setup actions.

## Updates and publishing

Renovate groups compatible CLI patch updates weekly, on Mondays (Japan time).
The Node entries are exact pins for existing workflows. Update these alongside
consumer requirements. To update the tool list manually, edit `mise.toml` and
run `mise lock --platform linux-x64` with the mise version in the Dockerfile.
Keep the existing v4 lockfile when updating tools. The Renovate worker runs mise
2026.11.9 and can update this format. Normal updates with the image's newer mise
preserve it. Commit the lockfile with the manifest.

Pull requests build the runner and run its offline smoke tests as the runner
user. Image-input changes merged to `main` publish a commit tag. Release tags
such as `v2.338.2-4` also publish a version tag. After testing the published
digest, the workflow promotes it to `latest` for new runner Pods. A manual
branch dispatch publishes a commit tag for testing.

## Security

No credentials, internal network addresses, cluster names, or deployment
configuration are included. The image is public and should be treated as fully
inspectable. Runtime credentials must be injected by the deployment platform.

[icscoe-mirror]: https://launchpad.net/ubuntu/+mirror/ftp.udx.icscoe.jp-archive

## Cloudflare Mesh

ARC jobs use the Mesh scale set configured by the cluster operator. The runner
container receives neither enrollment credentials nor access to the WARP daemon.

For a GitHub-hosted macOS release job, use the `mesh` action from this repository
at a full commit SHA. Supply `organization`, `vnet`, `client-id`, and
`client-secret` from a release environment restricted to trusted refs. The
action verifies the selected Virtual Network and removes the managed registration
when the job ends. It relies on the caller's environment and repository access
policy for authorization.

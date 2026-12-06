# ARC runner image

A small, public container image for ephemeral GitHub Actions runners managed by
Actions Runner Controller (ARC).

The image intentionally stays close to GitHub's official ARC runner image. It
includes a Node.js tool cache and `libatomic1` for the standalone pnpm executable,
and uses the official [ICSCoE Ubuntu mirror][icscoe-mirror] for Ubuntu archive
and security packages.

## Image

```text
ghcr.io/kurotch-homelab/runner-image:<release-version>
```

ARC pulls the verified release when each new runner starts.

```yaml
containers:
  - name: runner
    image: ghcr.io/kurotch-homelab/runner-image:latest
    imagePullPolicy: Always
```

## Contents

- Base: `ghcr.io/actions/actions-runner:2.338.2`
- Architecture: `linux/amd64`
- Added package: `libatomic1`
- APT mirror: `https://ftp.udx.icscoe.jp/Linux/ubuntu`
- Default user: upstream `runner` user (`1001:1001`)

The image seeds Node.js 24.15.0 in `/opt/hostedtoolcache`, outside the ephemeral
ARC work volume. Workflows use `actions/setup-node` as usual. A matching version
is available locally, and other versions use the normal setup action download.
When updating the cached release, update `NODE_VERSION` and its Linux x64
archive SHA-256 in the Dockerfile together.

## Publishing

Create and push a release tag to build the image and publish it to GHCR:

```bash
git tag v2.338.2-3
git push origin v2.338.2-3
```

The release workflow publishes the version and commit tags, then tests that exact
image digest. After the checks pass, the newest release tag (in version order)
promotes the tested OCI index to `latest`. Branch dispatches publish a commit tag.
Each new runner picks up the promoted image automatically. Existing jobs finish
on the image they started with.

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

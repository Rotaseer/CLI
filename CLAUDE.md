# CLAUDE.md

The Rotaseer CLI (`rotaseer`). Module path: `github.com/Rotaseer/CLI-v2`. It does the things that must not pass through the cluster or the dashboard: writing new secret values (`put`, with the person's own provider login), encrypting files for Git, and converting ESO manifests. It replaces Rotaseer/CLI, where nobody else could push while its owner was away. The controller, server, Helm chart and shared packages are in [Rotaseer/Controller](https://github.com/Rotaseer/Controller), the dashboard in [Rotaseer/UI](https://github.com/Rotaseer/UI).

## Commands

```sh
go test ./...
go vet ./...
gofmt -l .
go build -trimpath -ldflags="-s -w" -o ~/.local/bin/rotaseer ./cmd/rotaseer
goreleaser release --snapshot --clean --skip=publish   # what CI's build job runs, output in dist/
```

Work on the CLI and the Controller together with a `go.work` (gitignored) next to a Controller clone:

```sh
go work init . ../Controller
```

To use a new Controller release: `go get github.com/Rotaseer/Controller@vX.Y.Z && go mod tidy`.

## CI and releases

- The Controller module is private. CI sets `GOPRIVATE=github.com/Rotaseer/*` and makes git use the `ROTASEER_REPOS_TOKEN` secret: a fine-grained token, Contents read only on Controller, UI and CLI-v2. Each job checks it first and fails with a clear message when it is missing. Dependabot reads the Controller with the same token, set as a Dependabot secret (`.github/dependabot.yml`, registry `rotaseer-github`). The org has deploy keys turned off, so they are not an option until an org owner turns them on.
- `.github/workflows/ci.yml` runs on pull requests and is called by the release workflow: gofmt, `go mod tidy` diff, `go vet`, govulncheck, `go test -race`, and a GoReleaser snapshot build.
- `.github/workflows/release.yml` runs on every push to `main`. It calls CI, then `.github/scripts/next-version.sh` picks the next tag (patch, or minor or major when a commit since the last tag has `[minor]` or `[major]`; v0.2.0 when there are no tags), pushes it, and GoReleaser (`.goreleaser.yaml`) publishes the release. Do not push `v*` tags by hand. A re-run on a commit that is already tagged reuses its tag. If the release fails, the new tag is deleted.
- The workflows use `go-version: 1.26.x` with `check-latest`, not `go.mod`, because the `go 1.26.0` line would install 1.26.0 and govulncheck fails on old standard library patches. Bump it there when `go.mod` moves to a new minor.
- `cli.Version` is set by GoReleaser's ldflags. Without it `rotaseer version` falls back to the module version from the build info.

## Layout

- `cmd/rotaseer`: `main` only, calls `cli.Run`.
- `internal/cli`: every command. `cli.go` (usage and dispatch), `files.go` (keygen, encrypt, decrypt, edit), `convert.go`, `remote.go` (get-versions, put, `--source`, `--auth`), `version.go`.
- `internal/cli/kube.go`: builds the kube rest config.
- From the Controller module: `api/v1alpha1` (the `rotaseer.io` types), `pkg/provider` (the provider interface, `provider.Error`, the registry and one package per provider), `pkg/crypt` (the encrypted file format: age plus AES-256-GCM per value plus a MAC) and `pkg/convert` (ESO to Rotaseer manifests). Change them in the Controller repo, release it, then bump it here.
- `docs/cli.md`: the full command reference and file format. Keep it in step with the help texts in `internal/cli`.

## How remote commands work

`get-versions` and `put` take `--source`, a SecretSource or ClusterSecretSource as a YAML file or by name in the cluster. The source gives the provider, the location and the key. Auth:

- `aws` sources use the local AWS login (the default credential chain: env, `~/.aws`, SSO, `aws login`) by default. `--auth source` uses the auth in the source instead, like the controller does. This is `providers.Options.LocalAWSCredentials` and `aws.Options.LocalCredentials`.
- Every other provider always uses the auth in the source. Its auth Secrets are read from the cluster with the user's kubeconfig, in `--controller-namespace` (default `rotaseer`) for a ClusterSecretSource.
- The kube client is built lazily (`lazyCredentials`), so a fake source file works offline.

## Rules

- Never print, log or put in an error a secret value or a hash of one. `put` reads the value, writes it and wipes the buffer. Tests check that values do not show up in stdout or stderr.
- Provider errors go through `provider.Error` with a category (`not_found`, `unauthorized`, `unavailable`, `invalid`). Never show the provider's own error text, because it can echo request data.
- Every package has tests. Tests swap the hooks `newRegistry`, `newKubeClient` and `Stdin` in `internal/cli` and restore them with `defer`.
- Always pass `--context` to `rotaseer` and `kubectl` when you try commands against a cluster.

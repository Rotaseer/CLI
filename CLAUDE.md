# CLAUDE.md

The Rotaseer CLI (`rotaseer`), split out of the main Rotaseer repo (`github.com/riseagain-digital/rotaseer`) at v0.2.0. Module path: `github.com/Rotaseer/CLI`. The controller, server, Helm chart and dashboard are not here.

## Commands

```sh
go test ./...
go vet ./...
gofmt -l .
go build -trimpath -ldflags="-s -w" -o ~/.local/bin/rotaseer ./cmd/rotaseer
go test ./internal/convert -update   # refresh converter golden files, only for an intended output change
```

## Layout

- `cmd/rotaseer`: `main` only, calls `cli.Run`.
- `internal/cli`: every command. `cli.go` (usage and dispatch), `files.go` (keygen, encrypt, decrypt, edit), `convert.go`, `remote.go` (get-versions, put, `--source`, `--auth`).
- `internal/crypt`: the encrypted file format (age plus AES-256-GCM per value plus a MAC). `internal/convert`: ESO to Rotaseer manifests, golden files in `testdata`.
- `internal/provider`: the provider interface, `provider.Error` and the registry. One package per provider: `aws`, `azure`, `gcp`, `vault`, `fake`. `providers` wires them together.
- `api/v1alpha1`: the `rotaseer.io` types, with hand-written deepcopy. `testdata/crds` is a copy of the CRDs from the main repo, and the type tests check the types against it.
- `internal/discovery`, `analyzer`, `dependency`, `verify`, `workloads`, `model`: pulled in by the CLI's imports (discovery builds the kube rest config). They belong to the server in the main repo. Change them only when the CLI needs it.
- `docs/cli.md`: the full command reference and file format. Keep it in step with the help texts in `internal/cli`.

## How remote commands work

`get-versions` and `put` take `--source`, a SecretSource or ClusterSecretSource as a YAML file or by name in the cluster. The source gives the provider, the location and the key. Auth:

- `aws` sources use the local AWS login (the default credential chain: env, `~/.aws`, SSO, `aws login`) by default. `--auth source` uses the auth in the source instead, like the controller does. This is `providers.Options.LocalAWSCredentials` and `aws.Options.LocalCredentials`.
- Every other provider always uses the auth in the source. Its auth Secrets are read from the cluster with the user's kubeconfig, in `--controller-namespace` (default `rotaseer`) for a ClusterSecretSource.
- The kube client is built lazily (`lazyCredentials`), so a fake source file works offline.

## Rules

- Never print, log or put in an error a secret value or a hash of one. `put` reads the value, writes it and wipes the buffer. Tests check that values do not show up in stdout or stderr.
- Provider errors go through `provider.Error` with a category (`not_found`, `unauthorized`, `unavailable`, `invalid`). Never show the provider's own error text, because it can echo request data.
- Every package has tests. Tests swap the hooks `newRegistry`, `newKubeClient` and `Stdin` in `internal/cli` and restore them with `defer`. Provider tests use fake HTTP servers, never real cloud APIs.
- Always pass `--context` to `rotaseer` and `kubectl` when you try commands against a cluster.
- The main repo has its own copy of this code. A fix here is not in the main repo until someone copies it over, and the other way round. Say so when you change shared code (`api/v1alpha1`, `internal/provider`, `internal/crypt`, `internal/convert`, `internal/cli`).
- When the CRDs change in the main repo, copy them into `api/v1alpha1/testdata/crds`.

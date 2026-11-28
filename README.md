<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/brand/logo-dark.svg">
    <img src="docs/brand/logo.svg" alt="Rotaseer" width="320">
  </picture>
</p>

The `rotaseer` command line tool. It encrypts the values of YAML, JSON and dotenv files with age keys, like sops, turns External Secrets Operator manifests into Rotaseer manifests, and lists and writes versions of remote secrets through a Rotaseer source.

The controller and the server that run in the cluster are in [Rotaseer/Controller](https://github.com/Rotaseer/Controller), the dashboard in [Rotaseer/UI](https://github.com/Rotaseer/UI).

## Why a CLI

Some things must never pass through the cluster or the dashboard:

- **Writing a new secret value.** `rotaseer put` sends it from your machine straight to the provider, with your own login. The controller then syncs it, and the dashboard shows the rotation and the proof. The dashboard can sync and restart, but it never sees or sends a value.
- **Secrets in Git.** `encrypt`, `decrypt` and `edit` keep files in Git with only the values encrypted, like sops.
- **Moving off ESO.** `convert eso` turns ESO manifests into Rotaseer ones.

A rotation then goes: `rotaseer put` the new value, sync and restart from the dashboard (or with the commands in its rotation plan), wait until every consumer shows the new version, then retire the old one.

## Install

Download the archive for your platform from the [releases page](https://github.com/Rotaseer/CLI-v2/releases), check it against `checksums.txt`, and put `rotaseer` on your `PATH`. There are builds for Linux, macOS and Windows on amd64 and arm64. The repo is private, so you need access to it. With the GitHub CLI:

```sh
gh release download --repo Rotaseer/CLI-v2 --pattern '*_linux_amd64.tar.gz' --pattern checksums.txt
```

Or install with Go 1.26. While the repo is private, Go has to fetch it with your git credentials and skip the public module proxy:

```sh
GOPRIVATE=github.com/Rotaseer/* go install github.com/Rotaseer/CLI-v2/cmd/rotaseer@latest
```

Or build from a clone:

```sh
go build -trimpath -ldflags="-s -w" -o ~/.local/bin/rotaseer ./cmd/rotaseer
```

## Commands

| Command | What it does |
|---|---|
| `keygen` | Create an age identity and print its public recipient |
| `encrypt`, `decrypt`, `edit` | Encrypt the values of a file, print it decrypted, or edit it decrypted and encrypt it again |
| `convert eso` | Turn SecretStore, ClusterSecretStore, ExternalSecret and ClusterExternalSecret manifests into Rotaseer manifests |
| `get-versions` | List the versions of a remote key, without values |
| `put` | Write a new version of a remote key |
| `version` | Print the version of rotaseer |

Run `rotaseer <command> --help` for the flags of a command. The full reference and the encrypted file format are in [docs/cli.md](docs/cli.md).

## Remote stores and auth

`get-versions` and `put` take `--source`, a SecretSource or ClusterSecretSource as a YAML file or by name in the cluster. The source gives the provider, the region or server, and the key layout, so the CLI writes to the same store the controller syncs from.

For an `aws` source the CLI signs in with your own AWS login: environment variables, `~/.aws`, SSO or `aws login`, with `AWS_PROFILE` to pick a profile. The auth in the source is not used, so the controller credentials can stay read-only and the AWS audit trail names you. Pass `--auth source` to use the auth in the source instead, like the controller. Vault, Azure, GCP and fake sources always use the auth in the source, and its auth Secrets are read from the cluster with your kubeconfig.

```sh
printf '%s' '{"username":"orders","password":"new-value"}' > new-value.json
rotaseer put --context prod --source ClusterSecretSource/aws-prod -f new-value.json prod/orders-db
rotaseer get-versions --context prod --source ClusterSecretSource/aws-prod prod/orders-db
```

## Test

```sh
go test ./...
```

The providers, the encrypted file format, the ESO converter and the `rotaseer.io` types come from [Rotaseer/Controller](https://github.com/Rotaseer/Controller). To work on both at once, clone the Controller next to this repo and run `go work init . ../Controller`.

## Release

Releases are automatic. CI runs gofmt, `go mod tidy`, `go vet`, govulncheck, `go test -race` and a GoReleaser snapshot build on every pull request. Every push to `main` runs CI, tags the next version and publishes a GitHub release with the binaries and checksums.

The next version bumps the patch number. Put `[minor]` or `[major]` in a commit message (or the squash-merge title) to bump that part instead. The release workflow can also be run by hand from the Actions tab with a chosen bump.

## CI secrets

The Controller module is private, so CI and Dependabot need the secret `ROTASEER_REPOS_TOKEN`: a fine-grained personal access token with resource owner Rotaseer, access to the Controller, UI and CLI-v2 repos only, and Contents read only. Set it as an Actions secret and as a Dependabot secret. Without it, CI fails at the step "Check the repo token". Never use a classic token here.

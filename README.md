# Rotaseer CLI

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/brand/logo-dark.svg">
    <img src="docs/brand/logo.svg" alt="Rotaseer" width="320">
  </picture>
</p>

The `rotaseer` command line tool. It encrypts the values of YAML, JSON and dotenv files with age keys, like sops, turns External Secrets Operator manifests into Rotaseer manifests, and lists and writes versions of remote secrets through a Rotaseer source.

The controller and the server that run in the cluster are not part of this repo.

## Install

You need Go 1.26.

```sh
go install github.com/Rotaseer/CLI/cmd/rotaseer@latest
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

`api/v1alpha1/testdata/crds` holds a copy of the Rotaseer CRDs. The tests check the Go types against it, so update it when the CRDs change.

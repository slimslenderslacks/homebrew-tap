# slimslenderslacks/homebrew-tap

Homebrew formulae for slimslenderslacks projects.

```
brew tap slimslenderslacks/tap
brew install <formula>
```

| Formula | Description |
| --- | --- |
| [`standalone-codemode`](Formula/standalone-codemode.rb) | Standalone MCP gateway, run as a `brew services` launchd agent, with the `standalone-codemode-gateway` CLI (`authorize`, `status`). Apple silicon Macs only. |
| [`workingman`](Formula/workingman.rb) | Orchestrator for coding agents in sandboxes: `orch`, `acp-wrapper`, `op-read`, the `workingman-*` start scripts, and `post-office` as a `brew services` service. macOS and Linux, arm64 and x86_64. |

## standalone-codemode

A prebuilt Apple silicon binary is attached to each of this repository's
`standalone-codemode-v*` releases; the formula installs it. Intel Macs are
not supported.

```
brew install standalone-codemode
```

The gateway keeps every secret in a 1Password vault, which it reaches as a
1Password **service account** whose token is in your login keychain.
`standalone-codemode-setup` sets that up with the 1Password CLI, signed in as
you:

```
brew install --cask 1password-cli          # if you don't have op yet
standalone-codemode-setup                  # [--account <acct>] [--vault <name>]
standalone-codemode-gateway authorize github     # or any other catalog server
```

`standalone-codemode-setup` finds or creates the vault (default
`workingman`), creates a service account with read and write access
to that vault only, stores its token in your login keychain without printing
it, fills in `$(brew --prefix)/etc/standalone-codemode/gateway.env`, and
starts the service. It is safe to run again; `--rotate` makes a new service
account (revoke the old one on 1Password.com). Creating service accounts
depends on your 1Password plan and role; if yours doesn't allow it, the
command says so and shows how to use a token created on 1Password.com.

Some catalog entries need a secret stored in the vault first, such as the
github entry's OAuth client secret. `standalone-codemode-gateway status` and
the log name the missing item; store it with:

```
standalone-codemode-setup secret mcp/github/client_secret    # prompts, input hidden
```

<details>
<summary>Setting up 1Password by hand</summary>

1. Create a vault, and a service account with **read and write** access to it
   (1Password.com → *Developer → Service Accounts*). Copy the `ops_...` token
   it shows once.
2. Store the token in your login keychain. With it on the clipboard:

   ```
   printf "add-generic-password -U -a \"$USER\" -s workingman:service_account -w %s\n" "$(pbpaste)" | security -i
   ```

   (Don't use `security add-generic-password ... -w` with no value: its prompt
   truncates input to 128 characters.)
3. In `$(brew --prefix)/etc/standalone-codemode/gateway.env`, set `OP_VAULT`
   to the vault's name or ID, `OP_SA_KEYCHAIN_ACCOUNT` to your macOS user name
   and `OP_SA_KEYCHAIN_SERVICE=workingman:service_account`. Never put
   the token itself in that file.
4. `brew services start standalone-codemode`, then
   `standalone-codemode-gateway status`.

</details>

`gateway.env` also sets `PORT` (default 3333), `CATALOG` and an optional
`RESOURCE`.

`authorize` prints a URL to open in a browser on the same Mac and waits until
the login completes. The service starts at login and restarts if it exits.

- **Catalog**: `$(brew --prefix)/etc/standalone-codemode/catalog.yaml`, a YAML
  list of MCP servers. It is watched, so edits apply without a restart. The
  default lists notion, granola, linear, miro, stripe, grafana, dhi, deepwiki,
  gmail, slack, atlassian, sourcegraph, github-okta, post-office and github.
  The gmail, slack, atlassian, sourcegraph and github-okta entries need the
  Okta header scripts in `/opt/okta-cpe`, and post-office needs it running
  locally; until then the gateway defers them and serves the rest. A copy of
  the default is in `$(brew --prefix)/share/standalone-codemode`.
- **Logs**: `$(brew --prefix)/var/log/standalone-codemode/gateway.log`.
- **Restart / stop**: `brew services restart standalone-codemode`,
  `brew services stop standalone-codemode`.
- **Upgrades** never overwrite an edited `gateway.env` or `catalog.yaml`; the
  new version is written next to it as `*.default`. Versions up to 0.1.1
  installed `catalog.json`: if you set up one of those, `CATALOG` in your
  `gateway.env` still points at it; change it to use `catalog.yaml`.

Releases (binaries and the formula) are published from the source repository
with its `homebrew/release.sh`.

## workingman

[workingman](https://github.com/slimslenderslacks/workingman)'s prebuilt
archives are attached to its `v*` releases, for macOS and Linux on arm64 and
x86_64; the formula installs them, so no Go toolchain or checkout is needed.
It also needs Docker Sandboxes, wsp and, for the start scripts, the 1Password
CLI, which come from other taps:

```
brew install workingman
brew install docker/tap/sbx jganoff/tap/wsp gh
brew install --cask 1password-cli          # if you don't have op yet
```

post-office, the agent messaging server, runs as a `brew services` service on
`127.0.0.1:7077`. It needs a token, created once:

```
post-office setup
brew services start workingman
```

Then start the orch daemon and its TUI with a signing ssh-agent:

```
workingman-start-personal      # or workingman-start-okta
```

(or `workingman-start`, with `SSH_AUTH_SOCK` set to an agent of your own).
See workingman's README for the MCP gateway (`standalone-codemode`, above),
model access and commit signing.

- **Commands**: `orch`, `acp-wrapper`, `post-office`, `op-read`, and the
  scripts as `workingman-start`, `workingman-start-okta`,
  `workingman-start-personal`, `workingman-check-signing`,
  `workingman-check-ca`, `workingman-sbx-create` and `workingman-sbx-rm`
  (in `$(brew --prefix)/opt/workingman/libexec` under their own names).
- **Examples**: `$(brew --prefix)/share/workingman/examples`.
- **Logs**: `$(brew --prefix)/var/log/workingman/post-office.log`.
- **Restart / stop**: `brew services restart workingman`,
  `brew services stop workingman`.

Releases are published, and this formula bumped, by workingman's release
workflow on each `v*` tag (`scripts/bump-formula.sh`).

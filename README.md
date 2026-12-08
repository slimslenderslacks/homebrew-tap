# slimslenderslacks/homebrew-tap

Homebrew formulae for slimslenderslacks projects.

```
brew tap slimslenderslacks/tap
brew install <formula>
```

| Formula | Description |
| --- | --- |
| [`standalone-codemode`](Formula/standalone-codemode.rb) | Standalone MCP gateway, run as a `brew services` launchd agent, with the `standalone-codemode-gateway` CLI (`authorize`, `status`). Apple silicon Macs only. |

## standalone-codemode

A prebuilt Apple silicon binary is attached to each of this repository's
`standalone-codemode-v*` releases; the formula installs it. Intel Macs are
not supported.

```
brew install standalone-codemode
```

The gateway keeps every secret in a 1Password vault, which it reaches as a
1Password **service account**. You need:

1. **A vault** for the gateway's secrets, and a service account with **read
   and write** access to it (1Password.com → *Developer → Service
   Accounts*). Copy the `ops_...` token it shows once.
2. **The token in your login keychain.** By default the gateway reads the
   generic-password item with account `jim.clark` and service
   `workingman:service_account`. With the token on the clipboard:

   ```
   printf 'add-generic-password -U -a jim.clark -s workingman:service_account -w %s\n' "$(pbpaste)" | security -i
   ```

   (Don't use `security add-generic-password ... -w` with no value: its prompt
   truncates input to 128 characters.) To use another account or service
   name, store it under those and set `OP_SA_KEYCHAIN_ACCOUNT` /
   `OP_SA_KEYCHAIN_SERVICE` in `gateway.env`.
3. **`OP_VAULT`** set to the vault's name or ID in
   `$(brew --prefix)/etc/standalone-codemode/gateway.env`. That file also sets
   `PORT` (default 3333), `CATALOG` and an optional `RESOURCE`. Never put the
   token itself in it.

Then:

```
brew services start standalone-codemode
standalone-codemode-gateway status
standalone-codemode-gateway authorize github     # or any other catalog server
```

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

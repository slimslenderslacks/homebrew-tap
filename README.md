# slimslenderslacks/homebrew-tap

Homebrew formulae for slimslenderslacks projects.

```
brew tap slimslenderslacks/tap
brew install <formula>
```

| Formula | Description |
| --- | --- |
| [`standalone-codemode`](Formula/standalone-codemode.rb) | Standalone MCP gateway ([standalone-codemode](https://github.com/slimslenderslacks/standalone-codemode)), with a `brew services` launchd agent and the `standalone-codemode-gateway` CLI (`authorize`, `status`) |

## standalone-codemode

```
brew install standalone-codemode            # the latest v* tag
brew install --HEAD standalone-codemode     # or main
```

The source repositories are private: Homebrew clones them with your own git
credentials (a credential helper, or `gh auth login`). After installing, set
`OP_VAULT` in `$(brew --prefix)/etc/standalone-codemode/gateway.env`, then:

```
brew services start standalone-codemode
standalone-codemode-gateway status
standalone-codemode-gateway authorize github
```

`brew info standalone-codemode` prints these steps too. Setup, the catalog and
the service are documented in standalone-codemode's README.md, "Homebrew".

Releases are cut from the standalone-codemode repository with
`homebrew/release.sh <version>`, which tags it and updates the formula here.

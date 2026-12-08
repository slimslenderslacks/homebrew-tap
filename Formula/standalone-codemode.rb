# Homebrew formula for the standalone MCP gateway
# (github.com/slimslenderslacks/standalone-codemode).
#
#   brew tap slimslenderslacks/tap
#   brew install standalone-codemode          # or --HEAD for main
#
# Both standalone-codemode and github.com/slimslenderslacks/codemode are
# private. Homebrew clones git sources with your own git credentials
# (credential helper or `gh auth login`), so both clones work for anyone who
# can read the repos; the codemode module is fetched as a resource and wired
# in with a go.mod `replace`, so `go build` itself never needs credentials.
# See standalone-codemode's README.md, "Homebrew".
class StandaloneCodemode < Formula
  desc "Standalone MCP gateway with OAuth and 1Password-backed credentials"
  homepage "https://github.com/slimslenderslacks/standalone-codemode"
  url "https://github.com/slimslenderslacks/standalone-codemode.git",
      tag: "v0.1.0"
  head "https://github.com/slimslenderslacks/standalone-codemode.git", branch: "main"

  depends_on "go" => :build

  # Must match the github.com/slimslenderslacks/codemode version in go.mod
  # (the pseudo-version's trailing commit). standalone-codemode's
  # homebrew/release.sh updates it, with the tag and revision above.
  resource "codemode" do
    url "https://github.com/slimslenderslacks/codemode.git",
        revision: "8c8858203890"
  end

  def install
    (buildpath/"codemode").install resource("codemode")
    system "go", "mod", "edit", "-replace", "github.com/slimslenderslacks/codemode=./codemode"
    system "go", "build", *std_go_args(ldflags: "-s -w", output: bin/"standalone-codemode-gateway"), "./cmd/gateway"

    libexec.install "homebrew/gateway-service.sh" => "gateway-service"
    inreplace libexec/"gateway-service" do |s|
      s.gsub! "@@ETC@@", "#{etc}/standalone-codemode"
      s.gsub! "@@BIN@@", opt_bin.to_s
    end

    inreplace "homebrew/gateway.env" do |s|
      s.gsub! "@@ETC@@", "#{etc}/standalone-codemode"
      s.gsub! "@@LIBEXEC@@", opt_libexec.to_s
    end
    # Sample catalogs; homebrew/mcp-servers.json is also the default catalog.
    pkgshare.install "mcp-servers-personal.json", "mcp-servers.json" => "mcp-servers-okta.json"
    cp "homebrew/mcp-servers.json", pkgshare

    # Homebrew never overwrites an edited file in etc: on upgrade the new
    # version is written next to it as *.default.
    (etc/"standalone-codemode").install "homebrew/gateway.env"
    (etc/"standalone-codemode").install "homebrew/mcp-servers.json" => "catalog.json"

    doc.install "README.md", "docs"
  end

  def post_install
    (var/"log/standalone-codemode").mkpath
  end

  def caveats
    <<~EOS
      The gateway reads its 1Password service account token from your login
      keychain (see #{doc}/README.md, "Prerequisites"), then:

        1. Set OP_VAULT in #{etc}/standalone-codemode/gateway.env
        2. brew services start standalone-codemode
        3. standalone-codemode-gateway status
        4. standalone-codemode-gateway authorize github   (or any catalog server)

      The catalog is #{etc}/standalone-codemode/catalog.json; edits are
      picked up without a restart. Other sample catalogs: #{pkgshare}
      Logs: #{var}/log/standalone-codemode/gateway.log

      Stop a gateway installed with `make launchd-install` first
      (`make launchd-uninstall`): both listen on port 3333.
    EOS
  end

  service do
    run [opt_libexec/"gateway-service"]
    keep_alive true
    # Don't spin if startup fails (missing OP_VAULT, locked keychain, ...).
    throttle_interval 10
    # On SIGTERM the gateway writes refreshed OAuth tokens back to 1Password;
    # give it longer than launchd's default 20s before SIGKILL.
    stop_timeout 60
    environment_variables PATH: std_service_path_env
    log_path var/"log/standalone-codemode/gateway.log"
    error_log_path var/"log/standalone-codemode/gateway.log"
  end

  test do
    # Exit status 3: no gateway is listening there.
    shell_output("#{bin}/standalone-codemode-gateway status --gateway-url http://127.0.0.1:#{free_port} 2>&1", 3)
    assert_match "--op-vault", shell_output("#{bin}/standalone-codemode-gateway --help")
  end
end

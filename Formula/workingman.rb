# Installs the prebuilt archives attached to each slimslenderslacks/workingman
# release, so no Go toolchain or checkout is needed:
#
#   brew install slimslenderslacks/tap/workingman
#
# workingman's release workflow rewrites the version line and every
# url/sha256 pair below with its scripts/bump-formula.sh; keep them in the
# shape that script's header describes (one url line then its sha256 line,
# inside on_macos/on_linux and on_arm/on_intel, and no other url lines).
class Workingman < Formula
  desc "Orchestrator for coding agents in sandboxes"
  homepage "https://github.com/slimslenderslacks/workingman"
  version "0.1.0"

  # For the host scripts (sbx-create.sh, sbx-rm.sh, check-ca.sh, start.sh).
  # sbx, wsp and the 1Password CLI come from other taps and casks: see caveats.
  depends_on "jq"
  uses_from_macos "curl"

  # PLACEHOLDER: v0.1.0 has not been released yet, so these sha256 values are
  # zeros and the archives do not exist. The first release's bump replaces
  # them; until then `brew install` fails its checksum.
  on_macos do
    on_arm do
      url "https://github.com/slimslenderslacks/workingman/releases/download/v0.1.0/workingman_0.1.0_darwin_arm64.tar.gz"
      sha256 "0000000000000000000000000000000000000000000000000000000000000000"
    end
    on_intel do
      url "https://github.com/slimslenderslacks/workingman/releases/download/v0.1.0/workingman_0.1.0_darwin_amd64.tar.gz"
      sha256 "0000000000000000000000000000000000000000000000000000000000000000"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/slimslenderslacks/workingman/releases/download/v0.1.0/workingman_0.1.0_linux_arm64.tar.gz"
      sha256 "0000000000000000000000000000000000000000000000000000000000000000"
    end
    on_intel do
      url "https://github.com/slimslenderslacks/workingman/releases/download/v0.1.0/workingman_0.1.0_linux_amd64.tar.gz"
      sha256 "0000000000000000000000000000000000000000000000000000000000000000"
    end
  end

  def install
    bin.install "orch", "acp-wrapper", "post-office", "op-read"

    # The scripts keep their own names in libexec, where they find each other
    # (they resolve their directory through symlinks), and are linked into bin
    # with the names in workingman's docs/reference/setup-scripts.md.
    # ssh-agent-helper.sh is sourced by start-okta.sh/start-personal.sh, not
    # run, so it gets no bin link.
    scripts = %w[start start-okta start-personal check-signing check-ca sbx-create sbx-rm]
    libexec.install scripts.map { |s| "#{s}.sh" }, "ssh-agent-helper.sh"
    scripts.each { |s| bin.install_symlink libexec/"#{s}.sh" => "workingman-#{s}" }

    # brew services replaces this launchd agent (task post-office:install in a
    # checkout); it is kept for reference.
    pkgshare.install "examples", "launchd/com.workingman.post-office.plist"
  end

  def caveats
    <<~EOS
      workingman also needs Docker Sandboxes (sbx), wsp, the GitHub CLI and,
      for the start-okta/start-personal scripts, the 1Password CLI:

        brew install docker/tap/sbx jganoff/tap/wsp gh
        brew install --cask 1password-cli

      post-office, the agent messaging server, runs as a service. Create its
      token once, then start it (it listens on 127.0.0.1:7077):

        post-office setup
        brew services start workingman

      Then start the orch daemon and its TUI with a signing ssh-agent:

        workingman-start-personal      # or workingman-start-okta
        (or workingman-start, with SSH_AUTH_SOCK set to your own agent)

      Example project and task files: #{opt_pkgshare}/examples
      post-office log: #{var}/log/workingman/post-office.log
    EOS
  end

  service do
    run [opt_bin/"post-office", "serve", "--listen", "127.0.0.1:7077"]
    keep_alive true
    # Without a token from `post-office setup`, serve exits at start: don't spin.
    throttle_interval 10
    # Blocked tool calls end within the max wait (50s); let them finish so
    # agents get "status: pending" rather than a dropped connection.
    stop_timeout 60
    working_dir Dir.home
    log_path var/"log/workingman/post-office.log"
    error_log_path var/"log/workingman/post-office.log"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/orch version")
    # post-office exits 2 after printing its usage.
    assert_match "-listen", shell_output("#{bin}/post-office --help 2>&1", 2)
    assert_match "-session-id", shell_output("#{bin}/acp-wrapper --help 2>&1")
    assert_match "workingman-start", (bin/"workingman-start").read
  end
end

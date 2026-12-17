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
  version "0.1.3"

  # For the host scripts (service.sh, sbx-create.sh, sbx-rm.sh, check-ca.sh).
  # sbx, wsp and the 1Password CLI come from other taps and casks: see caveats.
  depends_on "jq"
  uses_from_macos "curl"

  on_macos do
    on_arm do
      url "https://github.com/slimslenderslacks/workingman/releases/download/v0.1.3/workingman_0.1.3_darwin_arm64.tar.gz"
      sha256 "f94ed5c69f9d6cac095bb777d69c1d3f885eaf3e2495bbdae2f404b9f8a8e383"
    end
    on_intel do
      url "https://github.com/slimslenderslacks/workingman/releases/download/v0.1.3/workingman_0.1.3_darwin_amd64.tar.gz"
      sha256 "479f201c5b4af947d99e00bb6138f00e94ae94a942c0efb9e2ab145337050707"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/slimslenderslacks/workingman/releases/download/v0.1.3/workingman_0.1.3_linux_arm64.tar.gz"
      sha256 "58464436101b723b051f0392d6ec61ecd2a9ab1c082ec581c3cd00eea3a566b7"
    end
    on_intel do
      url "https://github.com/slimslenderslacks/workingman/releases/download/v0.1.3/workingman_0.1.3_linux_amd64.tar.gz"
      sha256 "4f20d5e1261d461b35dbdaa0345e468d87a7ecebb24323259c595d47db2e1aee"
    end
  end

  def install
    bin.install "orch", "acp-wrapper", "post-office", "op-read"

    # The scripts keep their own names in libexec, where they find each other
    # (they resolve their directory through symlinks), and are linked into bin
    # with the names in the service.sh header. ssh-agent-helper.sh is sourced
    # by service.sh, not run, so it gets no bin link.
    scripts = %w[service check-signing check-ca sbx-create sbx-rm]
    libexec.install scripts.map { |s| "#{s}.sh" }, "ssh-agent-helper.sh"
    scripts.each { |s| bin.install_symlink libexec/"#{s}.sh" => "workingman-#{s}" }

    pkgshare.install "examples"
  end

  def caveats
    <<~EOS
      workingman also needs Docker Sandboxes (sbx), wsp, the GitHub CLI, the
      standalone-codemode MCP gateway and the 1Password CLI:

        brew install docker/tap/sbx jganoff/tap/wsp gh
        brew install slimslenderslacks/tap/standalone-codemode
        brew install --cask 1password-cli

      Record the signing-key references once, then start the service, which
      runs the private ssh-agent, post-office and `orch daemon` under launchd:

        orch setup --ssh-key-ref 'op://<vault>/<item>/private key?ssh-format=openssh'
        brew services start workingman

      Attach with `orch tui` (or `orch gui`).

      Example project and task files: #{opt_pkgshare}/examples
      Service log: #{var}/log/workingman/workingman.log
    EOS
  end

  service do
    run [opt_libexec/"service.sh"]
    keep_alive true
    # service.sh exits when orch daemon does; don't spin on a broken setup.
    throttle_interval 10
    # SIGTERM stops orch daemon and post-office; blocked post-office tool
    # calls end within the max wait (50s), so let them finish.
    stop_timeout 60
    working_dir Dir.home
    log_path var/"log/workingman/workingman.log"
    error_log_path var/"log/workingman/workingman.log"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/orch version")
    # post-office exits 2 after printing its usage.
    assert_match "-listen", shell_output("#{bin}/post-office --help 2>&1", 2)
    assert_match "-session-id", shell_output("#{bin}/acp-wrapper --help 2>&1")
    assert_match "workingman-service", (bin/"workingman-service").read
  end
end

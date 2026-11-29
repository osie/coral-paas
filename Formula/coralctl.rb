class Coralctl < Formula
  desc "Operator CLI for Coral, managed databases and Kubernetes on OpenStack"
  homepage "https://github.com/osie/coral-paas"
  version "0.9.18"
  license :cannot_represent

  on_macos do
    on_arm do
      url "https://github.com/osie/coral-paas/releases/download/v0.9.18/coralctl-darwin-arm64"
      sha256 "e3f903300966190f7d1f60d0fb2ddf672ed383a88efa68eb4a8e4b7f16c3140d"
    end
    on_intel do
      url "https://github.com/osie/coral-paas/releases/download/v0.9.18/coralctl-darwin-amd64"
      sha256 "c80e16d16f4a64746c651b1befb63e70c4048f68a356a61596f657c73325bd6e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/osie/coral-paas/releases/download/v0.9.18/coralctl-linux-arm64"
      sha256 "6b801e333d21b26037cf8202db9f3ffe8dd552ec3bb38442fe63787d71964d67"
    end
    on_intel do
      url "https://github.com/osie/coral-paas/releases/download/v0.9.18/coralctl-linux-amd64"
      sha256 "82c4f397191368996b57e170028578436c8b952ba09e8a8ffd26147b9eb9eb9f"
    end
  end

  def install
    binary = Dir["coralctl-*"].first
    chmod 0755, binary
    bin.install binary => "coralctl"
    generate_completions_from_executable(bin/"coralctl", "completion")
  end

  test do
    assert_match "coralctl v#{version} ", shell_output("#{bin}/coralctl version")
    assert_match "helm", shell_output("#{bin}/coralctl version --check")
  end
end

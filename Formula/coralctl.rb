class Coralctl < Formula
  desc "Operator CLI for Coral, managed databases and Kubernetes on OpenStack"
  homepage "https://github.com/osie/coral-paas"
  version "0.10.3"
  license :cannot_represent

  on_macos do
    on_arm do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.3/coralctl-darwin-arm64"
      sha256 "f12a485a37562e091f7482b8614575ea919c0b4f0c33b33f22ea96c0e3211205"
    end
    on_intel do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.3/coralctl-darwin-amd64"
      sha256 "2075cf50492f57e68ab92a877cda06de43e5c7febd61fd9da83d45c72aba0a49"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.3/coralctl-linux-arm64"
      sha256 "b338b499e49d1aa20e2765c73f63df5e4dcdcafb86640bcf2f6660b30aacbaaf"
    end
    on_intel do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.3/coralctl-linux-amd64"
      sha256 "84fdd23dd55902c80cfa71b2c517d1e70d2e9f5dbf3fc9814623f7d444a19eca"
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

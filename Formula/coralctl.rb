class Coralctl < Formula
  desc "Operator CLI for Coral, managed databases and Kubernetes on OpenStack"
  homepage "https://github.com/osie/coral-paas"
  version "0.10.0"
  license :cannot_represent

  on_macos do
    on_arm do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.0/coralctl-darwin-arm64"
      sha256 "01549a7c7434bbe02ae1de5ce05d05e96170b521252771298b3645a5ff998dd3"
    end
    on_intel do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.0/coralctl-darwin-amd64"
      sha256 "faf992d6cea9726945be3e7f024835ee74e5ff6487023c9db7359e16e3745415"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.0/coralctl-linux-arm64"
      sha256 "521d0d1dfeff56453c78afd9767da76ab7d14e46c0377bc7ad03826d94b66492"
    end
    on_intel do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.0/coralctl-linux-amd64"
      sha256 "70cad53fc81956919b979a63187a95017ca525b65b1f5b43b6f6e1b3eef2ab53"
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

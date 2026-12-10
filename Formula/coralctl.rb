class Coralctl < Formula
  desc "Operator CLI for Coral, managed databases and Kubernetes on OpenStack"
  homepage "https://github.com/osie/coral-paas"
  version "0.10.4"
  license :cannot_represent

  on_macos do
    on_arm do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.4/coralctl-darwin-arm64"
      sha256 "4552464aa68dc5de1f32de04df8366fa993738ab642b6f53421ceac77362064c"
    end
    on_intel do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.4/coralctl-darwin-amd64"
      sha256 "8116ea15285a8cd6620c98c12eb4e5425c4d40a16dd7c1e365cef0fe4adec890"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.4/coralctl-linux-arm64"
      sha256 "381f22bbea66b076bb7cae2fff40221073df0a5544434a857e70927e071b3e01"
    end
    on_intel do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.4/coralctl-linux-amd64"
      sha256 "a34302bc38fabffd7e4982209357a02214b518897214f6f8c74a499cc8d2a4b2"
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

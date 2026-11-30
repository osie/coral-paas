class Coralctl < Formula
  desc "Operator CLI for Coral, managed databases and Kubernetes on OpenStack"
  homepage "https://github.com/osie/coral-paas"
  version "0.10.1"
  license :cannot_represent

  on_macos do
    on_arm do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.1/coralctl-darwin-arm64"
      sha256 "f99f80f5a6f13810a0558b3f0dd9347002207caea761bce94e05a7d24f1d2bfb"
    end
    on_intel do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.1/coralctl-darwin-amd64"
      sha256 "8b0f243700d44e8df7e2fe5ec4762ba7f48ebfbbadfaae625dc31eb6c501ee6a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.1/coralctl-linux-arm64"
      sha256 "c62538cec17eaf4ecf5f9d814cec8d5103134dd29dc878ef917320c19901ae6a"
    end
    on_intel do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.1/coralctl-linux-amd64"
      sha256 "c955fef9c888eea9f0eba503393d4d12c02d1874a3a78213ede1d8b2613488a3"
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

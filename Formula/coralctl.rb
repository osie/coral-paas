class Coralctl < Formula
  desc "Operator CLI for Coral, managed databases and Kubernetes on OpenStack"
  homepage "https://github.com/osie/coral-paas"
  version "0.10.2"
  license :cannot_represent

  on_macos do
    on_arm do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.2/coralctl-darwin-arm64"
      sha256 "2cd59fefc3a18b6c5a7dccc02fbb6d37c10fb64836731f38d70bcbb9c87b9e3a"
    end
    on_intel do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.2/coralctl-darwin-amd64"
      sha256 "782320262619d2f928885729d9b7eca69831d5cc049ff37ea825a0726c341ece"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.2/coralctl-linux-arm64"
      sha256 "f1d7c4dccd8fcfe104a002ea713cffb206a57e6b6e16de31f90e013d961bdac3"
    end
    on_intel do
      url "https://github.com/osie/coral-paas/releases/download/v0.10.2/coralctl-linux-amd64"
      sha256 "b434b0f7e2fa9d2258b8c41e914829aed87f3e1700ec457222b0930722ccc376"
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

class Pelt < Formula
  desc "POSIX shell written in wolf"
  homepage "https://github.com/wolffe-lang/pelt"
  license "GPL-3.0-or-later"
  version "0.2.0"

  # Use the upstream executable built with its pinned toolchain.
  on_macos do
    depends_on macos: :sequoia

    on_arm do
      url "https://github.com/wolffe-lang/pelt/releases/download/v0.2.0/pelt-0.2.0-aarch64-apple-darwin.tar.gz"
      sha256 "30e57e8c43b2a1dc40da992b0ca3e7f6f98ef223d4756ae09e936ffa39a1027d"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/wolffe-lang/pelt/releases/download/v0.2.0/pelt-0.2.0-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "7b7bb8b4bb6753d26ed2fce0c78c48afa6021bb87fdef25de05570fe5309fe90"
    end
  end

  def install
    bin.install "pelt"
    doc.install "BUILD.json", "README.md", "CHANGELOG.md", "wolf-toolchain.toml", "LICENSE"
  end

  test do
    assert_equal "pelt #{version}\n", shell_output("#{bin}/pelt --version")
    assert_equal "hello, pelt\n", shell_output("#{bin}/pelt -c 'printf \"%s\\n\" \"hello, pelt\"'")
  end
end

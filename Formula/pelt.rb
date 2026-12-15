class Pelt < Formula
  desc "POSIX shell written in wolf"
  homepage "https://github.com/wolffe-lang/pelt"
  license "GPL-3.0-or-later"
  version "0.1.0"

  # Use the upstream executable built with its pinned toolchain.
  on_macos do
    depends_on macos: :sequoia

    on_arm do
      url "https://github.com/wolffe-lang/pelt/releases/download/v0.1.0/pelt-0.1.0-aarch64-apple-darwin.tar.gz"
      sha256 "be0f4d75cf8993a783fb9e3428df9de9eaaab45ea495b734f2b7cd62b2afe652"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/wolffe-lang/pelt/releases/download/v0.1.0/pelt-0.1.0-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "08522652ab59f05579a3ceb6bbdf2f79791e0d5ad4820bc4f1d4c6ac21b76cf3"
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

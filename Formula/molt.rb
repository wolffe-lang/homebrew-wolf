class Molt < Formula
  desc "Stream editor written in wolf"
  homepage "https://github.com/wolffe-lang/molt"
  license "GPL-3.0-or-later"
  version "0.1.1"

  # Use the upstream executable built with its pinned toolchain.
  on_macos do
    depends_on macos: :sequoia

    on_arm do
      url "https://github.com/wolffe-lang/molt/releases/download/v0.1.1/molt-0.1.1-aarch64-apple-darwin.tar.gz"
      sha256 "6b4be1e1a5aedd81f2ac36032e86d5680e5416c7813b54adcb0872b7d345090a"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/wolffe-lang/molt/releases/download/v0.1.1/molt-0.1.1-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "1d70b80bf8a44a96bec7036544537972a975fa88bc6dabd03626d7a49f72dc0b"
    end
  end

  def install
    bin.install "molt"
    doc.install "BUILD.json", "README.md", "CHANGELOG.md", "wolf-toolchain.toml", "LICENSE"
  end

  test do
    assert_equal "molt #{version}\n", shell_output("#{bin}/molt --version")
    (testpath/"input.txt").write "old\nkeep\nold again\n"
    assert_equal "new\nkeep\nnew again\n", shell_output("#{bin}/molt 's/^old/new/' input.txt")
  end
end

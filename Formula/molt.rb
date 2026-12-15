class Molt < Formula
  desc "Stream editor written in wolf"
  homepage "https://github.com/wolffe-lang/molt"
  license "GPL-3.0-or-later"
  version "0.1.0"

  # Use the upstream executable built with its pinned toolchain.
  on_macos do
    depends_on macos: :sequoia

    on_arm do
      url "https://github.com/wolffe-lang/molt/releases/download/v0.1.0/molt-0.1.0-aarch64-apple-darwin.tar.gz"
      sha256 "7565f5fe7001bf10e396af8f80fd2c91bfed197f07a68858673856e2ee6a9ce7"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/wolffe-lang/molt/releases/download/v0.1.0/molt-0.1.0-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "3d0643c7365be79779be14e9d23719eac94c1a61f5fe73dd130d5735df79ae5b"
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

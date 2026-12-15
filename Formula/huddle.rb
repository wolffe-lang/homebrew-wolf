class Huddle < Formula
  desc "Gzip-compatible compression and decompression written in wolf"
  homepage "https://github.com/wolffe-lang/huddle"
  license "GPL-3.0-or-later"
  version "0.1.0"

  # Use the upstream executable built with its pinned toolchain.
  on_macos do
    depends_on macos: :sequoia

    on_arm do
      url "https://github.com/wolffe-lang/huddle/releases/download/v0.1.0/huddle-0.1.0-aarch64-apple-darwin.tar.gz"
      sha256 "3a1d2a3eeb7be891077a1b97bc255fada97b7615ab007cb9ca8181aec0572974"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/wolffe-lang/huddle/releases/download/v0.1.0/huddle-0.1.0-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "4c615c1d144cba7d08441634a94af581062ba53befa4efad511b50e510e099d4"
    end
  end

  def install
    bin.install "huddle"
    doc.install "BUILD.json", "README.md", "CHANGELOG.md", "wolf-toolchain.toml", "LICENSE", "LICENSE-TRAINING-DATA"
  end

  test do
    assert_equal "huddle #{version}\n", shell_output("#{bin}/huddle --version")
    text = "huddle compression round trip\n" * 64
    (testpath/"input.txt").write text
    system bin/"huddle", "-n", "-k", "input.txt"
    system bin/"huddle", "-t", "input.txt.gz"
    assert_equal text, shell_output("#{bin}/huddle -d -c input.txt.gz")
  end
end

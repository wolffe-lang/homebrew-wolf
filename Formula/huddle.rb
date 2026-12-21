class Huddle < Formula
  desc "Gzip-compatible compression and decompression written in wolf"
  homepage "https://github.com/wolffe-lang/huddle"
  license "GPL-3.0-or-later"
  version "0.1.1"

  # Use the upstream executable built with its pinned toolchain.
  on_macos do
    depends_on macos: :sequoia

    on_arm do
      url "https://github.com/wolffe-lang/huddle/releases/download/v0.1.1/huddle-0.1.1-aarch64-apple-darwin.tar.gz"
      sha256 "a42a410190858d6bdb13426a31be0ab10e2fc64267fb66012760c2c90de6b9bf"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/wolffe-lang/huddle/releases/download/v0.1.1/huddle-0.1.1-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "6f7ef2d481393ac3dd6a764f72611d80fbc45eaacf04793fc87d84b3e74df43c"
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

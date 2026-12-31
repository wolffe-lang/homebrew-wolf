class Huddle < Formula
  desc "Gzip-compatible compression and decompression written in wolf"
  homepage "https://github.com/wolffe-lang/huddle"
  license "GPL-3.0-or-later"
  version "0.1.2"

  # Use the upstream executable built with its pinned toolchain.
  on_macos do
    depends_on macos: :sequoia

    on_arm do
      url "https://github.com/wolffe-lang/huddle/releases/download/v0.1.2/huddle-0.1.2-aarch64-apple-darwin.tar.gz"
      sha256 "5044ac266f070861536a29ab66e2cc0e7e6799dd106bf7a503d7d758e15e74ad"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/wolffe-lang/huddle/releases/download/v0.1.2/huddle-0.1.2-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "358eca624696c52efadfd1482ddffd243625654f6ead9e911d27d9fc734bf90d"
    end
  end

  def install
    bin.install "huddle"
    doc.install "BUILD.json", "README.md", "CHANGELOG.md", "wolf-toolchain.toml", "LICENSE", "LICENSE-TRAINING-DATA", "THIRD-PARTY-NOTICES"
  end

  test do
    assert_equal "huddle #{version}", shell_output("#{bin}/huddle --version").lines.first.chomp
    text = "huddle compression round trip\n" * 64
    (testpath/"input.txt").write text
    system bin/"huddle", "-n", "-k", "input.txt"
    system bin/"huddle", "-t", "input.txt.gz"
    assert_equal text, shell_output("#{bin}/huddle -d -c input.txt.gz")
  end
end

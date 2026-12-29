class Wolf < Formula
  desc "Compiled systems language whose compiler infers memory regions"
  homepage "https://github.com/wolffe-lang/wolf-lang"
  # A git source, not the release tarball, and D57 is the whole reason.
  # `wolf --version` is stamped by the BUILDER: `cargo xtask dist` reads
  # HEAD's short sha and the tags pointing at it, and grants the bare
  # version only when `v<version>` is one of them. An archive tarball has
  # no .git, so a build from one answers `0.2.6+dev.unknown` — a binary
  # that cannot say which compiler it is. Homebrew stages a real .git for
  # a tagged git url, so this build tells the truth.
  url "https://github.com/wolffe-lang/wolf-lang.git",
      using:    :git,
      tag:      "v0.2.49",
      revision: "3ef6edd09ecc9867c3df86565f6fb2e0f269da89"
  license "GPL-3.0-or-later"
  revision 1
  head "https://github.com/wolffe-lang/wolf-lang.git", branch: "trunk"

  depends_on "python@3.14" => :build
  depends_on "rust" => :build

  # 0.2.27 (s204, ruling #59): the release ships wolf-std as `std/` beside
  # the binary, at the commit `crates/wolf_driver/STD-PIN` names, and
  # `cargo xtask dist` stages it. Left alone, dist fetches that commit
  # itself; handed a checkout through WOLF_DIST_STD_SRC it stages that
  # one instead and refuses it unless its HEAD is the pin. The resource
  # is that checkout, so Homebrew downloads and caches the std like any
  # other source, and a pin that moved without this revision moving
  # fails the build by name rather than shipping another std.
  resource "wolf-std" do
    url "https://github.com/wolffe-lang/wolf-std.git",
        using:    :git,
        revision: "20e8daba49745fa56d92bfd3d6a3c76de0457f4d"
  end

  def install
    # Distribution notices use tomllib. Use the build dependency, not system Python.
    ENV.prepend_path "PATH", Formula["python@3.14"].opt_libexec/"bin"
    std_src = buildpath/"wolf-std-src"
    resource("wolf-std").stage(std_src)
    ENV["WOLF_DIST_STD_SRC"] = std_src

    # The pinned release's archive inventory is stricter than a source
    # build with Homebrew's Rust. Remove this when moving to 0.2.50.
    unless build.head?
      inreplace "xtask/src/main.rs", "    if !notices(&check) {",
               "    if notices_required() && !notices(&check) {"
    end

    # The only build that stamps. It also stages the files that must
    # travel together and smoke-tests the staged tree by compiling and
    # running corpus/hello.lu out of it, and a `use std.env` program
    # against the staged std/ with no std configured.
    system "cargo", "xtask", "dist"

    triple = Utils.safe_popen_read("rustc", "-vV")[/^host: (.+)$/, 1]
    staged = buildpath/"target/dist/wolf-#{version}-#{triple}"

    # `wolf` looks for libwolf_rt.a strictly beside the running binary
    # (std::env::current_exe, no PATH fallback) and for the C importer
    # worker beside it or on PATH. A symlink in bin does NOT do it: on
    # macOS current_exe returns the symlink, the lookup misses, and
    # `wolf build` fails with "libwolf_rt.a not found next to the `wolf`
    # binary" — measured. The exec script replaces the process image, so
    # current_exe is the real libexec path on every host.
    libexec.install staged/"wolf", staged/"wolf-cimport-worker", staged/"libwolf_rt.a"
    # 0.2.24 (kw12): the freestanding runtime, libwolf_rt_none.a, also lives
    # beside the binary, where `wolf build --target x86_64-unknown-none`
    # looks for it. `cargo xtask dist` stages it only when the toolchain has
    # the x86_64-unknown-none target; Homebrew's rust has none, so dist
    # skips it loudly and a hosted install is unchanged.
    rt_none = staged/"libwolf_rt_none.a"
    libexec.install rt_none if rt_none.exist?
    # 0.2.27 (s204): the standard library, `std/` with its STD-REV and
    # licenses, beside the real binary. That directory is wolf's default
    # std root (after --std-root, WOLF_STD and a wolf.pkg `std`
    # dependency), found from current_exe like the runtime, so it has to
    # sit in libexec with the binary and not in share.
    libexec.install staged/"std"
    bin.write_exec_script libexec/"wolf"

    # The man page and the three completion files (#250, s140). `cargo
    # xtask dist` stages them beside the binary, and it does not hand-keep
    # them: it RUNS the wolf that just built (`wolf --man`, `wolf
    # --completions <shell>`) and writes what it prints, so they cannot
    # drift from the verb table they describe. The dist step above has
    # already failed the build if any of the four came out empty.
    #
    # These go to Homebrew's own directories rather than anywhere the
    # formula picks, so `fish`, `bash` and `zsh` find them the way they
    # find every other package's. The bash file is renamed to the command
    # name because bash-completion looks the file up by it; the fish and
    # zsh files already carry the names their loaders expect.
    man1.install staged/"wolf.1"
    fish_completion.install staged/"wolf.fish"
    zsh_completion.install staged/"_wolf"
    bash_completion.install staged/"wolf.bash" => "wolf"

    doc.install "README.md"
    doc.install staged/"RUNTIME-NOTICES", staged/"THIRD-PARTY-NOTICES"
    start_notices = staged/"START-FILE-NOTICES"
    doc.install start_notices if start_notices.exist?
    # The runtime library carries a linking exception: programs compiled
    # with wolf are yours, under any license you choose.
    doc.install "crates/wolf_rt/LICENSE-EXCEPTION"
  end

  def caveats
    <<~EOS
      First program:

        printf 'fn main() {\\n  print("hello, wolf")\\n}\\n' > hello.lu
        wolf run hello.lu

      `wolf --version` tells the truth about the build it names (D57):
      a release build prints the bare version and its pin, and anything
      else carries a `+dev` suffix.

      The bundled notices describe the official release's Rust; a local build uses your own Rust's libraries.

      Native codegen (`wolf build` / `wolf run`) serves macOS arm64 and
      linux x86-64 today. Elsewhere the native tier refuses BY NAME and
      the checked tier still runs your program:

        wolf test hello.lu

      The per-host ledger:
        https://github.com/wolffe-lang/wolf-lang/blob/v#{version}/docs/platforms.md
    EOS
  end

  test do
    # The man page and the completions are INSTALLED, not merely staged
    # (#250). `brew test` runs against the finished keg, so these paths
    # are the ones a user's shell reads, and this is the only assertion
    # that would notice the install block losing one — which is how the
    # maintainer met the gap, as fish completing `wolf bui<tab>` to
    # something else.
    assert_path_exists doc/"RUNTIME-NOTICES"
    assert_path_exists doc/"THIRD-PARTY-NOTICES"
    assert_path_exists man1/"wolf.1"
    man = (man1/"wolf.1").read
    assert_match(/\.TH/, man)
    assert_match "wolf", man
    assert_path_exists fish_completion/"wolf.fish"
    assert_path_exists zsh_completion/"_wolf"
    assert_path_exists bash_completion/"wolf"

    # And the fish file is fish, not bytes with the right name. fish is
    # not a dependency of this formula, so this asserts only where it is
    # already on the box.
    system "fish", "-n", fish_completion/"wolf.fish" if which("fish")

    # The assertion that separates a package from a tarball with
    # ceremony: the bare version, no `+dev`, and a pin.
    out = shell_output("#{bin}/wolf --version")
    assert_equal "wolf #{version} (wolfgang, pin 3ef6edd)", out.lines.first.chomp
    refute_match(/\+dev/, out)
    puts out.lines.first

    (testpath/"hello.lu").write <<~WOLF
      fn main() {
        print("hello, wolf")
      }
    WOLF

    # `wolf build` needs libwolf_rt.a beside the real binary — this is
    # what the exec script exists for. On a host the native tier does not
    # serve, the driver refuses by name with exit 2 and the checked tier
    # runs the same program; both are a working install, and a silent
    # skip would not be.
    # 0.2.27 (s204): the installed std is the default root. `use std.env`
    # resolves with nothing configured, on the checked machine (which
    # answers on every host) and through `wolf run` where the native tier
    # is served. Before 0.2.27 both were E0301.
    assert_path_exists libexec/"std/STD-REV"
    assert_match(/\A[0-9a-f]{40}\n\z/, (libexec/"std/STD-REV").read)
    (testpath/"e").mkpath
    (testpath/"e/main.lu").write <<~WOLF
      use std.env

      fn main() -> !int {
          print("{env.has("BREW_TEST_NEVER_SET")}")
          0
      }
    WOLF
    with_env("WOLF_STD" => nil) do
      rec = JSON.parse(shell_output("#{bin}/wolf conform-run e/main.lu --checked --json"))
      assert_equal "exit(0)", rec["verdict"]
      assert_equal "false\n", rec["stdout_inline"]
      if quiet_system(bin/"wolf", "build", "e/main.lu", "-o", testpath/"e/env")
        assert_equal "false", shell_output(testpath/"e/env").chomp
        assert_equal "false", shell_output("#{bin}/wolf run e/main.lu").chomp
      end
    end

    if quiet_system(bin/"wolf", "build", "hello.lu", "-o", testpath/"hello")
      assert_equal "hello, wolf", shell_output(testpath/"hello").chomp
    else
      refusal = shell_output("#{bin}/wolf build hello.lu -o #{testpath}/hello 2>&1", 2)
      assert_match "this host cannot run the native tier", refusal
      # `wolf run --checked` refuses on an unserved host too — measured on
      # linux/aarch64. `wolf test` is the checked-tier entry point that
      # actually runs the program there, which is what xtask dist's own
      # smoke degrades to.
      assert_match "1 passed", shell_output("#{bin}/wolf test hello.lu")
    end
  end
end

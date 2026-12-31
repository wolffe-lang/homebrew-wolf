class Lobo < Formula
  desc "Web server written in wolf: nginx-compatible configs, prefork workers"
  homepage "https://github.com/wolffe-lang/lobo"
  license "GPL-3.0-or-later"
  version "0.1.10"

  # A PREBUILT archive, and that is the considered choice, not a shortcut.
  # lobo is written in wolf. Its release build checks `wolf --version`
  # against the exact compiler identity in `wolf-toolchain.toml`, so a
  # source formula using the moving `wolf` formula would break as soon
  # as their pins differ. This archive is built from lobo's pinned
  # toolchain and is the same artifact tested by its release workflow.
  on_macos do
    depends_on macos: :tahoe

    on_arm do
      url "https://github.com/wolffe-lang/lobo/releases/download/v0.1.10/lobo-0.1.10-aarch64-apple-darwin.tar.gz"
      sha256 "8de1f2d9abaaba1ac06b7b2c5b50435b642418fdf92c2bb857731cec861a1715"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/wolffe-lang/lobo/releases/download/v0.1.10/lobo-0.1.10-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "ebb72b8ad53597f1891ce72333e9b50ac7fba8648eaa560d7190e2ad2253f15c"
    end
  end

  def install
    # One static binary — the wolf runtime is linked in, so nothing needs
    # to sit beside it (unlike `wolf` itself, which hunts libwolf_rt.a
    # next to current_exe).
    bin.install "lobo"

    # The stock tree is a TEMPLATE, not a live prefix: lobo takes `-p`
    # like nginx, and its config's paths are relative to it (logs/,
    # html/). pkgshare is read-only, so the caveats show how to make a
    # working copy rather than pretending to a service layout 0.1.0 does
    # not have yet.
    pkgshare.install "conf", "html"
    doc.install "BUILD", "GETTING-STARTED.md", "README.md", "CHANGELOG.md", "THIRD-PARTY-NOTICES"
    doc.install Dir["docs/*"]
  end

  def caveats
    <<~EOS
      lobo takes a prefix like nginx does, and the stock config's paths are
      relative to it. Make a working copy and run from it:

        mkdir -p ~/lobo && cd ~/lobo
        cp -R #{opt_pkgshare}/conf #{opt_pkgshare}/html .
        mkdir -p logs
        lobo -c conf/lobo.conf serve     # serves html/ on 127.0.0.1:8080
        lobo -s stop -c conf/lobo.conf

      `lobo -v` names the toolchain that built it; #{opt_prefix}/share/doc/lobo/BUILD records
      the same line, the source commit and the pins.

      Prebuilt for Apple Silicon on macOS 26 or newer and Linux x86-64
      with glibc 2.34 or newer.

      Before restarting after an upgrade, run `lobo -t -c conf/lobo.conf`.
      Since 0.1.6, a TCP `control` address must be loopback. Use a loopback
      address or `unix:<path>`. Since 0.1.7, a later server block's own
      `client_max_body_size` and `large_client_header_buffers` apply. Requests
      that 0.1.6 served can now return 413, 400 or 414. Since 0.1.8, a request
      with a carriage return inside a header value is a 400, and `lobo -t`
      refuses a number that does not fit in 64 bits. Since 0.1.9, lobo does not
      start with a setting that decides what a client may get and that it does
      not carry out: `return`, `if`, `rewrite`, `fastcgi_pass`, most forms of
      `try_files`, a location with a regular expression or inside another one.
      GETTING-STARTED.md says what to do. 0.1.10 repairs a fault on Linux:
      a client that sent several requests on one connection and left without
      reading could end the process that served it. Stop and start to load
      the new binary; reload alone keeps the old one running.
    EOS
  end

  test do
    # The provenance assertion: a release build names its toolchain and
    # carries no +dev suffix.
    #
    # `2>&1` is required, not incidental: lobo writes -v to STDERR because
    # nginx does, and matching nginx's stream behaviour is the compat
    # charter. A test that read stdout alone would compare against "" and
    # fail while the binary was working perfectly.
    out = shell_output("#{bin}/lobo -v 2>&1")
    assert_match "lobo/#{version} (built with wolf ", out
    refute_match(/\+dev/, out)

    # And it actually serves. A working prefix, a free port, one GET, and
    # the bytes compared against the page that shipped.
    port = free_port
    cp_r "#{pkgshare}/conf", testpath
    cp_r "#{pkgshare}/html", testpath
    (testpath/"logs").mkpath
    inreplace testpath/"conf/lobo.conf", "127.0.0.1:8080", "127.0.0.1:#{port}"

    # `serve` is a VERB, not a flag — lobo's own stock config documents it
    # (`./lobo -c conf/lobo.conf serve`). nginx's `-g "daemon off;"` is
    # accepted as an option but does not start the server, so a test
    # written from nginx habit gets a banner and a refused connection.
    pid = spawn bin/"lobo", "-p", testpath, "-c", "conf/lobo.conf", "serve"
    begin
      sleep 3
      served = shell_output("curl -sf http://127.0.0.1:#{port}/")
      assert_equal (testpath/"html/index.html").read, served
    ensure
      system bin/"lobo", "-p", testpath, "-c", "conf/lobo.conf", "-s", "stop"
      Process.kill("TERM", pid) rescue nil
      Process.wait(pid) rescue nil
    end
  end
end

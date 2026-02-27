class Auther < Formula
  desc "macOS Kerberos/LDAP menu bar app with native SwiftUI interface"
  homepage "https://github.com/HeroesLament/auther"
  url "https://github.com/HeroesLament/auther/archive/refs/tags/v0.1.2.tar.gz"
  sha256 "2f06cef2f998d30a326adceb88cb8a7645a641631ab129e713e6577159d6d002"
  license "MIT"

  depends_on "elixir" => :build
  depends_on :macos
  depends_on "erlang"

  # Requires rustc (install via https://rustup.rs)
  # Requires Xcode or Command Line Tools for Swift

  def install
    # Fetch hex + rebar
    system "mix", "local.hex", "--force"
    system "mix", "local.rebar", "--force"

    ENV["MIX_ENV"] = "prod"

    # Fetch deps
    system "mix", "deps.get", "--only", "prod"

    # Build the Swift binary outside the sandbox
    ENV["SWIFT_DETERMINISTIC_HASHING"] = "1"
    cd "deps/mgui_ex/swift" do
      system "swift", "build", "--disable-sandbox", "-c", "release"
    end
    # Copy built binary into priv
    mgui_priv = buildpath/"deps/mgui_ex/priv"
    mgui_priv.mkpath
    cp "deps/mgui_ex/swift/.build/release/MguiExRuntime", mgui_priv/"mgui_ex_runtime"

    # Build the release
    system "mix", "release", "--overwrite"

    # Install the release
    libexec.install Dir["_build/prod/rel/auther/*"]

    # Create the bin wrapper
    (bin/"auther").write_env_script(
      libexec/"bin/auther",
      RELEASE_COOKIE: "auther_homebrew_cookie",
      RELEASE_DISTRIBUTION: "none"
    )
  end

  def post_install
    (var/"auther").mkpath
  end

  def caveats
    <<~EOS
      Auther is a macOS Kerberos menu bar application.

      To start auther:
        auther start

      To run in the foreground:
        auther start_iex

      Note: Auther requires macOS with Kerberos configured
      in /etc/krb5.conf for your Active Directory domain.
    EOS
  end

  service do
    run [opt_bin/"auther", "start"]
    keep_alive true
    log_path var/"log/auther.log"
    error_log_path var/"log/auther.log"
  end

  test do
    assert_match "auther", shell_output("#{bin}/auther version")
  end
end

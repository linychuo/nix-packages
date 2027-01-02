pkgs:

let
  pname = "crypt";
  version = "0.3.12";

  # Official signed Linux deb for the same version. Only its web UI, fonts,
  # icon and desktop entry are used; the binary itself is built from source
  # below with a baseline x86-64 target.
  deb = pkgs.fetchurl {
    url = "https://anoma.ly/release/crypt/files/a743a07bd5f5dd488985fe92e1fc68158d236e1406745c6ed80896ae791ec66f/Crypt-linux-x64.deb";
    hash = "sha256-p0Oge9X13UiJhf6S4fxoFY0jbhQGdFxu2AiWrnkexm8=";
    curlOptsList = [
      "--http1.1"
      "--retry"
      "3"
    ];
  };

  cryptSrc = pkgs.fetchurl {
    url = "https://github.com/anomalyco/crypt/archive/refs/tags/v${version}.tar.gz";
    hash = "sha256-cvDfbliHV4wGenoba4a+lXpdx9bKLC+Ygei0LaczfMI=";
    curlOptsList = [
      "--http1.1"
      "--retry"
      "3"
    ];
  };

  # Pinned Blood toolchain used by Crypt v0.3.12.
  bloodBin = pkgs.fetchurl {
    url = "https://github.com/anomalyco/blood/releases/download/v0.0.27/blood-0.0.27-linux-x86_64.tar.gz";
    hash = "sha256-z47YQkt6a/KEJcNGS6n01MAFvQo8QkoU32Euzg4oh4o=";
    curlOptsList = [
      "--http1.1"
      "--retry"
      "3"
    ];
  };

  bloodSrc = pkgs.fetchurl {
    url = "https://github.com/anomalyco/blood/archive/refs/tags/v0.0.27.tar.gz";
    hash = "sha256-AVBZplSFSGjUzWb3nR/H7c7eak/S/2nwKJ9360CeVdQ=";
    curlOptsList = [
      "--http1.1"
      "--retry"
      "3"
    ];
  };

  wgpuZip = pkgs.fetchurl {
    url = "https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-x86_64-release.zip";
    hash = "sha256-laTZDAcQBamNA+qzSL6qawfhbrANHc25+DSPdeuX7Fo=";
    curlOptsList = [
      "--http1.1"
      "--retry"
      "3"
    ];
  };

  # Libraries linked into the app at build time.
  libs = with pkgs; [
    openssl
    sqlite
    wayland
    libxkbcommon
    libxcb
    harfbuzz
    fontconfig
    freetype
    dbus
    zlib
    libgcc
  ];

  # Libraries loaded with dlopen() at runtime (GTK/Secret Service, Vulkan,
  # notifications/sound, image previews, X11).
  runtimeLibs = with pkgs; [
    gtk3
    gdk-pixbuf
    glib
    libsecret
    vulkan-loader
    libGL
    libpulseaudio
    alsa-lib
    libX11
    libXrender
    libXext
    libXrandr
    libXi
    libXft
    dbus
    wayland
    libxkbcommon
    libxcb
    harfbuzz
    fontconfig
    freetype
  ];

  bins = with pkgs; [
    xdg-utils
    glib
    gtk3
  ];
in
pkgs.stdenv.mkDerivation {
  inherit pname version;

  src = cryptSrc;

  nativeBuildInputs = with pkgs; [
    clang
    lld
    binutils
    pkg-config
    unzip
    dpkg
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = libs;

  dontConfigure = true;

  buildPhase = ''
    runHook preBuild

    export HOME="$TMPDIR"

    # Stage the pinned Blood toolchain and its pkg/ tree.
    mkdir -p .toolchain/blood-0.0.27/bin .blood
    tar -xzf ${bloodBin} -C .toolchain/blood-0.0.27/bin
    chmod -R u+w .toolchain/blood-0.0.27/bin
    chmod +x .toolchain/blood-0.0.27/bin/blood
    autoPatchelf -- "$PWD/.toolchain/blood-0.0.27/bin"

    mkdir -p blood-src
    tar -xzf ${bloodSrc} -C blood-src
    cp -R blood-src/blood-0.0.27/pkg pkg

    # Patch the Blood http.Reader helpers required by Crypt's provider libs.
    sed -i 's|^pub fn http.Reader.consumed(r: http.Reader) -> u64 {|pub fn http.Reader.push_bytes(mut r: http.Reader, bytes: [u8]) { r.plain.push_bytes(bytes) }\npub fn http.Reader.plain_len(r: http.Reader) -> u64 { r.plain.len() }\npub fn http.Reader.plain_view(r: http.Reader) -> [u8] from { r } { r.plain.view_of() }\npub fn http.Reader.reserve_plain(mut r: http.Reader, cap: u64) { r.plain.reserve(cap) }\npub fn http.Reader.zeroize_plain(mut r: http.Reader) { r.plain.zeroize() }\npub fn http.Reader.reserve_body(mut r: http.Reader, cap: u64) { r.body.reserve(cap) }\npub fn http.Reader.zeroize_body(mut r: http.Reader) { r.body.zeroize() }\npub fn http.Reader.head_cloned(r: http.Reader) -> Option<http.ReplyHead> { r.head.clone() }\n\n&|' pkg/http/h1/fetch.blood

    cp -R pkg .toolchain/blood-0.0.27/pkg
    stamp="0.0.27-635fdfc3+r1:cf8ed8424b7a6bf28425c3464ba9f4d4c005bd0a3c424a14df612ece0e28878a:015059a654854868d4cd66f79d1fc7edcede6a4fd2ff69f0289f77eb409e55d4"
    printf '%s\n' "$stamp" > pkg/.stamp
    printf '%s\n' "$stamp" > .toolchain/blood-0.0.27/pkg/.stamp

    # Unpack wgpu-native headers and library.
    mkdir -p wgpu
    unzip -q ${wgpuZip} -d wgpu
    WGPU_INC="$(dirname "$(dirname "$(find wgpu -name webgpu.h -print -quit)")")"
    WGPU_LIB="$(dirname "$(find wgpu -name libwgpu_native.so -print -quit)")"

    # Baseline x86-64 build: no AVX/AVX2/BMI/FMA instructions.
    cat > "$TMPDIR/blood-cc" <<EOF
    #!/bin/sh
    exec ${pkgs.clang}/bin/clang -march=x86-64 -mno-avx -mno-avx2 -mno-bmi -mno-bmi2 -mno-fma -I$WGPU_INC -L$WGPU_LIB -I${pkgs.harfbuzz.dev}/include/harfbuzz -I${pkgs.freetype.dev}/include/freetype2 -I${pkgs.dbus.dev}/include/dbus-1.0 -I${pkgs.dbus.lib}/lib/dbus-1.0/include "\$@"
    EOF
    chmod +x "$TMPDIR/blood-cc"
    export BLOOD_CC="$TMPDIR/blood-cc"
    export BLOOD_CPU=generic
    export BLOOD_DIRECT_LD=0
    export BLOOD_NO_RELR=1

    ./scripts/build --release

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p deb
    dpkg-deb -x ${deb} deb

    WGPU_LIB="$(dirname "$(find wgpu -name libwgpu_native.so -print -quit)")"

    mkdir -p $out/bin $out/lib/crypt $out/share/applications
    mkdir -p $out/share/crypt $out/share/fonts $out/share/icons/hicolor/512x512/apps

    install -Dm755 out/blood-crypt $out/bin/.inbox-wrapped
    install -Dm644 "$WGPU_LIB/libwgpu_native.so" $out/lib/crypt/libwgpu_native.so

    cp -R deb/usr/share/crypt/web $out/share/crypt/
    cp -R deb/usr/share/fonts/inter $out/share/fonts/
    install -Dm644 deb/usr/share/icons/hicolor/512x512/apps/ly.anoma.inbox.png \
      $out/share/icons/hicolor/512x512/apps/ly.anoma.inbox.png

    sed 's|^Exec=/usr/bin/inbox|Exec=inbox|' \
      deb/usr/share/applications/ly.anoma.inbox.desktop \
      > $out/share/applications/ly.anoma.inbox.desktop

    makeWrapper $out/bin/.inbox-wrapped $out/bin/inbox \
      --prefix PATH : ${pkgs.lib.makeBinPath bins} \
      --set GDK_PIXBUF_MODULE_FILE "${pkgs.gdk-pixbuf}/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache" \
      --set GDK_PIXBUF_MODULEDIR "${pkgs.gdk-pixbuf}/lib/gdk-pixbuf-2.0/2.10.0/loaders" \
      --inherit-argv0
    ln -sf inbox $out/bin/inboxctl

    runHook postInstall
  '';

  appendRunpaths = pkgs.lib.splitString ":" (pkgs.lib.makeLibraryPath runtimeLibs);

  meta = with pkgs.lib; {
    description = "Local-first desktop email client";
    homepage = "https://github.com/anomalyco/crypt";
    license = licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "inbox";
  };
}

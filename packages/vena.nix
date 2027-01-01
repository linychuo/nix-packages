pkgs:

let
  pname = "vena";
  version = "0.1.1";

  # Tarball published by .github/workflows/release.yml in linychuo/vena.
  # The Nix package wraps it with nixpkgs' mihomo and Nix library paths.
  src = pkgs.fetchzip {
    url = "https://github.com/linychuo/vena/releases/download/v${version}/vena-${version}-linux-x86_64.tar.gz";
    hash = "sha256-Kpq8o0DoABLrgYB922TFimx5AbGGoHt93rIaaG307J0=";
    extension = "tar.gz";
    # GitHub's release CDN can stall on HTTP/2 from some networks.
    curlOptsList = [ "--http1.1" "--retry" "3" ];
  };

  libs = with pkgs; [
    gtk3
    libayatana-appindicator
    libX11
    libxcb
    wayland
    libxkbcommon
    freetype
    harfbuzz
    fontconfig
    vulkan-loader
    glib
    cairo
    pango
    gdk-pixbuf
    dbus
  ];
in
pkgs.stdenv.mkDerivation {
  inherit pname version;
  inherit src;

  nativeBuildInputs = with pkgs; [
    autoPatchelfHook
  ];

  buildInputs = libs;

  dontUnpack = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/lib $out/share/icons/hicolor/scalable/apps
    install -Dm755 ${src}/bin/.vena-unwrapped $out/bin/.vena-unwrapped
    install -Dm755 ${src}/bin/vena-tray $out/bin/vena-tray
    install -Dm644 ${src}/lib/libwgpu_native.so $out/lib/libwgpu_native.so
    install -Dm644 ${src}/share/icons/hicolor/scalable/apps/vena.svg \
      $out/share/icons/hicolor/scalable/apps/vena.svg

    cat > $out/bin/vena <<EOF
    #!/bin/sh
    HERE="\$(CDPATH= cd -- "\$(dirname -- "\$0")" && pwd)"
    if [ -n "\$LD_LIBRARY_PATH" ]; then
      export LD_LIBRARY_PATH="\$HERE/../lib:\$LD_LIBRARY_PATH"
    else
      export LD_LIBRARY_PATH="\$HERE/../lib"
    fi
    export VENA_TRAY="\$HERE/vena-tray"
    export VENA_BIN="\$HERE/vena"
    export VENA_ICON="\$HERE/../share/icons/hicolor/scalable/apps/vena.svg"
    export MIHOMO_BIN="${pkgs.mihomo}/bin/mihomo"
    exec "\$HERE/.vena-unwrapped" "\$@"
    EOF
    chmod 0755 $out/bin/vena

    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "Desktop proxy client for mihomo (Blood pkg/ui)";
    homepage = "https://github.com/linychuo/vena";
    platforms = [ "x86_64-linux" ];
    mainProgram = "vena";
  };
}

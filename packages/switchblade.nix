pkgs:

let
  pname = "switchblade";
  version = "0.1.39";

  # The binary dlopens Vulkan/EGL/dbus at runtime, and links the rest below.
  # Keeping them in `buildInputs` lets autoPatchelf resolve the NEEDED entries;
  # `appendRunpaths` adds their lib dirs as RUNPATH so the dlopen'd ones work.
  libs = with pkgs; [
    cairo
    libpng
    harfbuzz
    fontconfig
    freetype
    libxkbcommon
    wayland
    libxcb
    vulkan-loader
    mesa
    dbus
    libnotify
  ];

  # External helpers the launcher calls: gtk-launch / xdg-open / dbus-send /
  # systemctl / systemd-run / kill. They are prepended to PATH by the wrapper.
  bins = with pkgs; [
    glib
    gtk3
    dbus
    systemd
    xdg-utils
    procps
  ];
in
pkgs.stdenv.mkDerivation {
  inherit pname version;

  src = pkgs.fetchurl {
    url = "https://github.com/anomalyco/switchblade/releases/download/v${version}/switchblade-${version}-linux-x64";
    hash = "sha256-Lte+mcKUgp1ZI4sNq8N1/IpOixHApu40MXCGlWG+AQ4=";
  };

  icon = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/anomalyco/switchblade/v${version}/site/icon-512.png";
    sha256 = "sha256-HUdLZgGhnHLVEECzMqhS6+5Gi8AZT8DIBGzLHiJslAo=";
  };

  nativeBuildInputs = with pkgs; [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = libs;

  dontUnpack = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    mkdir -p $out/share/applications
    mkdir -p $out/share/icons/hicolor/512x512/apps

    install -Dm755 $src $out/bin/switchblade
    install -Dm644 $icon $out/share/icons/hicolor/512x512/apps/switchblade.png

    cat > $out/share/applications/switchblade.desktop <<EOF
    [Desktop Entry]
    Type=Application
    Name=Switchblade
    Comment=Fast native launcher
    Exec=switchblade %u
    Icon=switchblade
    Terminal=false
    Categories=Utility;
    MimeType=x-scheme-handler/switchblade;
    StartupNotify=false
    StartupWMClass=switchblade
    EOF

    runHook postInstall
  '';

  postInstall = ''
    mv $out/bin/switchblade $out/bin/.switchblade-wrapped
    makeWrapper $out/bin/.switchblade-wrapped $out/bin/switchblade \
      --prefix PATH : ${pkgs.lib.makeBinPath bins}
  '';

  # The Vulkan/EGL/dbus/notify libraries are dlopen'd, so they are not in the
  # binary's NEEDED list. Append their lib dirs to RUNPATH as well. Unlike
  # LD_LIBRARY_PATH, RUNPATH is not inherited by the apps the launcher starts.
  appendRunpaths = pkgs.lib.splitString ":" (pkgs.lib.makeLibraryPath libs);

  meta = with pkgs.lib; {
    description = "Native keyboard launcher for apps, files and clipboard";
    homepage = "https://github.com/anomalyco/switchblade";
    license = licenses.mit;
    platforms = platforms.linux;
    mainProgram = "switchblade";
  };
}

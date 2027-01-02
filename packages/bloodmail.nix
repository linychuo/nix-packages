pkgs:

let
  pname = "bloodmail";
  version = "1.6.3";

  # NEEDED entries plus libraries loaded with dlopen() at runtime
  # (Secret Service, notifications/sound, image previews, logind, GTK/GLib).
  libs = with pkgs; [
    openssl
    nghttp2
    zlib
    libX11
    libXrender
    libXext
    libXrandr
    libXi
    libXft
    freetype
    harfbuzz
    fontconfig
    libsecret
    glib
    systemd
    alsa-lib
    libpulseaudio
    libjpeg
    libpng
    libwebp
  ];

  # Helpers invoked through PATH: keyring fallback, file dialogs, URL opening.
  bins = with pkgs; [
    libsecret
    zenity
    xdg-utils
  ];
in
pkgs.stdenv.mkDerivation {
  inherit pname version;

  src = pkgs.fetchurl {
    url = "https://github.com/DeepanshuMishraa/bloodmail/releases/download/v${version}/Bloodmail-linux-x86_64.zip";
    hash = "sha256-yElWhkPRU1dMlY+vNw64lVXl0F+feXy6OpRgV/xH/Wo=";
    # GitHub's release CDN can stall on HTTP/2 from some networks.
    curlOptsList = [
      "--http1.1"
      "--retry"
      "3"
    ];
  };

  nativeBuildInputs = with pkgs; [
    unzip
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = libs;

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    unzip -q "$src" -d .

    mkdir -p $out/bin $out/share/applications
    install -Dm755 Bloodmail/bloodmail $out/bin/.bloodmail-wrapped
    install -Dm644 Bloodmail/bloodmail.png \
      $out/share/icons/hicolor/256x256/apps/bloodmail.png
    install -Dm644 Bloodmail/bloodmail.desktop \
      $out/share/applications/bloodmail.desktop

    install -Dm644 Bloodmail/Allo-OFL.txt Bloodmail/GeistMono-OFL.txt \
      Bloodmail/FreeType-LICENSE Bloodmail/curl-LICENSE \
      -t $out/share/doc/bloodmail

    runHook postInstall
  '';

  postInstall = ''
    makeWrapper $out/bin/.bloodmail-wrapped $out/bin/bloodmail \
      --prefix PATH : ${pkgs.lib.makeBinPath bins}
  '';

  # The dlopen()'d libraries are not in the binary's NEEDED list. Append their
  # lib dirs to RUNPATH as well.
  appendRunpaths = pkgs.lib.splitString ":" (pkgs.lib.makeLibraryPath libs);

  meta = with pkgs.lib; {
    description = "Local-first desktop mail and calendar client";
    homepage = "https://github.com/DeepanshuMishraa/bloodmail";
    platforms = platforms.linux;
    mainProgram = "bloodmail";
  };
}

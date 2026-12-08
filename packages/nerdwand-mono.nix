pkgs:

# Nordwand Mono, Nerd Font variant ("Nerdwand Mono") — a compact
# neo-grotesque monospace face. Only the four weights we actually use are
# installed; the release zip ships 18.
let
  pname = "nerdwand-mono";
  version = "2.0.0";
in
pkgs.stdenvNoCC.mkDerivation {
  inherit pname version;

  src = pkgs.fetchzip {
    url = "https://github.com/tywr/Nordwand-Mono/releases/download/${version}/NerdwandMono-OTF.zip";
    hash = "sha256-C9k+rGEJxKieCvhPBC6aeqS5hIz5G01Ir4jyWy0atCI=";
    # The zip is a flat list of font files (plus a licenses/ dir), not a
    # single top-level directory.
    stripRoot = false;
  };

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/fonts/nerdwand-mono
    for f in Regular Bold Italic BoldItalic; do
      install -m444 -t $out/share/fonts/nerdwand-mono "NerdwandMono-$f.otf"
    done
    runHook postInstall
  '';
}

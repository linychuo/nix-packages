pkgs:

# OpenMono Nerd — the terminal cut of Anomaly's OpenMono family (built on
# Iosevka). Four styles, every glyph one cell wide, carrying the Nerd Fonts
# icon sets plus U+23F5 (the media-control glyph Claude Code's status line
# draws as its mode indicator).
#
# SIL Open Font License 1.1; the text and the icon-set licences ship in
# $out/share/doc/openmono-nerd/.
#
# One zip pinned by sha256. To update, grab the new OpenMonoNerd-<version>.zip
# from the release page and replace the url + hash.
let
  pname = "openmono-nerd";
  version = "1.001";
in
pkgs.stdenvNoCC.mkDerivation {
  inherit pname version;

  src = pkgs.fetchurl {
    url = "https://github.com/anomalyco/openmono/releases/download/v${version}/OpenMonoNerd-${version}.zip";
    sha256 = "sha256-HOQfwJ7BgCROzBwV0B2it1X+SRKMR5ZLiiPnYx3A5mc=";
  };

  nativeBuildInputs = [ pkgs.unzip ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    tmp=$(mktemp -d)
    unzip -q "$src" -d "$tmp"

    # The zip has a single top-level directory; find the files wherever it put
    # them so the archive layout doesn't matter.
    install -m444 -Dt "$out/share/fonts/truetype/openmono-nerd" \
      $(find "$tmp" -type f -name '*.ttf')

    find "$tmp" -type f \( -name 'OFL.txt' -o -name 'NERD-FONTS.md' \) \
      -exec install -m444 -Dt "$out/share/doc/openmono-nerd" {} +

    find "$tmp" -type d -name 'licenses' -exec cp -r {} "$out/share/doc/openmono-nerd/" \;

    runHook postInstall
  '';

  meta = {
    description = "OpenMono Nerd — monospace font with Nerd Fonts icons";
    license = pkgs.lib.licenses.ofl;
    platforms = pkgs.lib.platforms.all;
  };
}

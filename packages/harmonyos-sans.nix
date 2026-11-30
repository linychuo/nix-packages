pkgs:

# HarmonyOS Sans (华为鸿蒙字体), the font from Huawei's design guide:
# https://developer.huawei.com/consumer/cn/doc/design-guides-V1/font-0000001157868583-V1
#
# The official zip bundles the Latin, Condensed, Italic, Naskh Arabic, SC and TC
# families. We ship only the SC family (Simplified Chinese): it also covers
# Latin, so a separate Latin family is unnecessary. The only Latin glyph it
# lacks is U+2205 (∅), which fontconfig's bundled DejaVu Sans covers. The
# remaining families are omitted to keep the closure small.
#
# One zip pinned by sha256. To update, download a fresh copy from the
# design-guide page and replace the url + hash.
let
  pname = "harmonyos-sans";
  version = "1.0.0";
in
pkgs.stdenvNoCC.mkDerivation {
  inherit pname version;

  src = pkgs.fetchurl {
    url = "https://communityfile-drcn.op.dbankcloud.cn/FileServer/getFile/cmtyPub/011/111/111/0000000000011111111.20240410094515.88271174201436676532153439068027:50001231000000:2800:867A24FFF367A21762C3F4E121FC473F3CCA7203031BA27AB9AE7A73A5AAAB11.zip?needInitFileName=true";
    # The URL basename contains ':' (illegal in a store path), so pin a name.
    name = "harmonyos-sans.zip";
    sha256 = "sha256-gG5ouMrQaEjWDachFRnHtwqBWIzcGc7A1yOAV6BybT4=";
  };

  nativeBuildInputs = [ pkgs.unzip ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    tmp=$(mktemp -d)
    unzip -q "$src" -d "$tmp"

    install -m444 -Dt "$out/share/fonts/truetype/harmonyos-sans" \
      "$tmp/HarmonyOS Sans/HarmonyOS_Sans_SC/"*.ttf

    install -m444 -Dt "$out/share/doc/harmonyos-sans" \
      "$tmp/HarmonyOS Sans/HarmonyOS_Sans_SC/LICENSE.txt"

    runHook postInstall
  '';

  meta = {
    description = "Huawei HarmonyOS Sans (Simplified Chinese)";
    license = pkgs.lib.licenses.unfreeRedistributable;
    platforms = pkgs.lib.platforms.all;
  };
}

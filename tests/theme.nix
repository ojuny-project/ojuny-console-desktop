{ pkgs, lib }:
let
  colorLib = import ../lib/theme-colors.nix { inherit lib; };
  # INVENTORY: flake.6.1
  theme = (pkgs.callPackage ../packages/millennium-theme { }) {
    colors = colorLib.palette;
  };
  themeDir = "${theme}/share/millennium/themes/ojuny-console";
in
pkgs.runCommand "check-ojuny-console-theme"
  {
    nativeBuildInputs = [ pkgs.python3 ];
  }
  ''
    # INVENTORY: theme.6.1
    test -f ${themeDir}/skin.json
    test -f ${themeDir}/bigpicture.custom.css
    test -f ${themeDir}/webkit.css
    # INVENTORY: theme.6.2
    test -f ${themeDir}/header.svg
    # INVENTORY: theme.6.3
    test "$(ls ${theme}/share/millennium/themes)" = "ojuny-console"
    # INVENTORY: theme.2.1
    python3 -m json.tool ${themeDir}/skin.json > /dev/null
    # INVENTORY: theme.2.3
    grep -q '"Patches":\[' ${themeDir}/skin.json
    ! grep -q '"UseDefaultPatches"' ${themeDir}/skin.json
    grep -q '"MatchRegexString":"^Steam Big Picture Mode$"' ${themeDir}/skin.json
    grep -q '"MatchRegexString":"GamepadUIPopupWindowBody"' ${themeDir}/skin.json
    grep -q '"TargetCss":"bigpicture.custom.css"' ${themeDir}/skin.json
    grep -q '"Steam-WebKit":"webkit.css"' ${themeDir}/skin.json
    # INVENTORY: theme.3.1
    grep -q -- '--SystemAccentColor' ${themeDir}/bigpicture.custom.css
    grep -q -- '.BasicUI' ${themeDir}/bigpicture.custom.css
    grep -q -- '.BasicHome' ${themeDir}/bigpicture.custom.css
    grep -q -- '.gpfocus' ${themeDir}/bigpicture.custom.css
    # INVENTORY: theme.4.1
    grep -q -- 'color-scheme: dark' ${themeDir}/webkit.css
    touch $out
  ''

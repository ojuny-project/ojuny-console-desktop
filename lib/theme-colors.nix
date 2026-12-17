{ lib }:
let
  defaults = import ./defaults.nix;

  keys = [
    "base00"
    "base01"
    "base02"
    "base03"
    "base04"
    "base05"
    "base06"
    "base07"
    "base08"
    "base09"
    "base0A"
    "base0B"
    "base0C"
    "base0D"
    "base0E"
    "base0F"
  ];

  withHash = value: if lib.hasPrefix "#" value then value else "#${value}";

  fromStylix = colors: lib.genAttrs keys (key: withHash colors.${key});

  mkCss = colors: accent: ''
    :root {
      --SystemAccentColor: ${accent};
      --SystemAccentColorLight1: ${colors.base0C};
      --SystemAccentColorDark1: ${colors.base0E};
      --ojuny-background: ${colors.base00};
      --ojuny-surface: ${colors.base01};
      --ojuny-surface-raised: ${colors.base02};
      --ojuny-border: ${colors.base03};
      --ojuny-muted: ${colors.base04};
      --ojuny-text: ${colors.base05};
      --ojuny-text-strong: ${colors.base07};
      --ojuny-accent: ${accent};
    }

    body {
      background-color: ${colors.base00} !important;
      color: ${colors.base05} !important;
    }

    html:root .BasicUI {
      background-color: ${colors.base00} !important;
      background-image:
        radial-gradient(1100px 640px at 18% -14%, ${colors.base0D}4d, transparent 66%),
        radial-gradient(760px 480px at 92% 2%, ${colors.base0C}26, transparent 62%),
        linear-gradient(180deg, ${colors.base01}, ${colors.base00}) !important;
      color: ${colors.base05} !important;
    }

    html:root :is(.BasicHome, .BasicHome.OpaqueBackground, .MainNavMenuMainSplit, .GamepadPage, .AppDetailsMain, .Content, .ContentWrapper) {
      background-color: transparent !important;
      background-image: none !important;
    }

    html:root :is(.BackgroundGlass, .DrawBackground) {
      background-color: ${colors.base01}6b !important;
    }

    html:root .GreyBackground {
      background-color: ${colors.base01}eb !important;
    }

    html:root .BasicFooter {
      background-color: ${colors.base01}e0 !important;
      border-top: 1px solid ${colors.base03} !important;
      color: ${colors.base05} !important;
    }

    html:root .BottomSection {
      background-color: ${colors.base01}b8 !important;
    }

    html:root .Header {
      color: ${colors.base07} !important;
    }

    html:root .BasicUI :is(h1, h2, h3) {
      color: ${colors.base07} !important;
    }

    html:root :is(.GamepadDialogOverlay, .FullModalOverlay, .ModalOverlayBackground) {
      background-color: ${colors.base00}bd !important;
    }

    html:root :is(.ModalOverlayContent, .GamepadDialogOverlay .Panel) {
      background: linear-gradient(180deg, ${colors.base01}f5, ${colors.base00}fa) !important;
      border: 1px solid ${colors.base03} !important;
      border-radius: 12px !important;
      color: ${colors.base05} !important;
      box-shadow: inset 0 1px 0 ${colors.base07}1a, 0 24px 60px -30px ${colors.base00} !important;
    }

    html:root :is(.gpfocus, .gpfocuswithin) {
      outline: 3px solid ${accent} !important;
      outline-offset: 3px;
      box-shadow: 0 0 0 6px ${colors.base0D}3d !important;
    }

    html:root .FocusRingRoot {
      color: ${accent} !important;
    }

    html:root .Panel {
      background-color: ${colors.base01} !important;
      color: ${colors.base05} !important;
    }

    html:root .DialogButton {
      background-color: ${colors.base02} !important;
      border: 1px solid ${colors.base03} !important;
      border-radius: 8px !important;
      color: ${colors.base07} !important;
    }

    html:root .DialogButton.Primary {
      background: linear-gradient(180deg, ${colors.base0C}, ${accent}) !important;
      border: 1px solid ${accent} !important;
      border-radius: 8px !important;
      color: ${colors.base00} !important;
    }

    html:root .DialogProgressBar_ProgressBarContainer {
      background-color: ${colors.base02} !important;
      border-radius: 999px;
    }

    html:root .DialogProgressBar_ProgressBar {
      background: linear-gradient(90deg, ${accent}, ${colors.base0C}) !important;
      border-radius: 999px;
    }

    html:root .GamepadToastPlaceholder,
    html:root .SteamNotificationWrapper {
      background-color: ${colors.base01}fa !important;
      border: 1px solid ${colors.base03} !important;
      color: ${colors.base05} !important;
    }

    html:root .QuickAccessMenu {
      background-color: ${colors.base01}fa !important;
      color: ${colors.base05} !important;
    }

    html:root .QuickAccessMenu .Menu {
      background-color: transparent !important;
    }

    html:root .QuickAccessMenu .Selected,
    html:root .Item.Active {
      background-color: ${colors.base0D}47 !important;
      color: ${colors.base07} !important;
    }

    html:root .QuickAccessMenu .PanelSectionTitle {
      color: ${colors.base04} !important;
    }

    html:root .Menu.Panel {
      background: linear-gradient(180deg, ${colors.base01}f5, ${colors.base00}fa) !important;
      border: 1px solid ${colors.base03} !important;
      color: ${colors.base05} !important;
    }

    html:root .Item.Panel {
      background-color: transparent !important;
      color: ${colors.base05} !important;
    }

    html:root .Item.Panel:hover {
      background-color: ${colors.base0D}3d !important;
      color: ${colors.base07} !important;
    }
  '';

  mkWebkitCss = colors: accent: ''
    :root {
      color-scheme: dark;
      --SystemAccentColor: ${accent};
    }

    html,
    body {
      background-color: ${colors.base00} !important;
      color: ${colors.base05} !important;
    }

    a,
    a:hover,
    a:visited {
      color: ${colors.base0D} !important;
    }

    input,
    textarea,
    select,
    button {
      background-color: ${colors.base01} !important;
      color: ${colors.base05} !important;
      border-color: ${colors.base03} !important;
    }

    ::selection {
      background-color: ${colors.base0D} !important;
      color: ${colors.base00} !important;
    }
  '';
in
{
  inherit
    keys
    withHash
    fromStylix
    mkCss
    mkWebkitCss
    ;
  inherit (defaults) palette;
}

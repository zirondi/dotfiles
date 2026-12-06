{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  cups,
  dbus,
  expat,
  gtk3,
  libdrm,
  libgbm,
  libGL,
  libnotify,
  libsecret,
  libuuid,
  libxkbcommon,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxrandr,
  libxshmfence,
  libxtst,
  libayatana-appindicator,
  libcap_ng,
  libseccomp,
  nspr,
  nss,
  pango,
  pipewire,
  systemd,
  xdg-utils,
}:

# Claude Desktop for Linux: not in nixpkgs, so Anthropic's official .deb (beta,
# apt repo at downloads.claude.ai) is unpacked and its Electron app patched.
# macOS gets it from Homebrew (claude cask). The app does not update itself on
# Linux. To update, take the newest Filename and SHA256 from
# https://downloads.claude.ai/claude-desktop/apt/stable/dists/stable/main/binary-amd64/Packages
# and convert the hash with `nix hash convert --hash-algo sha256 --to sri <hex>`.
# Cowork (the QEMU/KVM VM) is left out: it needs qemu, OVMF and the kvm group.
let
  pname = "claude-desktop";
  version = "6.28899.6";
in
stdenv.mkDerivation {
  inherit pname version;

  src = fetchurl {
    url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${version}_amd64.deb";
    hash = "sha256-fjgWAdhlcBSWQ9Uum4nCZXWrEvp4iqQf/dTMpbBjjPg=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    cups
    dbus
    expat
    gtk3
    libdrm
    libgbm
    libnotify
    libsecret
    libuuid
    libxkbcommon
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxrandr
    libxshmfence
    libxtst
    nspr
    nss
    pango
    pipewire
    # The bundled virtiofsd (Cowork)
    libcap_ng
    libseccomp
  ];

  # Electron opens these with dlopen, so autoPatchelf cannot see them
  runtimeDependencies = [
    libGL
    libayatana-appindicator
    (lib.getLib systemd)
  ];

  dontWrapGApps = true;

  # dpkg-deb -x fails on chrome-sandbox's setuid bit, which the build sandbox
  # refuses; tar without the original modes skips it
  unpackPhase = ''
    runHook preUnpack
    dpkg-deb --fsys-tarfile $src | tar -x --no-same-owner --no-same-permissions
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin $out/lib
    cp -r usr/lib/claude-desktop $out/lib/
    cp -r usr/share $out/
    rm -rf $out/share/lintian $out/share/doc
    # The SUID helper cannot be setuid in the store; Chromium falls back to
    # the user-namespace sandbox, which NixOS allows
    rm $out/lib/claude-desktop/chrome-sandbox
    runHook postInstall
  '';

  postFixup = ''
    makeWrapper $out/lib/claude-desktop/claude-desktop $out/bin/claude-desktop \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : ${lib.makeBinPath [ xdg-utils ]}
  '';

  meta = {
    description = "Desktop application for Claude.ai (official Linux beta)";
    homepage = "https://code.claude.com/docs/en/desktop-linux";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "claude-desktop";
  };
}

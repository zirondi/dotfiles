{
  config,
  pkgs,
  lib,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ./services.nix
    ./backup.nix # daily Restic backup to Google Drive
    ./gitea.nix # read-only mirror of GitHub, tailnet only
  ];

  # Bootloader setup for Raspberry Pi
  boot.loader.grub.enable = false;
  boot.loader.generic-extlinux-compatible.enable = true;

  # Workaround for nixpkgs glibc 2.44 ARM64 UAPI headers (asm/sigcontext.h and
  # asm/ptrace.h use __u128) against nixos-hardware's linux-rpi 6.18.50 bundled
  # tools/include headers when building resolve_btfids/libbpf. nixos-hardware's
  # kernel.nix overwrites args.kernelPatches, so patch via linuxPackagesFor.
  # Remove once nixos-hardware updates linux-rpi.
  nixpkgs.overlays = [
    (_final: prev: {
      linuxPackagesFor =
        kernel:
        prev.linuxPackagesFor (
          if (kernel.pname or "") == "linux-rpi" then
            kernel.overrideAttrs (old: {
              postPatch = (old.postPatch or "") + ''
                substituteInPlace tools/include/linux/types.h \
                  --replace-fail '#include <asm/posix_types.h>' \
                  $'#include <asm/posix_types.h>\n\n#ifdef __SIZEOF_INT128__\ntypedef __signed__ __int128 __s128 __attribute__((aligned(16)));\ntypedef unsigned __int128 __u128 __attribute__((aligned(16)));\n#endif'
                substituteInPlace tools/include/uapi/linux/types.h \
                  --replace-fail '#ifndef __ASSEMBLER__' \
                  $'#ifndef __ASSEMBLER__\n\n#ifdef __SIZEOF_INT128__\ntypedef __signed__ __int128 __s128 __attribute__((aligned(16)));\ntypedef unsigned __int128 __u128 __attribute__((aligned(16)));\n#endif'
              '';
            })
          else
            kernel
        );
    })
  ];

  # The Pi 3B+ only has 1GB RAM. We need aggressive memory management.
  # 1. Traditional swap file
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 2048;
    }
  ];
  # 2. ZRAM (Compressed RAM Swap - much faster than SD card)
  zramSwap = {
    enable = true;
    priority = 100;
  };

  # Disable audio server to save RAM
  services.pipewire.enable = lib.mkForce false;
  # 3. Throttle Nix Builder to prevent it from eating all RAM
  nix.settings = {
    max-jobs = 1;
    cores = 1;
  };

  # Networking
  networking.hostName = "rpi3";
  networking.networkmanager.enable = true;

  # Static IP Configuration for Pi-hole DHCP Server
  networking.interfaces.enu1u1.ipv4.addresses = [
    {
      address = "10.0.0.10";
      prefixLength = 24;
    }
  ];
  networking.defaultGateway = "10.0.0.1";
  networking.nameservers = [ "1.1.1.1" ]; # Allows Pi to resolve DNS if Pi-hole is restarting

  # Disable systemd-resolved so it doesn't conflict with Pi-hole on Port 53
  services.resolved.enable = false;

  # Root may log in with keys from the LAN only (for remote deployments)
  services.openssh.extraConfig = ''
    Match Address 10.0.0.0/24
      PermitRootLogin prohibit-password
  '';
  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDLUEF3D+nMwdt087Dks62tm7ftrAPv4/pMJi073oLxt"
  ];

  # User Configuration
  users.users.zirondi = {
    isNormalUser = true;
    description = "Zirondi";
    shell = pkgs.zsh;
    extraGroups = [
      "networkmanager"
      "wheel"
      "podman"
    ];

    # ADD YOUR MAC'S PUBLIC SSH KEY HERE
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDLUEF3D+nMwdt087Dks62tm7ftrAPv4/pMJi073oLxt"
    ];
  };

  # Do not change this value, even if you upgrade NixOS later.
  system.stateVersion = "26.05";
}

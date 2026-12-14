{ pkgs, ... }:

# Native Syncthing on Hetzner acting as an extensible ingest hub under
# /home/zirondi/volumes/ingest/. Only subdirectories (e.g. ingest/cwa) are
# bind-mounted into containers so Syncthing's .stfolder marker stays isolated
# at the root.
#
# Network posture:
#   - Sync (22000/tcp + quic) binds exclusively to the Tailscale address;
#     global discovery, local announcements, relays and NAT traversal are off,
#     and no public firewall ports are opened (tailscale0 is trusted).
#   - Web UI binds to 127.0.0.1:8384 and is exposed over the tailnet only via
#     Traefik (https://syncthing.hetzner.leazirondi.com.br) using
#     host.containers.internal from rootless Podman.
let
  tailnetIp = "100.115.88.115";
  domain = "syncthing.hetzner.leazirondi.com.br";
  baseDir = "/home/zirondi/volumes";
  ingestDir = "${baseDir}/ingest";

  stignoreFile = pkgs.writeText "syncthing-ingest-stignore" ''
    .DS_Store
    ._*
    Thumbs.db
  '';

  traefikRouteFile = pkgs.writeText "traefik-syncthing.yml" ''
    # Tailnet-only route for native NixOS Syncthing Web UI (managed by NixOS).
    http:
      routers:
        syncthing:
          rule: "Host(`${domain}`)"
          entryPoints:
            - websecure
          service: syncthing
          tls:
            certResolver: cloudflare
            domains:
              - main: "hetzner.leazirondi.com.br"
                sans:
                  - "*.hetzner.leazirondi.com.br"
      services:
        syncthing:
          loadBalancer:
            servers:
              - url: "http://host.containers.internal:8384"
  '';
in
{
  services.syncthing = {
    enable = true;
    user = "zirondi";
    group = "users";
    dataDir = "${baseDir}/syncthing";
    configDir = "${baseDir}/syncthing/config";
    openDefaultPorts = false;
    # Allow pairing Mac Mini / Linux clients and sharing folders via the Web UI
    # without Nix wiping them on rebuild.
    overrideDevices = false;
    overrideFolders = false;
    guiAddress = "127.0.0.1:8384";

    settings = {
      gui = {
        # Safe here because GUI listens strictly on 127.0.0.1:8384 and is only
        # reachable through Traefik on the tailnet HTTPS entrypoint.
        insecureSkipHostcheck = true;
      };
      options = {
        listenAddresses = [
          "tcp://${tailnetIp}:22000"
          "quic://${tailnetIp}:22000"
        ];
        globalAnnounceEnabled = false;
        localAnnounceEnabled = false;
        relaysEnabled = false;
        natEnabled = false;
        urAccepted = -1;
      };
      folders = {
        ingest = {
          id = "ingest";
          label = "Ingest Hub";
          path = ingestDir;
          type = "sendreceive";
          # Outbox semantics: when a service imports and deletes a file from
          # its subfolder, deletions propagate back without keeping .stversions.
          versioning = null;
        };
      };
    };
  };

  # Ensure the ingest hub hierarchy, CWA directories, and Traefik's local
  # dynamic folder exist with zirondi:users ownership before services start.
  systemd.tmpfiles.rules = [
    "d ${baseDir}/syncthing 0750 zirondi users -"
    "d ${baseDir}/syncthing/config 0750 zirondi users -"
    "d ${ingestDir} 0755 zirondi users -"
    "d ${ingestDir}/cwa 0755 zirondi users -"
    "d ${baseDir}/calibre-web 0755 zirondi users -"
    "d ${baseDir}/calibre-web/config 0755 zirondi users -"
    "d ${baseDir}/calibre-web/library 0755 zirondi users -"
    "d ${baseDir}/traefik/dynamic 0755 zirondi users -"
  ];

  # Copy declarative files as real files (not symlinks into /nix/store, which
  # is unreachable from inside the rootless Traefik container).
  system.activationScripts.syncthingFiles = {
    deps = [ "users" ];
    text = ''
      install -d -o zirondi -g users -m 755 "${ingestDir}" "${baseDir}/traefik/dynamic"
      install -o zirondi -g users -m 644 "${stignoreFile}" "${ingestDir}/.stignore"
      install -o zirondi -g users -m 644 "${traefikRouteFile}" "${baseDir}/traefik/dynamic/syncthing.yml"
    '';
  };
}

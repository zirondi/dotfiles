{ ... }:

# Local Syncthing user service on workstations (macmini via launchd, nitro5 via
# systemd user unit) to sync the Hetzner ingest hub into ~/Ingest.
# Web UI stays on http://127.0.0.1:8384; pairing and folders are managed there.
{
  home-manager.users.zirondi = {
    services.syncthing = {
      enable = true;
      extraOptions = [ "--no-browser" ];
    };
  };
}

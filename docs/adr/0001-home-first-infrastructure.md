# Home-first infrastructure

Accepted 2026-11-13. A hardware purchase (a laptop, a desk tower, a home server with a GPU and a disk pool, a router appliance and a UPS) forced the question of which machine is the main one, where data, local inference and builds live, and how everything is reached. This is the reasoning; the record with hosts, providers, services and people lives in the private repository (ADR 0002 explains the split). The desktop side is `configs/design/decisions/0004-window-management-per-platform.md`.

## Where the truth lives

- **Configuration:** the flakes (this public one for the modules, the private one for the hosts).
- **Behaviour:** macOS stays the reference for shortcuts and surfaces; window management is free per platform (desktop ADR 0004).
- **Data:** the home server is the hub, and no workstation is the source of truth. Workstations sync with it in a star (Unison, never `.git`), the Macs back up to it with Time Machine, and code moves only through git. Each workstation keeps a full copy of the synced roots, so it works with the server down; a file changed on both sides is skipped and reported.

With the data on a hub, "main machine" only means where the user sits: the tower at the desk, the laptop everywhere else.

## Home first

Every service runs at home by default. The cloud hosts only what home cannot do: the public entry for email and raw TCP/UDP, the tailnet control plane and identity provider, off-site backup and outgoing email. With home down, passwords stay readable from the clients' offline vault cache and an off-infrastructure cold copy; the other services wait for home to return. The opposite rule ("nothing essential depends on home") was considered and dropped: it kept most services in the cloud.

## Roles

- **Workstations:** a laptop (nix-darwin) and a desk tower (NixOS), plus a lab laptop (NixOS) while it stays.
- **Home server:** NixOS on bare metal (no hypervisor layer outside the flake), with a ZFS pool; data hub, local LLM, remote builder and binary cache for the x86_64 hosts, and the home services.
- **Router appliance:** OPNsense, outside the flake (its `config.xml` goes into the backup); DHCP, DNS with blocklists, subnet router.
- **Cloud:** one paid VPS for the public entry and the control plane; one free-tier VM, when its capacity exists, for monitoring, a receive-only backup MX and latency-sensitive relays.
- **Off-site:** a small Mac with a USB disk at a relative's home, which only receives connections: the second backup copy.
- **Remote network:** a used x86 thin client with two network ports, as the router of an untrusted TV box in another household (uncertified Android boxes have shipped with malware), with its DNS forced through a blocklist.

## Exposure

`tailnet` is the default; leaving it is a per-service decision. Public web uses `tunnel`. Email and raw TCP/UDP use the new **relay** exposure (`docs/GLOSSARY.md`): a cloud host's public address forwards the connection over the tailnet to home, because the free tunnel carries only HTTP(S). `public` at home waits for a test of the ISP address (CGNAT). Video stays on the tailnet.

## Tailnet

- **Self-hosted control plane** (Headscale, which supports grants since 0.29), for unlimited users; it costs device posture and the admin console. One instance at a time, with a cold standby on another host and a failover the user starts with one command; automatic failover was rejected (two live control planes diverge).
- **Identity provider** (Kanidm, declarative through the NixOS module; people come from a run-time file in the private repository). Users log in through OIDC; servers join with pre-auth keys.
- **No cycles:** the identity provider never sits behind the tailnet, an identity outage takes no server down, and the way back in when both fail is the provider's web console, which needs a console-only password from SOPS.
- **Identities:** the user's devices are workstations; phones carry a tag that reaches only HTTPS and one SSH entry (ProxyJump from there); servers, off-site boxes and groups of people (family, friends, university) each reach only what they need.

## Backup

Three copies: the original (the home server's ZFS pool, each cloud host's disk), an append-only Restic rest-server off-site with one user per host, and a cloud drive. Each destination has its own timer, so one failing does not stop the other; a destination back from an outage catches up with the next snapshot. Media that can be downloaded again stays out of the copies. An alert fires when the off-site box goes two days without a snapshot.

## Builds

x86_64-linux hosts build on the home server; aarch64-linux hosts in the `nix-builder` container on the Mac; Darwin hosts on themselves.

# Infrastructure

The shared language for the machines this flake defines, the container stacks they run and how work reaches them. The desktop has its own glossary in `configs/design/GLOSSARY.md`.

## Hosts

**Host**:
A machine defined in this flake, whatever its role.
_Avoid_: machine, box, node

**Workstation**:
A host with a desktop that the user works at: `macmini` and `nitro5`.
_Avoid_: desktop, client, laptop (as a role)

**Server**:
A host without a desktop that runs stacks: `hetzner` and `rpi3`.
_Avoid_: node, VPS (as a role)

**Tailnet**:
The private Tailscale network that joins every host.
_Avoid_: VPN, mesh

**Node**:
A member of the tailnet, as Tailscale names it. Used only in that sense.
_Avoid_: host (when the tailnet membership is what matters)

## Stacks

**Stack**:
One compose project in its own directory of `services` or `private-services`, started and stopped as a unit.
_Avoid_: service (for the directory), app

**Service**:
One container definition inside a stack.
_Avoid_: container (for the definition), stack

**Exposure**:
How a routed service is reached: tunnel, tailnet, public or relay. Each routed service has exactly one.
_Avoid_: edge, access, visibility

**Tunnel exposure**:
Reached from the internet through the Cloudflare Tunnel, with no port open on the host.

**Tailnet exposure**:
Reached only from the tailnet, at a per-host name.

**Public exposure**:
Reached directly on the host's public address.

**Relay exposure**:
Reached on a cloud host's public address, which forwards the connection over the tailnet to the host that runs the service. For email and raw TCP/UDP from home, which the tunnel cannot carry. Decided in `docs/adr/0001-home-first-infrastructure.md`, not built yet.

## Moving work

**Switch**:
Applying this repo's configuration to the host you are on.
_Avoid_: rebuild, apply (for the whole act)

**Try**:
Activating the configuration on the NixOS host you are on until its next reboot, without making it the boot default. A switch makes it stay.
_Avoid_: test (for this act)

**Deploy**:
Applying the configuration to a remote host: a NixOS rebuild, a stack upload, or both.
_Avoid_: push, ship, switch (for a remote host)

**Release**:
Choosing the commit the servers should run, by moving the `deploy` branch to it. Decided in `docs/adr/0003-ci-and-automatic-deploy.md`, not built yet.
_Avoid_: publish, ship, promote

**Stack upload**:
The part of a deploy that copies stacks to a server and restarts the ones named.
_Avoid_: compose sync, service sync

**Sync**:
Carrying the uncommitted working tree between the two workstations. Commits never travel this way.
_Avoid_: sync (for a deploy or for moving commits)

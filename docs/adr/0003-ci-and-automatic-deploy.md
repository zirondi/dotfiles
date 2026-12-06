# CI tests the how; servers deploy on a release, workstations never

Proposed 2026-11-13. Every switch and deploy is started by hand today, and CI only evaluates the hosts and runs shellcheck. We want deeper tests on every push and, once the home server exists, deploys to the servers without running `just deploy` by hand. The user's act stays the trigger: a **release** (moving the `deploy` branch to a commit) is what starts a deploy, never a commit to `main` on its own, so a deploy still follows the user's go-ahead.

## How it works

- **Tests on every push, in this repository's GitHub Actions, without secrets.** Validating every stack with dummy secrets, building the host closures (x86_64, and aarch64 on the ARM runner), and NixOS VM tests for modules whose failure stays silent until it matters (the SQLite dump of the backup module, SSH hardening, the firewall). Nothing here needs a key, so it fits a public, often forked repository (ADR 0002).
- **Builds for the real hosts and the deploy run at home.** A self-hosted runner on the home server, next to the builder and the binary cache of ADR 0001, builds every host from the private flake and fills the cache. GitHub's hosted runners never hold a deploy key or join the tailnet.
- **Only servers deploy on a release.** Workstations keep `just switch` and `just try`: replacing the system under the person using it is not something to automate.
- **NixOS first.** The automatic deploy starts with the NixOS rebuild. Stack uploads keep `just deploy --svc` until the NixOS side has proven stable; the stacks live in other repositories, on branch `dev`, with their own secrets.

## Open

- **Push or pull.** Push from the home runner (deploy-rs or `scripts/deploy.sh`) keeps one build place and can roll back on its own when an activation cuts the host off the network, at the cost of a deploy key on the runner. Pull (each server follows `deploy` itself, as comin does) needs no key anywhere, but a host that breaks its own network cannot fetch the fix, and the low-powered ones depend on the binary cache to avoid building on the target. Decided when the home server exists.
- **Post-deploy check.** A deploy is done when no unit has failed and the routed services answer; how that is reported is decided with the runner.

## Consequences

- The agent rule that switches and deploys run after the user confirms is rewritten when this is accepted: for servers, the release is the confirmation.
- Until the home server and the private repository exist, only the tests on every push are built.

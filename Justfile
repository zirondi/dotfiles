# Command runner for the monorepo. Run `just` to list every recipe.
# Recipes wrap the scripts in scripts/; hosts are SSH aliases from configs/ssh/config.

flake := justfile_directory()

# List available recipes
default:
    @just --list

# Evaluate all NixOS hosts and run the flake checks (shellcheck)
check:
    nix flake check "{{flake}}"
    nix eval "{{flake}}#darwinConfigurations.macmini.config.system.build.toplevel.drvPath"

# Lint shell scripts
lint:
    cd "{{flake}}/scripts" && shellcheck -x -S warning *.sh lib/*.sh aula gen-passphrase rbw-menu
    shellcheck -S warning "{{flake}}/configs/clash-party/crypt.sh"
    cd "{{flake}}/configs/aula" && shellcheck -S warning bashrc bin/aula-shell bin/aula-historico

# Format Nix files
fmt:
    cd "{{flake}}" && git ls-files -z '*.nix' | xargs -0 nix fmt --

# Apply the configuration to this machine
switch:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ "$(uname)" = "Darwin" ]; then
      sudo darwin-rebuild switch --flake "{{flake}}#macmini"
    else
      sudo nixos-rebuild switch --flake "{{flake}}#$(hostname)"
    fi

# Activate the configuration on this machine until the next reboot, without making it the boot default (NixOS only)
try:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ "$(uname)" = "Darwin" ]; then
      echo "darwin-rebuild has no test mode: use 'just switch', and 'sudo darwin-rebuild --rollback' to undo" >&2
      exit 1
    fi
    sudo nixos-rebuild test --flake "{{flake}}#$(hostname)"

# Deploy to a remote host: `just deploy hetzner --nix` or `just deploy hetzner --svc n8n`
deploy host *args:
    "{{flake}}/scripts/deploy.sh" {{host}} {{args}}

# Scan the images of the stacks for HIGH and CRITICAL CVEs: `just scan` or `just scan mail n8n`
scan *stacks:
    #!/usr/bin/env bash
    set -euo pipefail
    cd "{{flake}}/services"
    stacks=({{stacks}})
    [ ${#stacks[@]} -gt 0 ] || stacks=(*/)
    images=$(for s in "${stacks[@]}"; do grep -hoE '^[[:space:]]*image:[[:space:]]*[^[:space:]]+' "${s%/}/compose.yml" 2>/dev/null | awk '{print $2}'; done | sort -u)
    for img in $images; do
      echo "🔍 $img"
      trivy image --quiet --severity HIGH,CRITICAL --ignore-unfixed "$img" || true
    done

# Mirror every GitHub repository (personal and organisations) into the Gitea on rpi3
gitea-mirror *args:
    "{{flake}}/scripts/gitea-mirror.sh" {{args}}

# Free memory on the Mac before running local models: `just modo-llm` (or `--dry-run`)
[positional-arguments]
modo-llm *args:
    "{{flake}}/scripts/modo-llm.sh" "$@"

# End-to-end test of OpenCode with the local model: `just test-llm` (or `--no-modo`, `--keep`)
[positional-arguments]
test-llm *args:
    "{{flake}}/scripts/test-llm.sh" "$@"

# Two-way sync of this repo with another workstation: `just sync nitro5` (or `just sync macmini` from the notebook)
[positional-arguments]
sync host *args:
    "{{flake}}/scripts/sync-dotfiles.sh" "$@"

# Update flake inputs, then deploy: `just update nitro5` or `just update hetzner --input nixpkgs`
update host *args:
    "{{flake}}/scripts/update.sh" {{host}} {{args}}

# Garbage-collect old generations (locally when no host is given; `just clean builder` for the container builder)
clean host="localhost":
    "{{flake}}/scripts/clean.sh" {{host}}

# Create encrypted SOPS stubs for every secret a service declares
secrets service:
    "{{flake}}/scripts/init-secrets.sh" {{service}}

# Start compose stacks locally with dummy secrets: `just test-compose socket-proxy n8n`
test-compose *services:
    "{{flake}}/scripts/test-compose.sh" {{services}}

# Build-check a NixOS host without deploying (defaults to nitro5-vm)
vm-test host="nitro5-vm" *args:
    "{{flake}}/scripts/vm-test.sh" {{host}} {{args}}

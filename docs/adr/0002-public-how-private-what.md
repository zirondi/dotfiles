# Public is how, private is what, who and where

Accepted 2026-11-13. This repository has been forked many times, and anything published, encrypted or not, has to be assumed collected for later decryption ("harvest now, decrypt later"). So it keeps only the **how**: reusable modules, scripts, the desktop and its design system. Everything that says **what runs where, who uses it and how to reach it** (real hosts, the services on each, domains, addresses, people, the tailnet policy, secrets, private stacks) moves to a private flake that takes this one as an input. The handoff that weighed the options (`scratch/handoffs/HANDOFF-repo-split-private-hosts.md`, with a second opinion from Gemini) found the same shape: a private submodule, encrypted files or a private branch here would leak or break CI, and making the whole repository private would end its value as a showcase.

## How it works

- The private flake declares `inputs.dotfiles` and builds each host from this repository's modules plus its own files. The scripts already find the flake through `DOTFILES_FLAKE`.
- A module change is tested from the private side with `--override-input dotfiles path:$HOME/dotfiles`, before any commit here.
- This repository exports its modules and keeps example hosts, so `just check` still evaluates something real.
- The private repository lives on GitHub with a mirror on the home Gitea; the public `infra-map` shows a generic map, the private one the full map.

## Secrets

Moving the secrets out is one layer; the cipher is the other. SOPS encrypts the data with AES-256-GCM, which quantum attacks only weaken to an effective 128 bits; the part a future quantum computer breaks is the classic age recipient (X25519) that wraps the data key. So the new admin age key, made in the vault rotation, is post-quantum (age's hybrid `age1pq1…` recipient, ML-KEM-768 with X25519); age 1.3.2 and sops 3.13.3 encrypted and decrypted a test file with one on 2026-11-13. A file is only as strong as its weakest recipient, so every host gets its own post-quantum age key instead of one derived from its SSH host key (`ssh-to-age`), once sops-nix is confirmed to read them. Every secret value is replaced in the same rotation, so the ciphertexts already in forks open only dead secrets.

## Consequences

- New hosts, services, domains, addresses, people and secrets go to the private repository from now on.
- Moved on 2026-11-13: the agent files (`CLAUDE.md`, `AGENTS.md`, `GEMINI.md`, `SKILLS.md`, `docs/agents/`, `agent_logs.md`), the backlog (`ORDEM.md`, `TODO.md`, `reminders.md`), `scratch/` and the tailnet policy. Agent sessions start in the private repository.
- Still to move, in the migration listed in the private repository's README: `hosts/`, the inventories in `docs/` and the `secrets.sops.yaml` files. Comments here that still point at the backlog or the agent files go with it.
- What was already published stays in the history and in forks; rotation, not deletion, is what makes it harmless.

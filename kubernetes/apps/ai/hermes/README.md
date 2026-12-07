# Hermes

Hermes runs in `ai`. The `hermes` PVC holds profiles, Codex OAuth credentials, sessions, and the workspace (`/opt/data/workspace`). Kopiur backs up the whole volume, including its credentials. There is no model proxy and no Kubernetes API credential in the Hermes pod.

## Before reconciliation

- In Kanidm, provision `hermes_admins` and add only users who should have access to the agent's shell. The operator creates the OAuth client credentials in `ai`.
- In Akeyless, create `/hermes` with the `FORGEJO_TOKEN` field. The Secret is required for pod startup.

## First sign-in

Once the pod is running, configure the default profile:

```sh
kubectl -n ai exec -it deploy/hermes -c app -- hermes model
```

Choose **ChatGPT or Codex Subscription** and complete device-code OAuth. The Codex login is distinct from the Kanidm login used to access [chat](https://hermes.franta.us) and the [dashboard](https://hermes-dash.franta.us). Check both routes from the internal network and verify that an account outside `hermes_admins` cannot sign in.

## Shared tools

The pod mounts the mise binary at `/opt/mise` and exposes its shims to every profile. Manage tool versions in `/opt/data/shared/mise.toml` on the PVC and run `mise install` from the Hermes container. Installed tools, cache, and state stay on the PVC even when a terminal session switches profile `HOME`. The deployment does not seed a tool list.

## Forgejo access

Use a dedicated Forgejo account with **Write**, not Admin, on the intended repositories. Create a token restricted to those repositories with `write:repository` for opening PRs. In each repository's **Settings → Branches**, disable direct pushes to `main` and any other protected branch. Restrict merging to maintainers if the bot should only open PRs.

GitOps only mounts the token read-only at `/mnt/secrets/forges/forgejo/git.franta.us`. It does not configure Git authentication, install `tea`, or add a Forge Toolkit dependency. Configure your chosen Git and PR clients separately to use the same token; plain Git does not discover it automatically. Keep the token out of remote URLs, session prompts, and the PVC.

On a test repo, verify that the bot can push a feature branch and open a PR, and that Forgejo rejects a direct push to the protected branch.

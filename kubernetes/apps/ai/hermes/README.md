# Hermes

Hermes runs in `ai`. The `hermes` PVC holds profiles, Codex OAuth credentials, sessions, and the workspace (`/opt/data/workspace`). Kopiur backs up the whole volume, including its credentials. There is no model proxy and no Kubernetes API credential in the Hermes pod.

## Before reconciliation

- In Kanidm, provision `hermes_admins` and add only users who should have access to the agent's shell. The operator creates the OAuth client credentials in `ai`.
- In Akeyless, create `/hermes` with the `FORGEJO_TOKEN` field. Use a dedicated Forgejo account and only grant it access to repos Hermes should work on. The Secret is required for pod startup.

## First sign-in

Once the pod is running, configure the default profile:

```sh
kubectl -n ai exec -it deploy/hermes -c app -- hermes model
```

Choose **ChatGPT or Codex Subscription** and complete device-code OAuth. The Codex login is distinct from the Kanidm login used to access [chat](https://hermes.franta.us) and the [dashboard](https://hermes-dash.franta.us). Check both routes from the internal network and verify that an account outside `hermes_admins` cannot sign in.

## Forgejo workspace

Use an HTTPS clone URL with the dedicated account's username, not its token:

```sh
cd /opt/data/workspace
git clone 'https://<forgejo-bot-user>@git.franta.us/<owner>/<repo>.git'
```

The Git helper only supplies the token for `https://git.franta.us` and does not save it to the checkout. The pod still has access to the mounted token, so its permissions are the boundary on what the agent can do in Forgejo.

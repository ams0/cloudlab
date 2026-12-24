# Uptime Kuma

Self-hosted monitoring tool for tracking the availability of HTTP endpoints, TCP ports, DNS records, and more. A self-hosted alternative to Pingdom or UptimeRobot with a clean, responsive UI.

## What it does here

It watches Uptime Kuma at home, which watches everything else (home repo, `docs/uptime-kuma.md`). Home calls the `home-alive` push monitor every minute. After 5 minutes of silence (home power, internet, nas or Uptime Kuma down) this one alerts by email and Slack.

- Monitors and alert channels are declared in `roles/uptime-kuma/defaults/main.yml` and created by AutoKuma (`autokuma.yaml`). A new one also needs a `volumeMounts` line there.
- Apply: `ansible-playbook site.yml --tags uptime-kuma --skip-tags always`
- After changing the admin password, run `scripts/save-uptime-kuma-token.sh` and apply again.
- Before planned work on the nas, pause the monitor in the UI.

## Resources

- Namespace, HelmRepository, PVC, HelmRelease, HTTPRoute

## HelmRelease Values

| Key | Value | Notes |
|-----|-------|-------|
| `volume.existingClaim` | `uptime-kuma-pvc` | Points to the pre-created PVC for data persistence |

Minimal configuration -- relies on chart defaults for everything else.

Standard Flux settings: deployed to `flux-system` namespace with `targetNamespace: uptime-kuma`, interval 10m, timeout 5m, 3 retries.

## Persistence

**PVC: `uptime-kuma-pvc` -- 5Gi, local-path storageClass**

Stores the embedded MariaDB database containing all monitor definitions, status history, notification configurations, and incident data. Without persistence, every restart would lose all monitoring setup and historical uptime data.

## Database

None. Uptime Kuma uses an embedded MariaDB database stored on the PVC. No external database is required.

## Routing

- **URL:** https://status.vps.kubespaces.cloud
- HTTPRoute references the shared Istio gateway in `istio-system`

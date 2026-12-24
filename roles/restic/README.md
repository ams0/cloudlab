# Nightly backup to the home nas

`cloudlab-backup.timer` (02:30 UTC) exports the databases and cluster state, then
sends them with the app volumes to an encrypted restic repository in RustFS on the
nas (bucket `cloudlab-backup`, over Tailscale). Kept: 14 daily, 8 weekly, 6 monthly.

| Data | How |
|---|---|
| Postgres (every CloudNativePG cluster) | `pg_dump` per database, plus roles |
| Uptime Kuma | `mariadb-dump` |
| SQLite files in volumes | SQLite online backup |
| OpenBao | file copy, repeated until nothing changed during it |
| etcd (all objects and Secrets), CA, k0s config | `k0s backup` |
| Other volume files, `/etc`, `/home/ubuntu` | as is |

Uptime Kuma on the nas ("Nightly backup to nas") alerts on a failed run, or after
26 hours without a good one. New apps are picked up automatically; one with another
kind of database needs an export in `templates/cloudlab-backup.sh.j2`.

**Needed to restore:** `vault_restic_password` and, for OpenBao,
`vault_openbao_unseal_key`. Both are in the Ansible vault, so keep a copy of the
vault password somewhere other than this server.

```bash
# Run now / see the log
sudo systemctl start cloudlab-backup; journalctl -u cloudlab-backup -n 50

# Everything below as root, with the credentials loaded
set -a; . /etc/restic/cloudlab.env; set +a
restic snapshots
restic restore latest --target /var/tmp/restore

# One Postgres database: load it next to the live one, check, then switch
k0s kubectl exec -n <ns> <primary-pod> -c postgres -- createdb -U postgres -O <owner> <db>_restored
k0s kubectl exec -i -n <ns> <primary-pod> -c postgres -- pg_restore -U postgres -d <db>_restored \
  < /var/tmp/restore/var/lib/cloudlab-backup/postgres/<ns>.<db>.dump

# Whole cluster on a new server: gzip k0s-backup.tar first, k0s expects .tar.gz
k0s restore k0s-backup.tar.gz
```

Tested 2026-12-24: full restore of the files, and the keycloak and warpgate dumps
loaded into an empty Postgres with the same row counts as live. Not tested: a full
cluster restore, and starting OpenBao from its copy.

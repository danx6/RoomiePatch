# Netdata monitoring (RoomiePatch server)

Netdata shows live CPU, memory, disk, network, process and per-container metrics for the
Azure VM that runs RoomiePatch. It is a **separate Docker Compose project** (`netdata`),
not part of the RoomiePatch stack, so it can be started, updated or removed on its own.

These files are the configuration deployed on the VM in `/opt/netdata`.

| File | Purpose |
|---|---|
| `docker-compose.yml` | The `netdata` container: host network, read-only host mounts, Docker socket (read-only), limits (512 MB RAM, 0.5 CPU), `restart: unless-stopped` |
| `netdata.conf` | Listen on `127.0.0.1` only, ~300 MB history (1 s / 1 min / 1 h tiers), machine learning and eBPF off |
| `go.d.conf` | Turns off the `nginx`, `phpfpm` and `postgres` probes (they would try to log in to the production database and can only fail) |

## Security

- The dashboard listens on **`127.0.0.1:19999` only**. There is no `ports:` entry and no Nginx proxy;
  the Azure NSG does not allow 19999 either. Access is through an SSH tunnel.
- Extra permissions (from Netdata's own Docker guide): `pid: host`, `SYS_PTRACE`, `SYS_ADMIN`,
  AppArmor unconfined. Not `privileged`.
- The Docker socket is mounted read-only so Netdata can name containers. Read-only does not
  limit Docker API calls, which is acceptable only because Netdata is not reachable from outside the VM.
- Usage statistics are off (`DO_NOT_TRACK=1`) and the agent is not connected to Netdata Cloud.
- No secrets in these files.

## Deploy or update on the VM

Copy the three files from your PC (PowerShell, from the repo root):

```
scp -i "C:\Users\danny\Documents\roomiepatch-server_key.pem" infrastructure\monitoring\netdata\docker-compose.yml infrastructure\monitoring\netdata\netdata.conf infrastructure\monitoring\netdata\go.d.conf azureuser@172.197.176.10:/opt/netdata/
```

Then on the VM (first time: `sudo mkdir -p /opt/netdata && sudo chown azureuser: /opt/netdata` before copying):

```
cd /opt/netdata
docker compose up -d
```

## Open the dashboard from Windows

Keep this window open (it is the tunnel):

```
ssh -i "C:\Users\danny\Documents\roomiepatch-server_key.pem" -L 19999:127.0.0.1:19999 azureuser@172.197.176.10
```

Open http://localhost:19999 and click **"Skip and use the dashboard anonymously"**.
Closing the SSH window closes the tunnel.

## Everyday commands (on the VM, in `/opt/netdata`)

| Task | Command |
|---|---|
| Status | `docker compose ps` |
| Logs | `docker compose logs -f --tail 100` |
| Restart | `docker compose restart` |
| Update to the latest stable version | `docker compose pull` then `docker compose up -d` |
| Stop (keeps history; stays stopped after reboot) | `docker compose stop` |
| Start again | `docker compose start` |
| Remove, keep history | `docker compose down` |
| Remove completely (deletes only `netdata_netdatalib` and `netdata_netdatacache`) | `docker compose down -v` |
| Check it only listens on localhost | `sudo ss -ltnp \| grep 19999` (expect `127.0.0.1:19999`) |

None of these affect RoomiePatch. The production database is Azure PostgreSQL and the uploads
are in Azure Blob Storage, so nothing on this VM holds the app's data.

## What is not collected

Nginx request counts, PHP-FPM worker statistics and PostgreSQL query statistics need a status
page or a monitoring database login in the production configuration. Per-container CPU, memory,
network and disk I/O for `roomiepatch-nginx-1` and `roomiepatch-php-1` are collected.
Database metrics (CPU, storage, connections) are in the Azure portal: `roomiepatch-db` → Monitoring → Metrics.

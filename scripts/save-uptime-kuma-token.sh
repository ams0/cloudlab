#!/bin/bash
# Create a login token for AutoKuma and store it in the vault without showing
# it. Uptime Kuma makes the same token at login; it stops working when the
# admin password changes, so run this again after that. Then:
#   ansible-playbook site.yml --tags uptime-kuma --skip-tags always
set -euo pipefail
cd "$(dirname "$0")/.."
kubectl --context cloudlab -n uptime-kuma exec -i deploy/uptime-kuma-uptime-kuma -c uptime-kuma -- \
  sh -c 'cd /app && node -' <<'JS' | python3 -c '
import re, subprocess, sys
vault = "group_vars/oracle_hosts/vault.yml"
token = sys.stdin.read().strip()
if not re.fullmatch(r"eyJ[\w-]+\.[\w-]+\.[\w-]+", token):
    sys.exit("Could not create a token. Nothing changed.")
text = subprocess.run(["ansible-vault", "view", vault], capture_output=True, text=True, check=True).stdout
text = re.sub(r"^vault_uptime_kuma_auth_token:.*\n?", "", text, flags=re.M).rstrip("\n")
text += f"\nvault_uptime_kuma_auth_token: \"{token}\"\n"
subprocess.run(["ansible-vault", "encrypt", "--output", vault, "-"], input=text, text=True, check=True, capture_output=True)
print("Token saved in the vault.")
'
const { execFileSync } = require("child_process");
const jwt = require("jsonwebtoken");
const { shake256, SHAKE256_LENGTH } = require("/app/server/util-server.js");
const query = (sql) => execFileSync("mariadb",
  ["-S", "/app/data/run/mariadb.sock", "kuma", "-Nre", sql], { encoding: "utf8" }).trim();
let secret = query("SELECT value FROM setting WHERE `key` = 'jwtSecret'");
try { secret = JSON.parse(secret); } catch (_) {}
const username = query("SELECT username FROM user WHERE active = 1 ORDER BY id LIMIT 1");
const password = query("SELECT password FROM user WHERE active = 1 ORDER BY id LIMIT 1");
if (!secret || !username || !password) { console.error("No Uptime Kuma user found"); process.exit(1); }
process.stdout.write(jwt.sign({ username, h: shake256(password, SHAKE256_LENGTH) }, secret));
process.exit(0);
JS

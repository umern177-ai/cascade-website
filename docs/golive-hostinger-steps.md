# Go-live on Hostinger VPS — owner step-by-step

Everything here happens in **hPanel → VPS → your VPS**: Browser Terminal
(logged in as root) plus your own GitHub web pages. Copy-paste each block in
order. Claude verifies each milestone as you go.

After the one-time setup below: **every website update = push to `main` on
GitHub** — a GitHub Action connects to the VPS and deploys automatically.
No terminal work ever again.

---

## Block 1 — updates + memory headroom

The Next.js build needs memory room; the swap file gives it.

```bash
apt update && apt upgrade -y
apt install -y curl git unzip nano ufw
fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
echo '/swapfile none swap sw 0 0' >> /etc/fstab
```

## Block 2 — Node.js 22

```bash
curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
apt install -y nodejs
node -v
```
`node -v` must print `v22.x.x`.

## Block 3 — web server + SSL tool + firewall

```bash
apt install -y nginx certbot python3-certbot-nginx
ufw allow OpenSSH && ufw allow 80/tcp && ufw allow 443/tcp
ufw --force enable
```

## Block 4 — bring the website code to the server

1. GitHub (web): avatar → **Settings → Developer settings → Personal access
   tokens → Fine-grained tokens → Generate new token**
   - Repository access: *Only select repositories* → `cascade-website`
   - Permissions → Repository permissions → **Contents: Read-only**
2. Copy the token and paste it in place of `PASTE_TOKEN`:

```bash
git clone https://x-access-token:PASTE_TOKEN@github.com/umern177-ai/cascade-website.git /var/www/cascade
```

The token stays saved inside the project's clone address (`.git`). It is
read-only, so it cannot alter anything — and it is needed because every
future auto-deploy does a `git pull`.

## Block 5 — admin data + settings

The admin data (blog, contents, users, leads, redirects) is kept out of the
repo for safety, so it travels once as a zip upload:

1. On your PC install **WinSCP** (winscp.net) → New session: **SFTP**,
   Host = VPS IP, port 22, user `root` + root password (hPanel → VPS →
   Overview) → Login.
2. Drag `cascade-admin-data.zip` (Desktop → Cascade folder) into
   `/var/www/cascade/` on the right side of WinSCP.

Then in the terminal:

```bash
cd /var/www/cascade && unzip -o cascade-admin-data.zip
cp .env.vps-sample .env && nano .env
```

In `nano`: fill `NEXT_PUBLIC_GSC_VERIFICATION` (the Search Console code) and
optionally `RESEND_API_KEY` + `QUOTE_TO_EMAIL`. **Leave the ADMIN_PASSWORD
line exactly as it is** (backslashes included). Save: Ctrl+O, Enter.
Exit: Ctrl+X.

## Block 6 — first build + keep it running

```bash
cd /var/www/cascade
npm install -g pm2
npm ci
npm run build
pm2 start npm --name cascade -- start
pm2 save
pm2 startup
```
If `pm2 startup` prints a long command ending in `systemd`, copy-paste and
run that line too — the site then comes back by itself after any reboot.

## Block 7 — nginx in front

```bash
cat > /etc/nginx/sites-available/cascade <<'EOF'
server {
    listen 80;
    listen [::]:80;
    server_name _;
    client_max_body_size 10M;
    location / {
        proxy_pass http://127.0.0.1:3100;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_read_timeout 120s;
    }
}
EOF
ln -sf /etc/nginx/sites-available/cascade /etc/nginx/sites-enabled/cascade
rm -f /etc/nginx/sites-enabled/default
nginx -t && systemctl reload nginx
```

Check: open `http://YOUR_VPS_IP` in a browser → the real site appears.

## Block 8 — let GitHub log in to the VPS (for auto-deploy)

```bash
ssh-keygen -t ed25519 -f /root/.ssh/deploy_key -N ''
cat /root/.ssh/deploy_key.pub >> /root/.ssh/authorized_keys
cat /root/.ssh/deploy_key
```

Copy the **entire output of the last command** (starts with
`-----BEGIN OPENSSH PRIVATE KEY-----`).

GitHub (web): repo **cascade-website → Settings → Secrets and variables →
Actions → New repository secret**, twice:
- Name `VPS_HOST` → Value: the VPS IP
- Name `VPS_SSH_KEY` → Value: the whole private-key output above

From then on: push to `main` → the "Deploy (Hostinger VPS)" action runs and
the site updates itself.

## Phase 3 — DNS in Hostinger (after Blocks 1–8 look right)

1. hPanel → **Domains → Add domain → use existing domain**
   `cascadecharterbus.com`.
2. DNS Zone editor: delete pre-filled template records, then create
   - **A** `@` → the VPS IP
   - **A** `www` → the VPS IP
   - **MX** `@` → `smtp.google.com`, priority `1`
   - **TXT** `@` → `v=spf1 include:_spf.google.com ~all`
   - **TXT** `google._domainkey` → DKIM from Google Admin → Gmail →
     Authenticate email → generate, paste, click **Start authentication**
   - **TXT** `@` → google-site-verification (if the websoul zone has one)
   - copy any other websoul-zone records
3. **Nameservers**: Domain overview → DNS/Nameservers → custom nameservers
   → `ns1.dns-parking.com` + `ns2.dns-parking.com`.
4. Tell Claude → propagation is watched from the outside.

## Phase 4 — SSL (one paste, once DNS points at the VPS)

```bash
certbot --nginx -d cascadecharterbus.com -d www.cascadecharterbus.com
```

## Rollback

Flip nameservers back to websoul — the untouched old zone serves the old
site + email again in minutes.

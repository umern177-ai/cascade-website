# Deploy on Hostinger "Web App" — exact owner steps

Path: **Websites → Create site → Web App → connect GitHub repo
`umern177-ai/cascade-website` (branch `main`)**.
Everything in this card is what to select / type. One-time setup, then every
push to `main` auto-deploys.

---

## 1. Web App settings (Hostinger auto-detects most — check them exactly)

| Setting | Use |
|---|---|
| Repository | `umern177-ai/cascade-website`, branch **main** |
| Node version | **22** (LTS) |
| Package manager | **npm** |
| Install command | `npm ci` (or the default `npm install`) |
| Build command | `npm run build` |
| Start command / entry | `npm start` |
| Environment variables | the exact list below |

## 2. Environment variables (hPanel → Web App → Environment variables)

Type the values **plainly** — no backslashes (the backslash trick was only
for local .env files):

| Name | Value |
|---|---|
| `ADMIN_PASSWORD` | `cascade$$7890` |
| `ADMIN_COOKIE_SECURE` | `1` |
| `NEXT_PUBLIC_GSC_VERIFICATION` | your Search Console code (optional — DNS TXT verification also works) |
| `RESEND_API_KEY` | only if quote email alerts wanted |
| `QUOTE_TO_EMAIL` | only if quote email alerts wanted |

**Do NOT add `ADMIN_ONLY` or `STAGING`** — those are the site-closed /
staging flags. With them present the site hides itself and is noindexed.

## 3. Admin data after the first deploy (IMPORTANT — check once)

Admin content (page edits, redirects, blog) lives in files the website
writes at runtime. Those files are deliberately **not** in the git repo, so
the first deploy starts with default content. Right after the first deploy:

1. Log in at `/admin/login` (cascade$$7890) → History / Blog / Redirects.
2. If anything looks empty, it is a copy-back, not a loss: the same data
   still exists in `cascade-admin-data.zip` on your Desktop → Cascade
   folder. Tell Claude and the data gets restored on the new host.
3. Also submit one TEST quote → confirm it appears in `/admin/inquiries`
   → delete it. If a later deploy ever wipes it, contact Claude — the
   storage layer needs a durable target on this host.

## 4. DNS + Gmail records — build the zone BEFORE touching nameservers

Do this in order. If nameservers are flipped first, website AND email go
dark until the zone is complete.

1. hPanel → Domains → Add domain → **use existing domain**
   `cascadecharterbus.com` → opens the DNS Zone editor.
2. Delete any pre-filled template records, then create exactly:
   - **A** `@` → the IP Hostinger shows for your Web App
   - **A** `www` → the same IP (or CNAME `www` → the app address they show)
   - **MX** `@` → `smtp.google.com`, priority `1`
   - **TXT** `@` → `v=spf1 include:_spf.google.com ~all`
   - **TXT** `google._domainkey` → the DKIM key: Google Admin →
     Apps → Google Workspace → Gmail → **Authenticate email** → generate,
     paste here, then click **Start authentication** in Google Admin
   - **TXT** `@` → any google-site-verification value the old zone has
   - copy any other records still in the old (websoul) zone
3. Compare once against the old zone: everything matches except the website
   records point at the new app.
4. Only then: Domain overview → **DNS/Nameservers → custom nameservers**
   → `ns1.dns-parking.com` + `ns2.dns-parking.com`.

After the flip: attach/point the Web App's custom domain to
`cascadecharterbus.com` (+ www) in hPanel — SSL issues automatically.

## 5. Claude's verification after go-live

- Home + state hub + 3 kept cities = 200, correct content, zero noindex.
- 3 removed cities = 410 · old /terms/ = 301.
- /sitemap.xml + children + /sitemap-all.xml = pure XML, robots.txt real,
  llms.txt, /blog/rss.xml.
- Admin login over https, one live admin edit visible immediately.
- TEST quote → appears in /admin/inquiries → deleted.
- Email: send from the Workspace account → SPF/DKIM pass in headers.

## Rollback

Old zone (websoul) is untouched — flipping nameservers back restores the
old site + email in minutes.

---

*Alternative path (not used): VPS + nginx + GitHub Actions auto-deploy —
kept in `docs/golive-hostinger-steps.md` and
`.github/workflows/deploy-vps.yml`; the Actions run can show a red ❌ while
unused (its settings/secrets are absent) — harmless, or disable it under
GitHub → Actions → Deploy (Hostinger VPS) → ⚯ Disable.*

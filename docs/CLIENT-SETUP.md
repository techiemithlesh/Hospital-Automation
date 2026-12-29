# Client setup checklist (hospital / clinic)

What to do, in order, to put Medbandhu live for one client. Do the trial install the day before.

## 0. Before any install: the Medbandhu images

The server downloads ready-made images from `ghcr.io/techiemithlesh/...`. They must exist first.

- [ ] A version tag is pushed (for example `v1.177.1`) and the GitHub Action **Publicar imagem Docker (GHCR)** is green
- [ ] On GitHub › your profile › **Packages**, these four are **Public**: `deskcommcrm`, `deskcomm-worker`,
      `deskcomm-scheduler`, `deskcomm-voice-agent` (new packages usually start private, and then the server
      cannot download them)
- [ ] A GitHub **release** exists for the same tag (the CRM's update button looks for it)

## 1. Collect from the client

- [ ] Name, logo and brand colour; address and phone; working hours; holidays
- [ ] Doctors, services, how long each appointment takes, prices that may be told to patients
- [ ] The 10–20 questions patients ask most, with the approved answers
- [ ] Staff: name, email, who is admin and who only answers messages
- [ ] The WhatsApp number to be used, and the phone it is on (someone must be there to scan the QR)
- [ ] Admin access to the Facebook Page and the ad account, if they run lead ads

## 2. Buy or create (in the client's name when possible)

- [ ] **VPS**, Ubuntu, in Mumbai or Bangalore: 4 GB RAM with the database on Supabase cloud; 8 GB RAM and about
      40 GB of free disk with the database on the same server
- [ ] **Domain**: an A record such as `crm.clinicname.in` pointing to the server's IP
- [ ] **Database**, one of the two:
  - Supabase cloud, project in **Mumbai (ap-south-1)**. The free plan has no automatic backup and can pause an
    unused project, so prefer a paid plan for a real hospital
  - on the same VPS (8 GB): nothing to create
- [ ] **AI key** (Anthropic, OpenAI or OpenRouter) with a spending limit. Optional on day one
- [ ] **Email** sending (Resend or SMTP) for invites and "forgot my password"

## 3. Install

On the server, as root:

```bash
git clone https://github.com/techiemithlesh/Hospital-Automation.git medbandhu
cd medbandhu
```

Database on Supabase cloud:

```bash
bash hostgator-setup-kit/install.sh
```

Database on the same server:

```bash
apt-get update && apt-get install -y curl jq openssl
curl -fsSL https://get.docker.com | sh
bash hostgator-setup-kit/install-single-server.sh --domain crm.clinicname.in
```

- [ ] The end of the install says the app is up; `https://crm.clinicname.in` opens with the padlock
- [ ] `bash hostgator-setup-kit/healthcheck.sh` shows no failure
- [ ] The first login works. On the same-server install the login is in `.runtime/admin-credentials`: change that
      password and email

## 4. Set up the CRM

- [ ] Finish the welcome steps: clinic name, WhatsApp, AI
- [ ] **Settings › Brand**: name, logo, colour
- [ ] **Settings › company**: language English, time zone Asia/Kolkata, currency INR
- [ ] **Pipelines**: check "Patient enquiries" and rename steps the way the clinic speaks
- [ ] **Calendar**: appointment types, who attends, working hours. Without published hours the AI cannot offer a time
- [ ] **Settings › Team**: invite the staff and test one invite
- [ ] **AI › Credentials**, then **AI › Agents**: write the instructions with the approved answers. The AI must not
      diagnose or prescribe, and must hand emergencies to a person. Test it on the test screen, then publish
- [ ] **Webhooks › Meta lead ad forms**: copy the address into Meta, save the Page ID and token

## 5. Test with real things, before handing over

- [ ] A message from another phone arrives in the Inbox, and the reply arrives on that phone
- [ ] The AI answers in English and in Hindi, and stops when a person takes over
- [ ] An appointment booked on WhatsApp shows on the Calendar at the right time
- [ ] A lead from Meta's Lead Ads Testing Tool shows in the pipeline **with name and phone**
- [ ] "Forgot my password" email arrives and its link opens the client's domain
- [ ] A staff login sees only what it should

## 6. Leave it safe

- [ ] Daily backup, in `crontab -e` (change the folder if needed):
      `0 3 * * * cd /root/medbandhu && bash hostgator-setup-kit/backup.sh`
- [ ] Run one backup by hand, and copy it off the server
- [ ] Two-step verification on for admins (Settings › Security)
- [ ] Passwords and keys handed over in a password manager, never in chat
- [ ] The client told in writing: a number connected by QR uses WhatsApp Web, not Meta's official API, and Meta can
      block it, mainly if it sends bulk messages. For campaigns use the official channel

## Known limits today

- Real WhatsApp, real Meta leads, real AI replies and a full server install have **not** been tested yet: steps 0, 3
  and 5 are where that happens
- PDFs cannot print names written in Hindi letters
- Brazil-only add-ons (CNPJ, Pix, Feegow and similar) are still listed under Settings: leave them off
- Some server tools (`update.sh`, `restore.sh`, `healthcheck.sh`) still print Portuguese messages

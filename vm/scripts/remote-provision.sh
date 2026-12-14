#!/usr/bin/env bash
# remote-provision.sh — runs INSIDE the guest (invoked by provision.sh
# over SSH as ctfbuilder, with sudo). Native build: real samba +
# a real nfs-kernel-server with a genuine no_root_squash export --
# the whole reason this tier ships a VM build at all (a shared
# multi-tenant Docker platform shouldn't grant per-team containers the
# privileged capabilities real NFS needs; see README.md for the
# Docker-side substitution this VM build does NOT make). Idempotent.
#
# Flags are STATIC (same convention as every other box's VM on this
# platform): derived once from a fixed release secret at provisioning
# time, baked into this image -- not per-deployment-secret like the
# Docker build. Reuses the box's own real flags/generate_flags.py
# verbatim (scp'd in by provision.sh), so there's exactly one place
# the HMAC formula lives, not two.
set -euo pipefail

: "${RELEASE_SECRET:?RELEASE_SECRET must be passed in (never hardcode it here -- this script is public)}"
export CTF_SECRET="$RELEASE_SECRET"
SVC_PASSWORD="Fathom-Crew2024!"  # fixed/narrative -- discoverable via the leaked maintenance backup, same for every team by design (matches the Docker build exactly)

flag() { python3 /tmp/generate_flags.py "$1"; }

echo "[*] Initializing Fathomline Crew Share server..."

echo "== svc_crew account (SMB + the SSH foothold; NO sudo rights on this build -- root only via the real NFS escalation) =="
sudo id -u svc_crew >/dev/null 2>&1 || sudo useradd -m -s /bin/bash svc_crew
echo "svc_crew:${SVC_PASSWORD}" | sudo chpasswd
echo -e "${SVC_PASSWORD}\n${SVC_PASSWORD}" | sudo smbpasswd -s -a svc_crew

echo "== Samba shares (crew, public; ops, unlisted but guest-accessible by name) =="
sudo mkdir -p /srv/shares/crew /srv/shares/ops
sudo tee /etc/samba/smb.conf >/dev/null <<'EOF'
[global]
    workgroup = FATHOMLINE
    server string = Fathomline Crew Share
    security = user
    map to guest = Bad User
    guest account = nobody
    log level = 0

[crew]
    path = /srv/shares/crew
    guest ok = yes
    browseable = yes
    read only = yes

[ops]
    path = /srv/shares/ops
    guest ok = yes
    browseable = no
    read only = yes
EOF

sudo tee /srv/shares/crew/welcome.txt >/dev/null <<EOF
Fathomline Crew Share
======================
Welcome aboard. Shift schedules and training docs live here.

Flag 1: $(flag 1)
EOF

sudo tee /srv/shares/crew/crew_roster.txt >/dev/null <<EOF
Crew Roster -- Q3
==================
M. Okonjo       -- Deck
T. Haddad       -- Deck
R. Lindqvist    -- Engineering
S. Faraday      -- Engineering

Note: engineering keeps their own share, not linked from here -- ask
IT if you need it. It's called "ops", same server.

Flag 2: $(flag 2)
EOF

sudo tee /srv/shares/ops/readme.txt >/dev/null <<EOF
Engineering Ops Share
======================
This share mirrors a subset of what's on the ship's own NFS export
(engineering logs, mounted at /srv/nfs/engineering) for anyone who'd
rather not deal with NFS directly.

Flag 3: $(flag 3)
EOF

sudo tee /srv/shares/ops/maintenance_backup.cfg >/dev/null <<EOF
# crewshare maintenance backup -- last touched by whoever set this up
[account]
user = svc_crew
password = ${SVC_PASSWORD}
notes = Reused for SSH too. Also: the NFS export for engineering logs
        was configured in a hurry and nobody ever checked the squash
        settings.

Flag 4: $(flag 4)
EOF
sudo chmod -R a+rX /srv/shares

echo "== svc_crew's home: SSH foothold (flag 5) + GTFOBins-style hint, but for NFS (flag 6) =="
HOME_DIR="/home/svc_crew"
flag 5 | sudo tee "$HOME_DIR/user.txt" >/dev/null
sudo tee "$HOME_DIR/notes.txt" >/dev/null <<EOF
To-do:
- Stop reusing the crewshare password everywhere (yeah, right).
- The NFS export for engineering logs is at /srv/nfs/engineering on
  this host. I didn't configure it and I don't fully trust it --
  never got around to checking what "no_root_squash" actually means
  or whether it's set here.

Flag 6: $(flag 6)
EOF
sudo chown -R svc_crew:svc_crew "$HOME_DIR"
sudo chmod 755 "$HOME_DIR"
sudo chmod 600 "$HOME_DIR/user.txt"
sudo chmod 644 "$HOME_DIR/notes.txt"

echo "== Real NFS export: /srv/nfs/engineering, no_root_squash (flag 7 readable by anyone who mounts it) =="
sudo mkdir -p /srv/nfs/engineering
sudo tee /srv/nfs/engineering/readme.txt >/dev/null <<EOF
Engineering Logs -- NFS Export
================================
Mounted read-write, exported with options nobody reviewed.

Flag 7: $(flag 7)
EOF
sudo chmod -R a+rwX /srv/nfs/engineering

sudo tee /etc/exports >/dev/null <<'EOF'
/srv/nfs/engineering *(rw,sync,no_subtree_check,no_root_squash,insecure)
EOF
sudo exportfs -ra

echo "== Root-only content, reachable ONLY via the real no_root_squash privesc (flags 8-10) =="
sudo mkdir -p /var/log
sudo tee /var/log/crewshare_ops.log >/dev/null <<EOF
[ops] NFS export added for the engineering team, squash settings never reviewed
[ops] svc_crew password unchanged since onboarding

Flag 8: $(flag 8)
EOF
sudo chown root:root /var/log/crewshare_ops.log
sudo chmod 600 /var/log/crewshare_ops.log

sudo tee /root/decommission_notes.txt >/dev/null <<EOF
This crew-share host was supposed to get its NFS export locked down
after the last audit. Never happened -- which is probably how you
got this far.

Flag 9: $(flag 9)
EOF
sudo chmod 600 /root/decommission_notes.txt

flag 10 | sudo tee /root/root.txt >/dev/null
sudo chmod 600 /root/root.txt

echo "== Enabling SSH password auth for svc_crew only (everyone else stays key-only) =="
sudo tee /etc/ssh/sshd_config.d/90-svc-crew-password-auth.conf >/dev/null <<'EOF'
Match User svc_crew
    PasswordAuthentication yes
EOF
sudo chmod 644 /etc/ssh/sshd_config.d/90-svc-crew-password-auth.conf
sudo sshd -t

echo "== Restarting services =="
sudo systemctl restart smbd nmbd
sudo systemctl enable smbd nmbd
sudo systemctl restart nfs-kernel-server
sudo systemctl enable nfs-kernel-server

# Same sshd socket-activation gotcha seen on other boxes' VM builds:
# kill any stray listener before restarting, or roughly half of new
# connections can be served by a stale process running an old sshd_config.
sudo pkill -9 -f 'sshd: /usr/sbin/sshd -D \[listener\]' 2>/dev/null || true
sleep 1
sudo systemctl restart ssh
sudo systemctl enable ssh

echo "Done."

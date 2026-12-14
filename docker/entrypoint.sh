#!/bin/bash
set -e

: "${CTF_SECRET:?CTF_SECRET must be set}"
export CTF_SECRET

flag() { python3 /opt/generate_flags.py "$1"; }

SVC_PASSWORD="Fathom-Crew2024!"  # fixed/narrative -- discoverable via the leaked maintenance backup, same for every team by design

echo "[*] Initializing Fathomline Crew Share server..."

# --- Linux account (also the SMB account, and the SSH foothold) --------
if ! id svc_crew &>/dev/null; then
    useradd -m -s /bin/bash svc_crew
fi
echo "svc_crew:${SVC_PASSWORD}" | chpasswd
mkdir -p /var/lib/samba/private
printf '%s\n%s\n' "${SVC_PASSWORD}" "${SVC_PASSWORD}" | smbpasswd -s -a svc_crew

mkdir -p /run/sshd

# --- Share content, flags substituted in place --------------------------
sed -i "s/FLAG1_PLACEHOLDER/$(flag 1)/" /srv/shares/crew/welcome.txt
sed -i "s/FLAG2_PLACEHOLDER/$(flag 2)/" /srv/shares/crew/crew_roster.txt
sed -i "s/FLAG3_PLACEHOLDER/$(flag 3)/" /srv/shares/ops/readme.txt
sed -i "s/FLAG4_PLACEHOLDER/$(flag 4)/" /srv/shares/ops/maintenance_backup.cfg
chmod -R a+rX /srv/shares

# --- svc_crew's home: SSH foothold (flag 5) + GTFOBins hint (flag 6) ---
HOME_DIR="/home/svc_crew"
echo "$(flag 5)" > "$HOME_DIR/user.txt"

cat << EOF > "$HOME_DIR/notes.txt"
To-do:
- Stop reusing the crewshare password everywhere (yeah, right).
- Someone set up /srv/nfs/engineering as an NFS export for the
  engineering logs on the real ship host -- this container doesn't
  run its own NFS server (see README for why), but IT gave me
  passwordless sudo on 'perl' ages ago for log-rotation scripts and
  never got around to asking for anything narrower.

Flag 6: $(flag 6)
EOF
chown -R svc_crew:svc_crew "$HOME_DIR"
chmod 600 "$HOME_DIR/user.txt"
chmod 644 "$HOME_DIR/notes.txt"

# --- A local mirror of the real ship's NFS-exported logs, readable  ----
# --- without escalation (flag 7) -- see README for the Docker/VM   ----
# --- NFS tradeoff this box makes.                                   ----
mkdir -p /srv/nfs-mirror/engineering
cat << EOF > /srv/nfs-mirror/engineering/readme.txt
Engineering Logs -- local mirror of the ship's NFS export
============================================================
The real export lives on the ship host itself; this container just
keeps a read-only mirror of what's on it, since it doesn't run its
own NFS server.

Flag 7: $(flag 7)
EOF
chmod -R a+rX /srv/nfs-mirror

# --- A root-only log, reachable via the 'perl' GTFOBins escape -------
# --- (flag 8) -- stands in for the real no_root_squash NFS privesc  ---
# --- this box's VM build performs instead (see README).             ---
mkdir -p /var/log
cat << EOF > /var/log/crewshare_ops.log
[ops] NFS export added for the engineering team, squash settings never reviewed
[ops] svc_crew password unchanged since onboarding

Flag 8: $(flag 8)
EOF
chown root:root /var/log/crewshare_ops.log
chmod 600 /var/log/crewshare_ops.log

# --- sudoers: svc_crew may run 'perl' as root, no password ------------
cat << 'EOF' > /etc/sudoers.d/svc_crew
svc_crew ALL=(ALL) NOPASSWD: /usr/bin/perl
EOF
chmod 440 /etc/sudoers.d/svc_crew

# --- Post-escalation checkpoint (flag 9) + final root flag (flag 10) --
mkdir -p /root
cat << EOF > /root/decommission_notes.txt
This crew-share host was supposed to get its NFS export locked down
after the last audit. Never happened -- which is probably how you
got this far.

Flag 9: $(flag 9)
EOF
chmod 600 /root/decommission_notes.txt

echo "$(flag 10)" > /root/root.txt
chmod 600 /root/root.txt

ssh-keygen -A

service smbd start
service nmbd start
exec /usr/sbin/sshd -D -e

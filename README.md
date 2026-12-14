# Fathomline -- Crew Share

![banner](banner.jpeg)

**Difficulty: Intermediate tier.** The third box of **Fathomline**, a
new 8-tier network-protocol-exploitation game -- a separate ladder
from [The Halcyon Protocol](https://github.com/A3lxq?tab=repositories&q=synnefo-)
series, telling one escalating security engagement against a regional
ferry/cargo shipping operator whose shoreside IT network and ships'
own operational-technology network were never properly segmented.

This box: a misconfigured anonymous SMB share pointing to a second,
unlisted share; a leaked maintenance credential; an SSH foothold via
password reuse; and a real NFS export configured with
`no_root_squash`, exploited the standard way (mount it as root from
your own attacking machine, drop a setuid root shell on it, run that
shell from the unprivileged foothold account). 10 real flags, no
decoys.

> "Whoever set up that NFS export never asked what `no_root_squash`
> actually does. Three boxes in, and that's the whole pattern --
> nobody asked what a service exposed, only whether it worked." — see
> [`STORY.md`](STORY.md) for the full case file.

## Running it

This box is built and provisioned per-team by
[ctf-orchestrator](https://github.com/A3lxq/CTF-orchestrator) (Docker
or Kubernetes backend) -- this repo holds the box's own source
(`docker/Dockerfile`, `docker/entrypoint.sh`, the per-team
`CTF_SECRET`/HMAC flag scheme) which the orchestrator pulls in as a git
submodule under its own `boxes-src/fathomline-intermediate-crewshare/`.

To build and run it standalone for testing:
```bash
cd docker
docker build -t ctf-boxes/fathomline-intermediate-crewshare:latest -f Dockerfile ..
docker run -d -e CTF_SECRET=<any-string> -p 445:445 -p 139:139 -p 22:22 \
    ctf-boxes/fathomline-intermediate-crewshare:latest
```

**Docker/VM tradeoff, disclosed up front**: a real kernel NFS server
needs privileged-container capabilities that a shared, multi-tenant
CTF platform shouldn't grant per-team containers. The **Docker**
build's SMB/credential-leak chain is identical to the VM build, but
its final escalation substitutes an equivalent-difficulty
`sudo`/GTFOBins misconfiguration (`perl`) instead of a real NFS
export. The **VM/OVA** build runs a real `nfs-kernel-server` with a
genuine `no_root_squash` export and the real mount-and-setuid privesc
-- see `vm/README.md`.

## Flag format

`HLC{xxxxxxxxxx}` -- submit exactly as found.

## Rules

- No decoy flags: everything matching the flag format is real and counts.
- Some things in this box are honeypots -- red herrings that cost you time,
  not flags. Nothing shaped like a flag is fake.
- Don't attack this box over a shared or public network.

## More

- [`STORY.md`](STORY.md) -- the in-universe case file

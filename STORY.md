# Case File 3: Crew Share

Case File 2's switchyard agent confirmed the pattern. This one shows
how far it actually reaches.

The crew share is the kind of thing nobody thinks to lock down --
shift schedules, training docs, a roster. Harmless, until the roster
itself points **Teodor Ibarra** at a second share nobody bothered to
list: engineering's own "ops" drive, sitting on the same server,
reachable the moment you know its name. A maintenance backup in there
hands over a credential -- reused for SSH, same as every other box so
far -- and a stray note about an NFS export nobody ever reviewed the
squash settings on.

That export is the real finding. `no_root_squash` on an NFS share
means root on whatever machine mounts it stays root on the files it
writes there -- and the engineering logs export was set up exactly
that way, on a share reachable from well outside the network segment
it should have stayed on.

Three boxes in, and the same root cause keeps surfacing in a new
shape each time: nobody at Fathomline ever asked what a service was
actually exposing, only whether it technically worked.

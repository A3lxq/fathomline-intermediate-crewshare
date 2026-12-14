FROM debian:12-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        samba samba-common-bin \
        openssh-server \
        sudo \
        python3 \
        perl \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /srv/shares/crew /srv/shares/ops

COPY docker/share-crew/ /srv/shares/crew/
COPY docker/share-ops/ /srv/shares/ops/
COPY docker/smb.conf /etc/samba/smb.conf
COPY docker/generate_flags.py /opt/generate_flags.py
COPY docker/entrypoint.sh /opt/entrypoint.sh
RUN chmod +x /opt/entrypoint.sh

EXPOSE 445 139 22

ENTRYPOINT ["/opt/entrypoint.sh"]

# Pi has no permission prompts: whatever its model writes, it runs. So it gets
# a container that holds one project folder and nothing else of the home
# directory. Built and started by bin/pi-box.
FROM node:24-bookworm-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends bash ca-certificates curl git python3 ripgrep socat \
    && rm -rf /var/lib/apt/lists/*

# --ignore-scripts: Pi's own install docs; it needs no install script.
ARG PI_VERSION=1.11.0
RUN npm install -g --ignore-scripts "@earendil-works/pi-coding-agent@${PI_VERSION}"

COPY entrypoint.sh /usr/local/bin/pi-entrypoint
# The caller's uid, so files in the project keep their owner.
ARG PI_UID=1000
RUN mkdir -p /pi/agent && chown -R "$PI_UID" /pi
ENV HOME=/pi PI_CODING_AGENT_DIR=/pi/agent PI_OFFLINE=1
USER $PI_UID
ENTRYPOINT ["pi-entrypoint"]

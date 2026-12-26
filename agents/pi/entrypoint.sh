#!/bin/sh
# The model server listens on the host's loopback only. bin/pi-box hands this
# container a socket to that one port; everything else on the host's loopback
# stays out of reach.
set -eu
socat TCP-LISTEN:11435,bind=127.0.0.1,fork,reuseaddr UNIX-CONNECT:/run/model/model.sock &
exec pi --provider muse --model "$PI_MODEL" "$@"

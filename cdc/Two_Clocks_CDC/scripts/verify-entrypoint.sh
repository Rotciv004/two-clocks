#!/bin/sh
set -eu
# Install once per requirements file and Python ABI. No network needed on subsequent runs.
key=$(sha256sum requirements.txt | cut -d' ' -f1)
dir="/opt/deps/$(python -c 'import sys; print(sys.implementation.cache_tag)')-$(uname -m)-$key"
if [ ! -f "$dir/.ready" ]; then
    tmp=$(mktemp -d /opt/deps/build.XXXXXXXX)
    python -m pip install --quiet --disable-pip-version-check --no-cache-dir --root-user-action=ignore \
        --only-binary=:all: --target "$tmp" -r requirements.txt
    touch "$tmp/.ready"
    mv -T "$tmp" "$dir" || test -f "$dir/.ready"
fi
export PYTHONPATH="$dir"
if [ "$1" = deps ]; then
    exec python -c 'import mysql.connector, psycopg, confluent_kafka; print("mysql-connector-python", mysql.connector.__version__, "psycopg", psycopg.__version__, "confluent-kafka", confluent_kafka.__version__)'
fi
if [ "$1" = incident-events ]; then
    shift
    exec python -m failures.events "$@"
fi
exec python verify.py "$@"

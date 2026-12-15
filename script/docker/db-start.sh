#!/usr/bin/env bash

# Add these arguments to deliberately slow down the database when working on performance issues
#
# --cpu-period=100000 --cpu-quota=50000 \
#
POSTGRES_VERSION=${1:-${POSTGRES_VERSION:-17}}
POSTGRES_CONTAINER_NAME=${2:-${POSTGRES_CONTAINER_NAME:-pact-broker-postgres}}
POSTGRES_PORT=${3:-${POSTGRES_PORT:-5432}}

docker run --name "${POSTGRES_CONTAINER_NAME}" \
	-e POSTGRES_PASSWORD=postgres \
	-p "${POSTGRES_PORT}":5432 \
	-v "$PWD":/data \
	-d postgres:"${POSTGRES_VERSION}"

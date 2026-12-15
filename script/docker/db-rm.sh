#!/usr/bin/env bash

POSTGRES_CONTAINER_NAME=${2:-${POSTGRES_CONTAINER_NAME:-pact-broker-postgres}}
docker rm -f "${POSTGRES_CONTAINER_NAME}"

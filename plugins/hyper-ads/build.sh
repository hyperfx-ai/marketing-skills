#!/usr/bin/env bash
# Builds the Hyper Ads plugin ZIP for the OpenAI plugin portal.
# The ZIP holds plugin.json, mcp.json, assets/ and every skills/hyper-ads-*
# skill of this repository. Output: dist/hyper-ads-<version>.zip.

set -euo pipefail

PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${PLUGIN_DIR}/../.." && pwd)"
VERSION="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "${PLUGIN_DIR}/plugin.json")"
STAGE="$(mktemp -d)"
trap 'rm -rf "${STAGE}"' EXIT

cp "${PLUGIN_DIR}/plugin.json" "${PLUGIN_DIR}/mcp.json" "${STAGE}/"
cp -R "${PLUGIN_DIR}/assets" "${STAGE}/assets"
mkdir -p "${STAGE}/skills"
for skill in "${REPO_DIR}"/skills/hyper-ads-*/; do
    cp -R "${skill}" "${STAGE}/skills/$(basename "${skill}")"
done

mkdir -p "${REPO_DIR}/dist"
OUT="${REPO_DIR}/dist/hyper-ads-${VERSION}.zip"
rm -f "${OUT}"
(cd "${STAGE}" && zip -qrX "${OUT}" . -x '.DS_Store' '*/.DS_Store')
echo "${OUT}"

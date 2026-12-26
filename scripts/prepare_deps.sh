#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
mkdir -p third_party
if [ ! -f third_party/libgrabkernel2/include/grabkernel.h ]; then
  rm -rf third_party/libgrabkernel2
  git clone --depth 1 https://github.com/alfiecg24/libgrabkernel2.git third_party/libgrabkernel2
fi
if [ ! -f third_party/partial/include/partial.h ]; then
  rm -rf third_party/partial
  git clone --depth 1 https://github.com/dhinakg/partial.git third_party/partial
fi
echo "deps ready"
ls third_party/libgrabkernel2/src third_party/partial/src

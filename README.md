# KernelCache Grab

iOS app that downloads the **exact** kernelcache for the running device from Apple CDN.

Includes **libgrabkernel2** + **partial** (no stubs).

Works in **Live Container** / sideloaded IPA.

## Usage

1. Install IPA (Live Container / TrollStore / signer)
2. Open app → **Скачать kernelcache**
3. File: `Library/Caches/KernelCacheGrab/kernelcache`

Needs **network**.

## CI

Push to `main` → builds IPA → artifact + GitHub Release.

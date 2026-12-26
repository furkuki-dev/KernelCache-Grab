# KernelCache Grab

Скачивает **точный** kernelcache для текущего device/build с CDN Apple.

## Зависимости

- [libgrabkernel2](https://github.com/alfiecg24/libgrabkernel2)
- [partial](https://github.com/dhinakg/partial)

CI и `scripts/prepare_deps.sh` клонируют их автоматически.

## Live Container

Да — unsigned IPA + сеть. Файл в Caches контейнера приложения.

## Сборка локально

```bash
./scripts/prepare_deps.sh
# open KernelCacheGrab.xcodeproj, add third_party/*.m to target if needed
```

## CI

Push → IPA → artifact + **GitHub Release**.

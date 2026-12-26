# KernelCache Grab

Простое iOS-приложение: на телефоне читает `hw.machine` + `kern.osversion` и качает **точный** kernelcache с CDN Apple (libgrabkernel2).

Файл: `Library/Caches/KernelCacheGrab/kernelcache`

## Важно

Это не дамп из NAND. Это скачивание того же билда firmware, что стоит на устройстве.

## Сборка

1. Добавь **libgrabkernel2** (+ `partial`) в target — без них кнопка покажет ошибку.
2. Bridging header: `KernelCacheApp/Bridging-Header.h`
3. Исходники: `KernelCacheApp/*` + `Sources/*`
4. Сеть на устройстве обязательна.

## API

```objc
NSString *path = kc_auto_fetch_kernelcache();
```

#pragma once
#include <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

NSString *kc_current_machine(void);
NSString *kc_current_build(void);
NSString * _Nullable kc_cached_kernelcache_path(void);
NSString * _Nullable kc_auto_fetch_kernelcache(void);

#ifdef __cplusplus
}
#endif

#pragma once
#include <Foundation/Foundation.h>
#ifdef __cplusplus
extern "C" {
#endif

NSString *kc_current_machine(void);
NSString *kc_current_product(void);
NSString *kc_current_build(void);
NSString *kc_current_board(void);

/// Path only if file exists AND contains expected build string.
NSString * _Nullable kc_cached_kernelcache_path(void);

/// Download for exact build; verify payload; reject wrong builds.
NSString * _Nullable kc_auto_fetch_kernelcache(void);

/// Delete cache files (force re-download).
void kc_clear_cache(void);

/// YES if file bytes contain expectedBuild (e.g. 24A446).
BOOL kc_file_matches_build(NSString *path, NSString *expectedBuild);

#ifdef __cplusplus
}
#endif

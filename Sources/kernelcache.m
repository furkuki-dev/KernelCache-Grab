#import "kernelcache.h"
#import <sys/sysctl.h>
#import "grabkernel.h"

static NSString *sysctl_str(const char *name) {
    size_t size = 0;
    sysctlbyname(name, NULL, &size, NULL, 0);
    if (size == 0) return @"unknown";
    char *buf = calloc(1, size);
    if (!buf) return @"unknown";
    sysctlbyname(name, buf, &size, NULL, 0);
    NSString *s = [NSString stringWithUTF8String:buf];
    free(buf);
    return s ?: @"unknown";
}

static NSString *cachesDir(void) {
    NSArray *paths = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES);
    NSString *base = paths.firstObject ?: NSTemporaryDirectory();
    NSString *dir = [base stringByAppendingPathComponent:@"KernelCacheGrab"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}

NSString *kc_current_machine(void) { return sysctl_str("hw.machine"); }
NSString *kc_current_product(void) { return sysctl_str("hw.product"); }
NSString *kc_current_build(void) { return sysctl_str("kern.osversion"); }
NSString *kc_current_board(void) { return sysctl_str("hw.target"); }

static NSString *namedPath(void) {
    return [cachesDir() stringByAppendingPathComponent:
            [NSString stringWithFormat:@"kernelcache.%@-%@",
             kc_current_machine(), kc_current_build()]];
}

static NSString *legacyPath(void) {
    return [cachesDir() stringByAppendingPathComponent:@"kernelcache"];
}

BOOL kc_file_matches_build(NSString *path, NSString *expectedBuild) {
    if (path.length == 0 || expectedBuild.length == 0) return NO;
    NSData *data = [NSData dataWithContentsOfFile:path options:NSDataReadingMappedIfSafe error:nil];
    if (!data || data.length < 64) return NO;
    NSData *needle = [expectedBuild dataUsingEncoding:NSUTF8StringEncoding];
    if (!needle) return NO;
    /* Scan mapped file for exact build id (IM4P/bvx2 still contains build strings). */
    const uint8_t *b = data.bytes;
    NSUInteger n = data.length;
    const uint8_t *p = needle.bytes;
    NSUInteger m = needle.length;
    if (m == 0 || m > n) return NO;
    for (NSUInteger i = 0; i + m <= n; i++) {
        if (memcmp(b + i, p, m) == 0) return YES;
    }
    return NO;
}

void kc_clear_cache(void) {
    NSFileManager *fm = NSFileManager.defaultManager;
    NSString *dir = cachesDir();
    for (NSString *name in [fm contentsOfDirectoryAtPath:dir error:nil]) {
        if ([name hasPrefix:@"kernelcache"]) {
            [fm removeItemAtPath:[dir stringByAppendingPathComponent:name] error:nil];
        }
    }
    NSLog(@"[KC] cache cleared");
}

NSString *kc_cached_kernelcache_path(void) {
    NSString *build = kc_current_build();
    NSString *named = namedPath();
    if ([[NSFileManager defaultManager] fileExistsAtPath:named] &&
        kc_file_matches_build(named, build)) {
        return named;
    }
    NSString *legacy = legacyPath();
    if ([[NSFileManager defaultManager] fileExistsAtPath:legacy] &&
        kc_file_matches_build(legacy, build)) {
        return legacy;
    }
    /* Stale/wrong cache — remove so we do not keep serving 24A417 for 24A446 */
    if ([[NSFileManager defaultManager] fileExistsAtPath:named]) {
        NSLog(@"[KC] rejecting cache %@ (build mismatch, want %@)", named, build);
        [[NSFileManager defaultManager] removeItemAtPath:named error:nil];
    }
    if ([[NSFileManager defaultManager] fileExistsAtPath:legacy]) {
        NSLog(@"[KC] rejecting legacy cache (build mismatch, want %@)", build);
        [[NSFileManager defaultManager] removeItemAtPath:legacy error:nil];
    }
    return nil;
}

static BOOL try_grab(NSString *osStr, NSString *build, NSString *model, NSString *board, NSString *outPath) {
    NSLog(@"[KC] try os=%@ build=%@ model=%@ board=%@ → %@",
          osStr, build, model, board, outPath);
    if (grab_kernelcache_for(osStr, build, model, board, outPath)) {
        if (kc_file_matches_build(outPath, build)) {
            NSLog(@"[KC] verified build %@ in file", build);
            return YES;
        }
        NSLog(@"[KC] REJECTED: file does not contain build %@", build);
        [[NSFileManager defaultManager] removeItemAtPath:outPath error:nil];
    }
    return NO;
}

NSString *kc_auto_fetch_kernelcache(void) {
    NSString *build = kc_current_build();
    NSString *machine = kc_current_machine();
    NSString *product = kc_current_product();
    NSString *board = kc_current_board();

    NSLog(@"[KC] device machine=%@ product=%@ board=%@ build=%@",
          machine, product, board, build);

    NSString *existing = kc_cached_kernelcache_path();
    if (existing) {
        NSLog(@"[KC] cache hit (verified) %@", existing);
        return existing;
    }

    NSString *outPath = namedPath();
    [[NSFileManager defaultManager] removeItemAtPath:outPath error:nil];
    [[NSFileManager defaultManager] removeItemAtPath:legacyPath() error:nil];

    /* 1) Explicit: iOS + exact build + product (hw.product — what libgrabkernel2 uses) */
    if (try_grab(@"iOS", build, product, board, outPath)) return outPath;

    /* 2) machine as model id (some AppleDB entries use iPhone16,1) */
    if (![machine isEqualToString:product]) {
        if (try_grab(@"iOS", build, machine, board, outPath)) return outPath;
    }

    /* 3) iPadOS label if somehow wrong idiom */
    if (try_grab(@"iPadOS", build, product, board, outPath)) return outPath;

    /* 4) library helper with build override only */
    NSLog(@"[KC] fallback grab_kernelcache_for_build_number %@", build);
    if (grab_kernelcache_for_build_number(build, outPath)) {
        if (kc_file_matches_build(outPath, build)) return outPath;
        NSLog(@"[KC] REJECTED build_number path — wrong payload");
        [[NSFileManager defaultManager] removeItemAtPath:outPath error:nil];
    }

    /* 5) last resort: current device API (may still be wrong — verify!) */
    NSLog(@"[KC] fallback grab_kernelcache()");
    if (grab_kernelcache(outPath)) {
        if (kc_file_matches_build(outPath, build)) return outPath;
        NSLog(@"[KC] REJECTED grab_kernelcache — file missing %@", build);
        [[NSFileManager defaultManager] removeItemAtPath:outPath error:nil];
    }

    NSLog(@"[KC] FAIL: could not obtain verified kernelcache for %@", build);
    return nil;
}

#import "kernelcache.h"
#import <sys/sysctl.h>

__attribute__((weak)) bool grab_kernelcache(NSString *outPath);
__attribute__((weak)) bool grab_kernelcache_for_build_number(NSString *build, NSString *outPath);

static NSString *sysctl_str(const char *name) {
    size_t size = 0;
    sysctlbyname(name, NULL, &size, NULL, 0);
    char *buf = calloc(1, size ? size : 1);
    if (size) sysctlbyname(name, buf, &size, NULL, 0);
    NSString *s = [NSString stringWithUTF8String:buf ?: "unknown"];
    free(buf);
    return s;
}

static NSString *cachesDir(void) {
    NSArray *paths = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES);
    NSString *base = paths.firstObject ?: NSTemporaryDirectory();
    NSString *dir = [base stringByAppendingPathComponent:@"KernelCacheGrab"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}

NSString *kc_current_machine(void) { return sysctl_str("hw.machine"); }
NSString *kc_current_build(void) { return sysctl_str("kern.osversion"); }

NSString *kc_cached_kernelcache_path(void) {
    NSString *path = [cachesDir() stringByAppendingPathComponent:@"kernelcache"];
    if ([[NSFileManager defaultManager] fileExistsAtPath:path]) return path;
    NSString *named = [NSString stringWithFormat:@"kernelcache.%@-%@", kc_current_machine(), kc_current_build()];
    path = [cachesDir() stringByAppendingPathComponent:named];
    return [[NSFileManager defaultManager] fileExistsAtPath:path] ? path : nil;
}

NSString *kc_auto_fetch_kernelcache(void) {
    NSString *existing = kc_cached_kernelcache_path();
    if (existing) {
        NSLog(@"[KC] cache hit %@", existing);
        return existing;
    }
    if (!grab_kernelcache && !grab_kernelcache_for_build_number) {
        NSLog(@"[KC] libgrabkernel2 not linked");
        return nil;
    }
    NSString *outPath = [cachesDir() stringByAppendingPathComponent:@"kernelcache"];
    NSLog(@"[KC] downloading for %@ / %@", kc_current_machine(), kc_current_build());
    if (grab_kernelcache && grab_kernelcache(outPath)) return outPath;
    if (grab_kernelcache_for_build_number &&
        grab_kernelcache_for_build_number(kc_current_build(), outPath)) return outPath;
    return nil;
}

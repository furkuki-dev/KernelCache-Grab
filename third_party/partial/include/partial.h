#ifndef partial_h
#define partial_h
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@interface Partial : NSObject {
    NSURL* _url;
    NSURLSession* _session;
    BOOL _isZip64;
    struct zip_end_of_central_directory* _endOfCentralDirectory;
    struct zip64_end_of_central_directory* _endOfCentralDirectory64;
    struct zip_central_directory_file_header* _centralDirectory;
    NSUInteger _centralDirectoryCount;
    NSMutableDictionary<NSString*, NSValue*>* _fileHeaders;
}
@property(readonly) NSUInteger size;
@property(readonly) NSArray<NSString*>* files;
- (nullable instancetype)initWithURL:(NSURL*)url error:(NSError**)error;
+ (nullable instancetype)partialZipWithURL:(NSURL*)url error:(NSError**)error;
- (nullable NSData*)getFileForPath:(NSString*)path error:(NSError**)error;
@end
NS_ASSUME_NONNULL_END
#endif

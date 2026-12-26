#ifndef appledb_h
#define appledb_h
#import <Foundation/Foundation.h>
NSString *getFirmwareURLFor(NSString *osStr, NSString *build, NSString *modelIdentifier, bool *isOTA);
NSString *getFirmwareURL(bool *isOTA);
#endif

//
//  NSFileManager+ORPaths.m
//  GIFs
//

#import "NSFileManager+ORPaths.h"

@implementation NSFileManager (ORPaths)

- (NSString *)pathForPrivateFile:(NSString *)file
{
    NSURL *appSupport = [[self URLsForDirectory:NSApplicationSupportDirectory
                                      inDomains:NSUserDomainMask] firstObject];

    NSString *appName = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleName"];
    if (appName.length == 0) appName = @"GIFs";

    NSURL *directory = [appSupport URLByAppendingPathComponent:appName isDirectory:YES];
    [self createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:NULL];

    return [[directory URLByAppendingPathComponent:file] path];
}

@end

//
//  NSFileManager+ORPaths.h
//  GIFs
//
//  Replaces the StandardPaths pod's -pathForPrivateFile:, returning a path
//  inside the app's Application Support directory (creating it if needed).
//

#import <Foundation/Foundation.h>

@interface NSFileManager (ORPaths)

- (NSString *)pathForPrivateFile:(NSString *)file;

@end

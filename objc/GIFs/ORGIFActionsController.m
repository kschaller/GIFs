//
//  ORGIFActionsController.m
//  GIFs
//
//  Created by Bryan Luby on 5/25/15.
//  Copyright (c) 2015 Orta Therox. All rights reserved.
//

#import "ORGIFActionsController.h"
#import <Cocoa/Cocoa.h>

@implementation ORGIFActionsController

+ (void)copyGIFDownloadURLToClipboard:(NSURL *)downloadURL
{
    [[NSPasteboard generalPasteboard] clearContents];
    [[NSPasteboard generalPasteboard] writeObjects:@[downloadURL.absoluteString]];
}

+ (void)copyGIFMarkdownToClipboardWithSourceTitle:(NSString *)sourceTitle downloadURL:(NSURL *)downloadURL
{
    [[NSPasteboard generalPasteboard] clearContents];
    NSString *markdown = [NSString stringWithFormat:@"![%@](%@)", sourceTitle, downloadURL];
    [[NSPasteboard generalPasteboard] writeObjects:@[markdown]];
}

+ (void)openGIFDownloadURLInBrowser:(NSURL *)downloadURL
{
    [self openURL:downloadURL];
}

+ (void)openGIFContextURLInBrowser:(NSURL *)contextURL
{
    [self openURL:contextURL];
}

+ (void)openURL:(NSURL *)URL
{
    [[NSWorkspace sharedWorkspace] openURL:URL];
}

+ (void)downloadGIFWithURL:(NSURL *)downloadURL completion:(void(^)(BOOL success, NSError *error))completion
{
    NSSavePanel *savePanel = [NSSavePanel savePanel];
    savePanel.allowedFileTypes = @[@"gif"];
    savePanel.canCreateDirectories = YES;
    savePanel.allowsOtherFileTypes = NO;
    savePanel.canSelectHiddenExtension = YES;

    NSString *downloadDirectoryPath = [ NSSearchPathForDirectoriesInDomains(NSDownloadsDirectory, NSUserDomainMask, YES) firstObject];
    NSURL *downloadDirectoryURL = [NSURL fileURLWithPath:downloadDirectoryPath];
    static NSURL * lastUserSelectedDirectoryURL = nil;
    savePanel.directoryURL = lastUserSelectedDirectoryURL ? lastUserSelectedDirectoryURL : downloadDirectoryURL;
    savePanel.nameFieldStringValue = downloadURL.lastPathComponent;

    [savePanel beginWithCompletionHandler:^(NSInteger result) {
        if (result != NSModalResponseOK) return;
        lastUserSelectedDirectoryURL = savePanel.directoryURL;
        NSURL *destinationURL = savePanel.URL;

        NSURLSessionDataTask *task =
        [[NSURLSession sharedSession] dataTaskWithURL:downloadURL
                                    completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            BOOL success = NO;
            NSError *resultError = error;

            if (data && !error) {
                success = [data writeToURL:destinationURL options:NSDataWritingAtomic error:&resultError];
                if (!success) {
                    NSString *errorString = NSLocalizedString(@"Failed to save file", @"Failed to save file");
                    if (!resultError) {
                        resultError = [NSError errorWithDomain:NSCocoaErrorDomain
                                                          code:NSFileWriteUnknownError
                                                      userInfo:@{NSLocalizedDescriptionKey: errorString}];
                    }
                    NSLog(@"%@", errorString);
                } else {
                    NSLog(@"Successfully downloaded file.");
                }
            } else {
                NSLog(@"Fetch failed: %@", error);
            }

            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) completion(success, success ? nil : resultError);
            });
        }];
        [task resume];
    }];
}

@end

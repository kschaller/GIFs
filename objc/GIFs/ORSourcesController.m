//
//  ORSourcesController.m
//  GIFs
//
//  Created by Orta on 14/11/2013.
//  Copyright (c) 2013 Orta Therox. All rights reserved.
//

#import "ORSourcesController.h"

@implementation ORSourcesController

// Pings a URL to validate a source, flipping the save button's tick image.
- (void)validateURLString:(NSString *)path forButton:(NSButton *)button
{
    NSURL *url = path ? [NSURL URLWithString:path] : nil;
    if (!url) {
        button.image = [NSImage imageNamed:@"tick"];
        return;
    }

    NSURLSessionDataTask *task =
    [[NSURLSession sharedSession] dataTaskWithURL:url
                                completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        BOOL ok = (error == nil) &&
            (![response isKindOfClass:[NSHTTPURLResponse class]] ||
             ((NSHTTPURLResponse *)response).statusCode < 400);
        dispatch_async(dispatch_get_main_queue(), ^{
            button.image = [NSImage imageNamed:ok ? @"tick_active" : @"tick"];
        });
    }];
    [task resume];
}

- (IBAction)tumblrTextfieldChanged:(NSTextField *)sender {
    NSString *path = [NSString stringWithFormat:@"%@/api/read/json", sender.stringValue];
    [self validateURLString:path forButton:self.tumblrSaveButton];
}

- (IBAction)tumblrSavedTapped:(id)sender {
    [self.menuController addNewTumblr:self.tumblrURLTextField.stringValue];
    [self.sourcePopover performClose:self];
}

- (IBAction)redditTextFieldChanged:(NSTextField *)sender
{
    NSString *path = [NSString stringWithFormat:@"https://www.reddit.com%@.json", sender.stringValue];
    [self validateURLString:path forButton:self.redditSaveButton];
}

- (IBAction)redditSaveTapped:(id)sender
{
    [self.menuController addNewSubreddit:self.redditTextField.stringValue];
    [self.sourcePopover performClose:self];
}

@end

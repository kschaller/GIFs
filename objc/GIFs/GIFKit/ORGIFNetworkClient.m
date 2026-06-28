//
//  ORGIFNetworkClient.m
//  GIFs
//
//  Lightweight URLSession-based JSON fetch, replacing AFNetworking.
//

#import "ORGIFNetworkClient.h"

@implementation ORGIFNetworkClient

+ (void)fetchJSONFromURLString:(NSString *)urlString
                    completion:(void (^)(id json, NSError *error))completion
{
    NSURL *url = urlString ? [NSURL URLWithString:urlString] : nil;
    if (!url) {
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(nil, [NSError errorWithDomain:@"ORGIFNetworkClient"
                                                    code:NSURLErrorBadURL
                                                userInfo:@{NSLocalizedDescriptionKey: @"Invalid URL"}]);
            });
        }
        return;
    }

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    // Reddit (and good manners) require a descriptive User-Agent; the old
    // AFNetworking default is now rejected with HTTP 429.
    [request setValue:@"GIFs/1.1 (macOS; +https://github.com/orta/GIFs)"
   forHTTPHeaderField:@"User-Agent"];

    NSURLSessionDataTask *task =
    [[NSURLSession sharedSession] dataTaskWithRequest:request
                                    completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        id json = nil;
        NSError *jsonError = error;
        if (data && !error) {
            json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
        }
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(json, json ? nil : jsonError);
            });
        }
    }];
    [task resume];
}

@end

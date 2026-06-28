//
//  ORGIFNetworkClient.h
//  GIFs
//
//  Lightweight URLSession-based JSON fetch, replacing AFNetworking.
//

#import <Foundation/Foundation.h>

@interface ORGIFNetworkClient : NSObject

// Performs a GET for the given URL string, parses the response as JSON, and
// calls completion on the main queue. On failure, json is nil and error is set.
+ (void)fetchJSONFromURLString:(NSString *)urlString
                    completion:(void (^)(id json, NSError *error))completion;

@end

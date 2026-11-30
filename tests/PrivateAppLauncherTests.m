#import "PrivateAppLauncher.h"
#include <assert.h>

@interface MockWorkspace : NSObject
+ (instancetype)defaultWorkspace;
- (BOOL)openApplicationWithBundleID:(NSString *)bundleID;
@end
@implementation MockWorkspace
+ (instancetype)defaultWorkspace { return [self new]; }
- (BOOL)openApplicationWithBundleID:(NSString *)bundleID {
    return [bundleID isEqualToString:@"test.accepted"];
}
@end

@interface NoFactory : NSObject @end
@implementation NoFactory @end

@interface BadFactory : NSObject
+ (NSInteger)defaultWorkspace;
@end
@implementation BadFactory
+ (NSInteger)defaultWorkspace { abort(); }
@end

@interface NilWorkspace : NSObject
+ (instancetype)defaultWorkspace;
@end
@implementation NilWorkspace
+ (instancetype)defaultWorkspace { return nil; }
@end

@interface NoOpen : NSObject
+ (instancetype)defaultWorkspace;
@end
@implementation NoOpen
+ (instancetype)defaultWorkspace { return [self new]; }
@end

@interface WrongReturn : NSObject
+ (instancetype)defaultWorkspace;
- (void)openApplicationWithBundleID:(NSString *)bundleID;
@end
@implementation WrongReturn
+ (instancetype)defaultWorkspace { return [self new]; }
- (void)openApplicationWithBundleID:(NSString *)bundleID { abort(); }
@end

@interface WrongArgument : NSObject
+ (instancetype)defaultWorkspace;
- (BOOL)openApplicationWithBundleID:(NSInteger)bundleID;
@end
@implementation WrongArgument
+ (instancetype)defaultWorkspace { return [self new]; }
- (BOOL)openApplicationWithBundleID:(NSInteger)bundleID { abort(); }
@end

@interface ThrowingWorkspace : MockWorkspace @end
@implementation ThrowingWorkspace
- (BOOL)openApplicationWithBundleID:(NSString *)bundleID {
    @throw [NSException exceptionWithName:@"MockException" reason:@"test" userInfo:nil];
}
@end

int main(void) {
    @autoreleasepool {
        assert(QSOpenPrivateApplicationWithClass(MockWorkspace.class, @"test.accepted") == QSPrivateLaunchResultAccepted);
        assert(QSOpenPrivateApplicationWithClass(MockWorkspace.class, @"test.declined") == QSPrivateLaunchResultDeclined);
        assert(QSOpenPrivateApplicationWithClass(Nil, @"test") == QSPrivateLaunchResultClassUnavailable);
        assert(QSOpenPrivateApplicationWithClass(NoFactory.class, @"test") == QSPrivateLaunchResultFactoryUnavailable);
        assert(QSOpenPrivateApplicationWithClass(BadFactory.class, @"test") == QSPrivateLaunchResultSignatureMismatch);
        assert(QSOpenPrivateApplicationWithClass(NilWorkspace.class, @"test") == QSPrivateLaunchResultWorkspaceUnavailable);
        assert(QSOpenPrivateApplicationWithClass(NoOpen.class, @"test") == QSPrivateLaunchResultMethodUnavailable);
        assert(QSOpenPrivateApplicationWithClass(WrongReturn.class, @"test") == QSPrivateLaunchResultSignatureMismatch);
        assert(QSOpenPrivateApplicationWithClass(WrongArgument.class, @"test") == QSPrivateLaunchResultSignatureMismatch);
        assert(QSOpenPrivateApplicationWithClass(ThrowingWorkspace.class, @"test") == QSPrivateLaunchResultException);
        puts("Private launch bridge: 10 mock-runtime checks passed.");
    }
    return 0;
}

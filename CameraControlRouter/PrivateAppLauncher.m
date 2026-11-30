#import "PrivateAppLauncher.h"
#import <objc/runtime.h>
#include <stdlib.h>
#include <string.h>

// Only the two selectors we use. No copied private framework header or
// link-time reference to a private class is necessary.
@protocol QSLaunchWorkspace
+ (id<QSLaunchWorkspace>)defaultWorkspace;
- (BOOL)openApplicationWithBundleID:(NSString *)bundleID;
@end

static BOOL ReturnMatches(Method method, const char *expected) {
    char *type = method_copyReturnType(method);
    BOOL matches = type != NULL && strcmp(type, expected) == 0;
    free(type);
    return matches;
}

static BOOL HasObjectArgument(Method method, unsigned int index) {
    char *type = method_copyArgumentType(method, index);
    BOOL matches = type != NULL && type[0] == '@' && type[1] != '?';
    free(type);
    return matches;
}

static QSPrivateLaunchResult OpenWithWorkspaceClass(Class cls, NSString *bundleID) {
    if (cls == Nil) return QSPrivateLaunchResultClassUnavailable;
    @try {
        SEL factory = @selector(defaultWorkspace);
        Method make = class_getClassMethod(cls, factory);
        if (!make) return QSPrivateLaunchResultFactoryUnavailable;
        if (method_getNumberOfArguments(make) != 2 || !ReturnMatches(make, @encode(id))) {
            return QSPrivateLaunchResultSignatureMismatch;
        }

        Class<QSLaunchWorkspace> workspaceClass = (Class<QSLaunchWorkspace>)cls;
        id<QSLaunchWorkspace> workspace = [workspaceClass defaultWorkspace];
        if (!workspace) return QSPrivateLaunchResultWorkspaceUnavailable;

        SEL selector = @selector(openApplicationWithBundleID:);
        Method open = class_getInstanceMethod(object_getClass(workspace), selector);
        if (!open || ![(id)workspace respondsToSelector:selector]) {
            return QSPrivateLaunchResultMethodUnavailable;
        }

        // Older runtime headers disagree on the return type. Never call an
        // incompatible signature using a guessed ABI.
        if (method_getNumberOfArguments(open) != 3 ||
            !ReturnMatches(open, @encode(BOOL)) ||
            !HasObjectArgument(open, 2)) {
            return QSPrivateLaunchResultSignatureMismatch;
        }

        return [workspace openApplicationWithBundleID:bundleID]
            ? QSPrivateLaunchResultAccepted : QSPrivateLaunchResultDeclined;
    } @catch (__unused NSException *exception) {
        return QSPrivateLaunchResultException;
    }
}

QSPrivateLaunchResult QSOpenPrivateApplication(NSString *bundleID) {
    return OpenWithWorkspaceClass(NSClassFromString(@"LSApplicationWorkspace"), bundleID);
}

#if QS_BRIDGE_TESTING
QSPrivateLaunchResult QSOpenPrivateApplicationWithClass(Class cls, NSString *bundleID) {
    return OpenWithWorkspaceClass(cls, bundleID);
}
#endif

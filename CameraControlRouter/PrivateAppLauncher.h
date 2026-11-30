#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, QSPrivateLaunchResult) {
    QSPrivateLaunchResultAccepted,
    QSPrivateLaunchResultDeclined,
    QSPrivateLaunchResultClassUnavailable,
    QSPrivateLaunchResultFactoryUnavailable,
    QSPrivateLaunchResultWorkspaceUnavailable,
    QSPrivateLaunchResultMethodUnavailable,
    QSPrivateLaunchResultSignatureMismatch,
    QSPrivateLaunchResultException
};

/// AltStore only. Call on the main thread.
FOUNDATION_EXPORT QSPrivateLaunchResult QSOpenPrivateApplication(NSString *bundleID);

#if QS_BRIDGE_TESTING
FOUNDATION_EXPORT QSPrivateLaunchResult QSOpenPrivateApplicationWithClass(
    Class _Nullable workspaceClass, NSString *bundleID);
#endif

NS_ASSUME_NONNULL_END

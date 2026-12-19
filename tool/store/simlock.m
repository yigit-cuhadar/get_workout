// Locks the simulator it runs in, as its lock button does, by asking
// SpringBoard (the private SpringBoardServices): Xcode's HID client, which
// idb presses buttons with, reaches no button on Xcode 27. capture.sh builds
// it once for the simulator, with simlock.plist as its entitlements section
// (a simulator reads entitlements from there, not from the signature), and
// runs it with `xcrun simctl spawn <udid> build/store/simlock`.
// Exits non-zero when SpringBoard does not lock; capture.sh then waits for
// the device to be locked by hand. Only a restart unlocks it again.
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <objc/message.h>

int main(void) {
  @autoreleasepool {
    if (!dlopen("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices", RTLD_NOW)) {
      return 2;
    }
    id service = [NSClassFromString(@"SBSLockScreenService") new];
    SEL lock = NSSelectorFromString(@"lockDeviceAnimated:withCompletion:");
    if (![service respondsToSelector:lock]) return 3;
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    __block BOOL locked = NO;
    void (^completion)(BOOL) = ^(BOOL ok) {
      locked = ok;
      dispatch_semaphore_signal(done);
    };
    ((void (*)(id, SEL, BOOL, id))objc_msgSend)(service, lock, NO, completion);
    BOOL late = dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC)) != 0;
    // The service throws when released without it.
    ((void (*)(id, SEL))objc_msgSend)(service, NSSelectorFromString(@"invalidate"));
    return late ? 4 : locked ? 0 : 1;
  }
}

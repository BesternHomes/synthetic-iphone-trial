#import <UIKit/UIKit.h>

@interface TrialAppDelegate : UIResponder <UIApplicationDelegate>
@end

@implementation TrialAppDelegate
@end

@interface TrialSceneDelegate : UIResponder <UIWindowSceneDelegate>
@property(nonatomic, strong) UIWindow *window;
@end

@implementation TrialSceneDelegate
- (void)scene:(UIScene *)scene
    willConnectToSession:(UISceneSession *)session
                 options:(UISceneConnectionOptions *)options {
    (void)session;
    (void)options;
    if (![scene isKindOfClass:UIWindowScene.class]) return;

    UIViewController *controller = [UIViewController new];
    UIView *view = controller.view;
    view.backgroundColor = UIColor.systemBackgroundColor;

    UILabel *label = [UILabel new];
    label.text = @"Synthetic iPhone test";
    label.textColor = UIColor.labelColor;
    label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle2];
    label.adjustsFontForContentSizeCategory = YES;
    label.textAlignment = NSTextAlignmentCenter;
    label.numberOfLines = 0;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [view addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.centerXAnchor constraintEqualToAnchor:view.safeAreaLayoutGuide.centerXAnchor],
        [label.centerYAnchor constraintEqualToAnchor:view.safeAreaLayoutGuide.centerYAnchor],
        [label.widthAnchor constraintLessThanOrEqualToAnchor:view.safeAreaLayoutGuide.widthAnchor constant:-32]
    ]];

    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.rootViewController = controller;
    [self.window makeKeyAndVisible];
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(TrialAppDelegate.class));
    }
}

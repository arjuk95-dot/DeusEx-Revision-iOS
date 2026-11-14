// iOS bootstrap added for the Arjuk port; not part of upstream DXEngine.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#include "Utils/IOSFramePacing.h"
#include "Utils/IOSPersonaNav.h"
#include "../../DXWidgets/src/window/sdl3/ios_touch_state.h"
#include <SDL3/SDL.h>
#include "Precomp.h"
#include "GameApp.h"
#include "LauncherSettings.h"
#include "Utils/File.h"
#include "SandboxPaths.h"
#include "RevisionLaunch.h"
#include "Utils/MobilePresentation.h"
#include "Package/IniFile.h"
#include <cstdio>
#include <exception>

// Persona tabs are live game actions, not hardcoded menu labels/key guesses.
@interface DXEPersonaTab : UIButton
@property(nonatomic) uint32_t generation;
@property(nonatomic) NSUInteger itemIndex;
- (void)activateTab;
@end
@implementation DXEPersonaTab
- (void)activateTab { IOSPersonaNav::Request(self.generation,self.itemIndex); }
@end
static void DXERefreshPersonaNav(UIWindow* window) {
    static UIScrollView* bar = nil;
    static UIStackView* row = nil;
    static uint32_t generation = 0;
    if (!bar || bar.window != window) {
        [bar removeFromSuperview];
        bar = [[UIScrollView alloc] initWithFrame:CGRectZero];
        bar.translatesAutoresizingMaskIntoConstraints = NO;
        bar.backgroundColor = [UIColor colorWithRed:.12 green:.11 blue:.07 alpha:.98];
        bar.showsHorizontalScrollIndicator = YES;
        bar.alwaysBounceHorizontal = NO;
        row = [[UIStackView alloc] initWithFrame:CGRectZero];
        row.axis = UILayoutConstraintAxisHorizontal; row.spacing = 4;
        row.translatesAutoresizingMaskIntoConstraints = NO;
        [bar addSubview:row]; [window addSubview:bar];
        [NSLayoutConstraint activateConstraints:@[
            [bar.leadingAnchor constraintEqualToAnchor:window.safeAreaLayoutGuide.leadingAnchor],
            [bar.trailingAnchor constraintEqualToAnchor:window.safeAreaLayoutGuide.trailingAnchor],
            [bar.topAnchor constraintEqualToAnchor:window.safeAreaLayoutGuide.topAnchor],
            [bar.heightAnchor constraintEqualToConstant:48],
            [row.leadingAnchor constraintEqualToAnchor:bar.contentLayoutGuide.leadingAnchor constant:4],
            [row.trailingAnchor constraintEqualToAnchor:bar.contentLayoutGuide.trailingAnchor constant:-4],
            [row.topAnchor constraintEqualToAnchor:bar.contentLayoutGuide.topAnchor constant:2],
            [row.bottomAnchor constraintEqualToAnchor:bar.contentLayoutGuide.bottomAnchor constant:-2],
            [row.heightAnchor constraintEqualToConstant:44]
        ]];
        generation=0;
    }
    auto snapshot=IOSPersonaNav::Read();
    bar.hidden=snapshot.items.empty() || IOSTouch::IsEditing();
    if (bar.hidden) return;
    if (generation != snapshot.generation) {
        for (UIView* old in row.arrangedSubviews) { [row removeArrangedSubview:old]; [old removeFromSuperview]; }
        for (size_t i=0;i<snapshot.items.size();++i) {
            const auto& item=snapshot.items[i];
            DXEPersonaTab* button=[DXEPersonaTab buttonWithType:UIButtonTypeSystem];
            button.generation=snapshot.generation; button.itemIndex=i;
            button.enabled=item.enabled;
            NSString* label=[[NSString alloc] initWithBytes:item.label.data() length:item.label.size() encoding:NSUTF8StringEncoding];
            [button setTitle:label ?: @"?" forState:UIControlStateNormal];
            button.titleLabel.font=[UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
            [button setTitleColor:[UIColor colorWithRed:.94 green:.84 blue:.50 alpha:1] forState:UIControlStateNormal];
            [button setTitleColor:[UIColor colorWithWhite:.55 alpha:1] forState:UIControlStateDisabled];
            button.contentEdgeInsets=UIEdgeInsetsMake(0,12,0,12);
            button.layer.cornerRadius=5; button.layer.borderWidth=1;
            button.layer.borderColor=[UIColor colorWithRed:.48 green:.42 blue:.25 alpha:1].CGColor;
            [button.widthAnchor constraintGreaterThanOrEqualToConstant:72].active=YES;
            [button addTarget:button action:@selector(activateTab) forControlEvents:UIControlEventTouchUpInside];
            [row addArrangedSubview:button];
        }
        generation=snapshot.generation;
    }
    [window bringSubviewToFront:bar];
}

// Native-resolution comparison badge. Tap to select a render cap, not display Hz.
@interface DXEFPSButton : UIButton
@property(nonatomic) double renderedFPS;
@property(nonatomic) int sceneWidth;
@property(nonatomic) int sceneHeight;
@property(nonatomic) float sceneScale;
- (void)showOptions;
- (void)longPressOptions:(UILongPressGestureRecognizer*)gesture;
- (void)toggleCap;
- (void)refreshTitle;
@end
@implementation DXEFPSButton
- (void)toggleCap {
    if (IOSTouch::IsEditing()) { IOSTouch::SetEditing(false); [self refreshTitle]; }
    else [self showOptions];
}
- (void)longPressOptions:(UILongPressGestureRecognizer*)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) [self showOptions];
}
- (void)showOptions {
    UIViewController* host = self.window.rootViewController;
    while (host.presentedViewController) host = host.presentedViewController;
    if (!host || [host isKindOfClass:UIAlertController.class]) return;
    UIAlertController* menu = [UIAlertController alertControllerWithTitle:@"Rendering options"
        message:[NSString stringWithFormat:@"Actual scene: %d x %d (%.0f%%). Higher resolution improves clarity but costs performance. FPS is measured renders, not screen Hz.", self.sceneWidth, self.sceneHeight, self.sceneScale*100]
        preferredStyle:UIAlertControllerStyleActionSheet];
    [menu addAction:[UIAlertAction actionWithTitle:@"Edit controls" style:UIAlertActionStyleDefault handler:^(UIAlertAction* action) {
        IOSTouch::SetEditing(true);
        [self refreshTitle];
    }]];
    for (NSNumber* value in @[@60, @120]) {
        const int cap = value.intValue;
        NSString* label = [NSString stringWithFormat:@"%d FPS cap%@", cap, cap == IOSFramePacing::Cap() ? @" (selected)" : @""];
        [menu addAction:[UIAlertAction actionWithTitle:label style:UIAlertActionStyleDefault handler:^(UIAlertAction* action) {
            IOSFramePacing::SetCap(cap);
            [[NSUserDefaults standardUserDefaults] setInteger:cap forKey:@"DXE.Mobile.RenderFPSCap"];
            [self refreshTitle];
        }]];
    }
    NSArray<NSString*>* labels = @[@"Resolution 0.5x - performance", @"Resolution 0.67x - balanced", @"Resolution 1x - full native"];
    for (int choice=2; choice<=4; ++choice) {
        [menu addAction:[UIAlertAction actionWithTitle:labels[choice-2] style:UIAlertActionStyleDefault handler:^(UIAlertAction* action) {
            IOSFramePacing::RequestScale(choice);
            [[NSUserDefaults standardUserDefaults] setInteger:choice forKey:@"DXE.Mobile.RenderScaleChoice"];
        }]];
    }
    [menu addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    menu.popoverPresentationController.sourceView = self;
    menu.popoverPresentationController.sourceRect = self.bounds;
    [host presentViewController:menu animated:YES completion:nil];
}
- (void)refreshTitle {
    if (IOSTouch::IsEditing()) {
        [self setTitle:@"Done editing\nTap to save controls" forState:UIControlStateNormal];
        self.accessibilityLabel = @"Done editing. Save controls.";
        return;
    }
    NSString* measured = self.renderedFPS > 0 ? [NSString stringWithFormat:@"%.0f", self.renderedFPS] : @"--";
    [self setTitle:[NSString stringWithFormat:@"Render %@ FPS | cap %d\n%d x %d | tap for options", measured, IOSFramePacing::Cap(), self.sceneWidth, self.sceneHeight] forState:UIControlStateNormal];
    self.accessibilityLabel = [NSString stringWithFormat:@"Rendered %@ frames per second. Limit %d. Scene %d by %d. Rendering options.", measured, IOSFramePacing::Cap(), self.sceneWidth, self.sceneHeight];
}
@end
void DXEUpdateFPSOverlay(double fps, int width, int height, float scale) {
    // Counter bounds updates to twice per second. UIKit stays on its main queue.
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow* window = nil;
        for (UIScene* scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState != UISceneActivationStateForegroundActive) continue;
            for (UIWindow* candidate in ((UIWindowScene*)scene).windows)
                if (candidate.isKeyWindow) { window = candidate; break; }
            if (window) break;
        }
        if (!window) return;
        DXERefreshPersonaNav(window);
        static DXEFPSButton* badge = nil;
        if (!badge || badge.window != window) {
            [badge removeFromSuperview];
            badge = [[DXEFPSButton alloc] initWithFrame:CGRectZero];
            badge.translatesAutoresizingMaskIntoConstraints = NO;
            badge.backgroundColor = [UIColor colorWithWhite:0.04 alpha:0.75];
            badge.layer.cornerRadius = 7;
            badge.titleLabel.font = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium];
            badge.titleLabel.numberOfLines = 2;
            badge.titleLabel.textAlignment = NSTextAlignmentCenter;
            [badge addTarget:badge action:@selector(toggleCap) forControlEvents:UIControlEventTouchUpInside];
            [badge addGestureRecognizer:[[UILongPressGestureRecognizer alloc] initWithTarget:badge action:@selector(longPressOptions:)]];
            [window addSubview:badge];
            // Left gutter, below the health HUD: never cover the Persona tab strip.
            [NSLayoutConstraint activateConstraints:@[
                [badge.leadingAnchor constraintEqualToAnchor:window.safeAreaLayoutGuide.leadingAnchor constant:6],
                [badge.topAnchor constraintEqualToAnchor:window.safeAreaLayoutGuide.topAnchor constant:108],
                [badge.widthAnchor constraintEqualToConstant:170],
                [badge.heightAnchor constraintEqualToConstant:44]
            ]];
        }
        badge.renderedFPS = fps;
        badge.sceneWidth = width; badge.sceneHeight = height; badge.sceneScale = scale;
        [badge refreshTitle];
        [window bringSubviewToFront:badge];
    });
}

// Choose before the game creates its renderer. No GPU work is running while
// this native launch prompt pumps UIKit events; cancel/background never mutates
// the game's INI or saves. A selection persists only in the port's own defaults.
static float DXEChooseLaunchScale(float current)
{
    __block float selected = current;
    void (^choose)(void) = ^{
        UIWindow* previous = nil;
        UIWindowScene* activeScene = nil;
        for (UIScene* scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            if (scene.activationState == UISceneActivationStateForegroundActive) {
                activeScene = (UIWindowScene*)scene;
                for (UIWindow* candidate in activeScene.windows) if (candidate.isKeyWindow) previous = candidate;
                break;
            }
        }
        UIWindow* promptWindow = activeScene ? [[UIWindow alloc] initWithWindowScene:activeScene] : [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
        UIViewController* host = [[UIViewController alloc] init];
        host.view.backgroundColor = UIColor.blackColor;
        promptWindow.rootViewController = host;
        [promptWindow makeKeyAndVisible];
        __block BOOL chosen = NO;
        UIAlertController* prompt = [UIAlertController alertControllerWithTitle:@"Deus Ex render scale"
            message:@"Choose scene resolution for this launch. 1x is sharpest; 0.67x and 0.5x reduce GPU load. VSync remains off."
            preferredStyle:UIAlertControllerStyleAlert];
        NSArray<NSString*>* titles = @[@"1x - full resolution", @"0.67x - balanced", @"0.5x - performance"];
        const int choices[] = {4,3,2};
        for (int i=0;i<3;++i) {
            const int choice = choices[i];
            [prompt addAction:[UIAlertAction actionWithTitle:titles[i] style:UIAlertActionStyleDefault handler:^(UIAlertAction* action) {
                selected = IOSFramePacing::ScaleForChoice(choice);
                [[NSUserDefaults standardUserDefaults] setInteger:choice forKey:@"DXE.Mobile.RenderScaleChoice"];
                chosen = YES;
            }]];
        }
        [host presentViewController:prompt animated:NO completion:nil];
        while (!chosen) [[NSRunLoop mainRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
        [host dismissViewControllerAnimated:NO completion:nil];
        promptWindow.hidden = YES;
        if (previous) [previous makeKeyWindow];
    };
    if (NSThread.isMainThread) choose();
    else dispatch_sync(dispatch_get_main_queue(), choose);
    return selected;
}

static int RunIOSGame()
{
    @autoreleasepool
    {
        try
        {
            NSURL* documents = [[[NSFileManager defaultManager]
                URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask] firstObject];
            if (!documents) throw std::runtime_error("Documents folder unavailable");
            const auto paths = IOSPaths::FromDocuments(documents.path.UTF8String);
            fs::create_directories(paths.game);
            fs::create_directories(paths.state);
            Directory::setEngineUserDir((paths.state / "Revision").string());
            fs::create_directories(paths.state / "Revision");
            // Logs are available in Files even when no debugger is connected.
            if (!std::freopen((paths.state / "startup.log").c_str(), "a", stderr))
                throw std::runtime_error("Cannot open startup log");
            auto revision = RevisionLaunch::FromSandbox(paths);
            const auto controllerProfile=paths.state / "Revision" / "User.controller-candidate.ini";
            if(!fs::is_regular_file(controllerProfile))
                throw std::runtime_error("Prepare User.controller-candidate.ini with controller_profile.py; this touch test requires verified native gamepad bindings. Original User.ini is preserved.");
            revision.userIni=controllerProfile;
            IniFile userProfile(revision.userIni.string());
            for (const char* key : {"bUseRevisionSoundtrack", "bUsePS2Soundtrack", "bUseRevisionVer2Soundtrack"})
            {
                const auto value = userProfile.GetValue("Revision.RevJCDentonMale", key);
                if (value != "False" && value != "false" && value != "FALSE" && value != "0")
                    throw std::runtime_error("This build uses original tracker music. Prepare the private profile with --original-music before launch.");
            }
            const NSInteger savedCap = [[NSUserDefaults standardUserDefaults] integerForKey:@"DXE.Mobile.RenderFPSCap"];
            IOSFramePacing::SetCap((int)savedCap); // absent/invalid defaults to 60
            SDL_SetHint(SDL_HINT_TOUCH_MOUSE_EVENTS,"0");
            SDL_SetHint(SDL_HINT_MOUSE_TOUCH_EVENTS,"0");
            SDL_SetHint(SDL_HINT_RENDER_DRIVER, "metal");
            SDL_SetHint(SDL_HINT_ORIENTATIONS, "LandscapeLeft LandscapeRight");
            setenv("DXE_DISPLAY_BACKEND", "SDL3", 1);
            setenv("DXE_REVISION_ORIGINAL_MUSIC", "1", 1);
            std::fprintf(stderr, "Revision: original tracker soundtrack only; custom Ogg unavailable\n");
            // Vulkan rasterizes the scene on the Apple GPU through bundled MoltenVK.
            // Explicit Software preference is retained for recovery, never silently used.
            auto& settings = LauncherSettings::Get();
            settings.Gamepad.Enabled = true;
            const bool software = userProfile.GetValue("DXEngine.iOS", "Renderer") == "Software";
            settings.RenderDevice.Type = software ? RenderDeviceType::Software : RenderDeviceType::Vulkan;
            settings.RenderDevice.CPUDriver = false;
            // Desktop defaults used 4x MSAA even for phone menus. Keep it opt-in.
            const auto aa = userProfile.GetValue("DXEngine.iOS", "MSAA");
            settings.RenderDevice.Antialias = aa == "4" ? AntialiasMode::MSAA4x : aa == "2" ? AntialiasMode::MSAA2x : AntialiasMode::Off;
            std::fprintf(stderr,"iOS MSAA: %s\n",aa == "4" ? "4x" : aa == "2" ? "2x" : "off");
            if (!software)
            {
                NSString* library = [[[NSBundle mainBundle] privateFrameworksPath]
                    stringByAppendingPathComponent:@"MoltenVK.framework/MoltenVK"];
                if (![[NSFileManager defaultManager] fileExistsAtPath:library])
                    throw std::runtime_error("Bundled MoltenVK framework missing; GPU build is incomplete");
                // SDL and volk must load exactly the same Vulkan implementation.
                SDL_SetHint(SDL_HINT_VULKAN_LIBRARY, library.UTF8String);
                setenv("DXE_IOS_VULKAN_LIBRARY", library.UTF8String, 1);
                setenv("DXE_IOS_REQUIRE_GPU", "1", 1);
                std::fprintf(stderr, "iOS renderer: Vulkan via bundled MoltenVK; CPU fallback disabled\n");
            }
            else
            {
                unsetenv("DXE_IOS_REQUIRE_GPU");
                std::fprintf(stderr, "iOS renderer: explicitly selected Software recovery mode\n");
            }
            settings.RenderDevice.TypeNamed = true;
            // Read optional mobile preferences; never rewrite the user's profile.
            const auto scale=userProfile.GetValue("DXEngine.iOS", "RenderScale");
            settings.Performance.RenderScale = MobilePresentation::Number(scale.c_str(), 1.f/3.f, 0.25f, 1.f);
            const int savedScaleChoice = (int)[[NSUserDefaults standardUserDefaults] integerForKey:@"DXE.Mobile.RenderScaleChoice"];
            // No saved selection: retain the actual profile/default scale unchanged.
            if (IOSFramePacing::ValidScaleChoice(savedScaleChoice))
                settings.Performance.RenderScale = IOSFramePacing::ScaleForChoice(savedScaleChoice);
            settings.Performance.RenderScale = DXEChooseLaunchScale(settings.Performance.RenderScale);
            const auto look=userProfile.GetValue("DXEngine.iOS", "TouchLookGain");
            const float lookGain=MobilePresentation::Number(look.c_str(), 3.f, 0.25f, 8.f);
            setenv("DXE_IOS_TOUCH_LOOK_GAIN", std::to_string(lookGain).c_str(), 1);
            const auto cpu=userProfile.GetValue("DXEngine.iOS", "CPUUpscale");
            setenv("DXE_IOS_CPU_UPSCALE", cpu == "True" || cpu == "1" ? "1" : "0", 1);
            const auto ui=userProfile.GetValue("DXEngine.iOS", "UIMode");
            setenv("DXE_IOS_UI_MODE", ui == "legacy" ? "legacy" : "fit", 1);
            std::fprintf(stderr,"iOS render scale %.3f; touch gain %.2f; UI %s\n",settings.Performance.RenderScale,lookGain,ui == "legacy" ? "legacy" : "fit");
            Array<std::string> args;
            for (const auto& arg : revision.Arguments(paths)) args.push_back(arg);
            IOSTouch::ConfigureLayoutFile([[NSHomeDirectory() stringByAppendingPathComponent:@"Documents/DXEngine/mobile-touch-layout.txt"] UTF8String]);
            GameApp app;
            return app.main(std::move(args));
        }
        catch (const std::exception& e)
        {
            std::fprintf(stderr, "iOS startup: %s\n", e.what());
            SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, "DXEngine startup", e.what(), nullptr);
            return 1;
        }
    }
}

// SDL_main.h defines the token `main` as SDL_main on iOS. Keep it below
// all engine declarations and calls so GameApp::main is not renamed too.
#include <SDL3/SDL_main.h>
int main(int argc, char** argv)
{
    (void)argc;
    (void)argv;
    return RunIOSGame();
}

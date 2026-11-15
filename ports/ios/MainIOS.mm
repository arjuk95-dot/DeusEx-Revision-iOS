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

// The existing inventory icon's hold enters the editor. This button exists
// only while editing, so gameplay has no additional preferences overlay.
@interface DXEEditingDone : UIButton
- (void)finishEditing;
@end
@implementation DXEEditingDone
- (void)finishEditing { IOSTouch::SetEditing(false); self.hidden=YES; }
@end
void DXEUpdateMobileUI(int width, int height, float scale) {
    // Normal UI lifecycle refresh. Caller bounds frequency; no frame counter,
    // timing telemetry, or resolution overlay is collected or displayed here.
    (void)width; (void)height; (void)scale;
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
        static DXEEditingDone* done = nil;
        if (!done || done.window != window) {
            [done removeFromSuperview];
            done = [DXEEditingDone buttonWithType:UIButtonTypeSystem];
            done.translatesAutoresizingMaskIntoConstraints = NO;
            done.backgroundColor = [UIColor colorWithWhite:.04 alpha:.8];
            done.layer.cornerRadius = 7;
            [done setTitle:@"Done" forState:UIControlStateNormal];
            done.accessibilityLabel = @"Save control layout and finish editing";
            [done addTarget:done action:@selector(finishEditing) forControlEvents:UIControlEventTouchUpInside];
            [window addSubview:done];
            [NSLayoutConstraint activateConstraints:@[
                [done.leadingAnchor constraintEqualToAnchor:window.safeAreaLayoutGuide.leadingAnchor constant:6],
                [done.topAnchor constraintEqualToAnchor:window.safeAreaLayoutGuide.topAnchor constant:56],
                [done.widthAnchor constraintEqualToConstant:72],
                [done.heightAnchor constraintEqualToConstant:44]
            ]];
        }
        done.hidden = !IOSTouch::IsEditing();
        if (!done.hidden) [window bringSubviewToFront:done];
    });
}

// Invoked once by the engine when a touch hold is accepted. UIKit feedback
// stays on the main thread and is suppressed when the app is not foreground.
void DXEMobileHaptic() {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
        static UIImpactFeedbackGenerator* feedback = nil;
        if (!feedback) feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        [feedback impactOccurredWithIntensity:.55];
    });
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
            // Owner-selected policy: always full native resolution at 60 FPS.
            // Old render preferences remain on disk but cannot lower resolution
            // or restore a 120 FPS cap. Game profiles and saves are untouched.
            settings.Performance.RenderScale = 1.f;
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

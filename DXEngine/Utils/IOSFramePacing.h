#pragma once
#include <algorithm>
namespace IOSFramePacing {
inline constexpr int Cap() { return 60; }
inline int EffectiveCap(int networkCap, int selected = Cap()) {
    (void)selected;
    return networkCap > 0 ? std::min(networkCap, Cap()) : Cap();
}

}
#ifdef DXE_IOS
void DXEUpdateMobileUI(int width, int height, float scale);
void DXEMobileHaptic();
#endif

#pragma once
#include <algorithm>
#include <atomic>
#include <cstdint>
namespace IOSFramePacing {
inline std::atomic<int> selectedCap{60};
inline std::atomic<int> requestedScale{0};
inline bool ValidScaleChoice(int choice) { return choice >= 1 && choice <= 4; }
inline float ScaleForChoice(int choice) {
    return choice == 1 ? 1.f/3.f : choice == 2 ? .5f : choice == 3 ? 2.f/3.f : 1.f;
}
inline void RequestScale(int choice) {
    if (ValidScaleChoice(choice)) requestedScale.store(choice, std::memory_order_release);
}
inline int TakeScaleRequest() { return requestedScale.exchange(0, std::memory_order_acq_rel); }
inline int NormalizeCap(int cap) { return cap == 120 ? 120 : 60; }
inline int Cap() { return selectedCap.load(std::memory_order_relaxed); }
inline void SetCap(int cap) { selectedCap.store(NormalizeCap(cap), std::memory_order_relaxed); }
inline int EffectiveCap(int networkCap, int selected) {
    selected = NormalizeCap(selected);
    return networkCap > 0 ? std::min(networkCap, selected) : selected;
}

}
#ifdef DXE_IOS
void DXEUpdateMobileUI(int width, int height, float scale);
void DXEMobileHaptic();
#endif

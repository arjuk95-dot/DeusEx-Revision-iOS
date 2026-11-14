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
// Completed render submissions, not display refresh, generated frames or GPU time.
struct Counter {
    uint64_t start = 0;
    unsigned frames = 0;
    double fps = 0;
    bool Presented(uint64_t now) {
        if (!start || now <= start || now - start > 2000000) {
            start = now; frames = 0; fps = 0; return true;
        }
        ++frames;
        const uint64_t elapsed = now - start;
        if (elapsed < 500000) return false;
        fps = frames * 1000000.0 / elapsed;
        frames = 0; start = now; return true;
    }
};
}
#ifdef DXE_IOS
void DXEUpdateFPSOverlay(double fps, int width, int height, float scale);
#endif

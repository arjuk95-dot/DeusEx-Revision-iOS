#pragma once
#include <cmath>
#include <algorithm>
namespace IOSMenuSwipe {
enum class Motion { Pending, Scroll, Drag };
inline Motion Classify(float dx,float dy,double elapsed){
 if(std::hypot(dx,dy)<6.0f)return Motion::Pending;
 return elapsed>=.35?Motion::Drag:Motion::Scroll;
}
inline int TakeSteps(float previousY,float currentY,float unit,float& remainder){
 remainder+=(previousY-currentY)/std::max(1.0f,unit);
 int steps=static_cast<int>(remainder);remainder-=steps;return steps;
}
}

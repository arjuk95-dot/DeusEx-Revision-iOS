#include "../../DXEngine/Utils/IOSFramePacing.h"
#include <cassert>
#include <cmath>
int main() {
 using namespace IOSFramePacing;
 assert(Cap()==60);
 assert(EffectiveCap(0)==60 && EffectiveCap(-1)==60);
 assert(EffectiveCap(40)==40 && EffectiveCap(144)==60);
 assert(EffectiveCap(0,120)==60 && EffectiveCap(90,120)==60);
}

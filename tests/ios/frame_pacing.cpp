#include "../../DXEngine/Utils/IOSFramePacing.h"
#include <cassert>
#include <cmath>
int main() {
 using namespace IOSFramePacing;
 assert(NormalizeCap(0)==60 && NormalizeCap(30)==60 && NormalizeCap(120)==120);
 SetCap(120); assert(Cap()==120); SetCap(60); assert(Cap()==60);
 assert(EffectiveCap(0,60)==60 && EffectiveCap(0,120)==120);
 assert(EffectiveCap(40,120)==40 && EffectiveCap(144,60)==60);
 assert(!ValidScaleChoice(0) && !ValidScaleChoice(5) && ValidScaleChoice(1));
 assert(std::abs(ScaleForChoice(1)-1.f/3.f)<.00001f);
 assert(ScaleForChoice(2)==.5f && ScaleForChoice(4)==1.f);
 RequestScale(0); assert(TakeScaleRequest()==0);
 RequestScale(3); assert(TakeScaleRequest()==3 && TakeScaleRequest()==0);
}

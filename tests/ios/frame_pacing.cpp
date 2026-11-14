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
 Counter c; assert(c.Presented(1000000));
 for(unsigned i=1;i<30;++i) assert(!c.Presented(1000000 + i*500000/30));
 assert(c.Presented(1500000)); assert(std::abs(c.fps-60)<0.001);
 for(unsigned i=1;i<60;++i) assert(!c.Presented(1500000+i*500000/60));
 assert(c.Presented(2000000)); assert(std::abs(c.fps-120)<0.001);
 assert(c.Presented(5000001) && c.fps==0 && c.frames==0);
 assert(c.Presented(4000000) && c.fps==0); // monotonic reset protection
}

#include "../../DXEngine/Utils/IOSMenuSwipe.h"
#include <cassert>
int main(){using namespace IOSMenuSwipe;
 assert(Classify(1,2,.1)==Motion::Pending);
 assert(Classify(0,-10,.1)==Motion::Scroll);
 assert(Classify(0,-10,.4)==Motion::Drag);
 float remainder=0;
 assert(TakeSteps(100,97,10,remainder)==0);
 assert(TakeSteps(97,90,10,remainder)==1);
 assert(std::abs(remainder)<.001f);
 assert(TakeSteps(90,110,10,remainder)==-2);
 remainder=0;assert(TakeSteps(3,2,0,remainder)==1);
}

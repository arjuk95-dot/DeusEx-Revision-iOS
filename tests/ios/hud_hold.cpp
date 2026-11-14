#include "../../DXEngine/Utils/IOSHUDHold.h"
#include "../../DXWidgets/src/window/sdl3/ios_touch_state.h"
#include <cassert>
int main(){
 IOSHUDHold::Hold h;h.Begin(1,10,.5,.5,.5);assert(!h.Poll(10.49));assert(h.Poll(10.5));assert(!h.Poll(12));assert(!h.Tap());
 h.Begin(3,10,1,.5,.5);assert(!h.Poll(10.9));assert(h.Tap());assert(h.Poll(11));assert(!h.Tap());
 h.Begin(2,10,.5,.5,.5);h.Move(.6,.5,2);assert(!h.Poll(12));assert(!h.Tap());
 h.Begin(1,10,0,.5,.5);assert(!h.Poll(99));assert(h.Tap());h.Reset();assert(!h.Tap());
 IOSTouch::HudBeltReady()=true;IOSTouch::SetEditing(false);
 for(auto b:IOSTouch::Layout(false))assert(b.id!=3&&b.id!=8&&b.id!=9&&b.id!=10);
 IOSTouch::SetEditing(true);bool crouch=false;for(auto b:IOSTouch::Layout(false)){if(b.id==3)crouch=true;assert(b.id!=8&&b.id!=9&&b.id!=10);}assert(crouch);
 IOSTouch::HudBeltReady()=false;IOSTouch::SetEditing(false);assert(IOSTouch::Layout(false).size()==9);
}

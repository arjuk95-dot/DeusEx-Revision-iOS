#include "../../DXEngine/Utils/IOSHUDHold.h"
#include "../../DXWidgets/src/window/sdl3/ios_touch_state.h"
#include <cassert>
int main(){
 IOSHUDHold::Hold h;h.Begin(1,10,.5,.5,.5);assert(!h.Poll(10.49));assert(h.Poll(10.5));assert(!h.Poll(12));assert(!h.Tap());
 h.Begin(3,10,1,.5,.5);assert(!h.Poll(10.9));assert(h.Tap());assert(h.Poll(11));assert(!h.Tap());
 h.Begin(2,10,.5,.5,.5);h.Move(.6,.5,2);assert(!h.Poll(12));assert(!h.Tap());
 h.Begin(1,10,0,.5,.5);assert(!h.Poll(99));assert(h.Tap());h.Reset();assert(!h.Tap());
 IOSTouch::HudBeltReady()=true;IOSTouch::SetEditing(false);
 for(auto b:IOSTouch::Layout(false))assert(b.id!=8&&b.id!=9&&b.id!=10);
 IOSTouch::SetEditing(true);bool crouch=false;for(auto b:IOSTouch::Layout(false)){if(b.id==3)crouch=true;assert(b.id!=8&&b.id!=9&&b.id!=10);}assert(crouch);
 IOSTouch::HudBeltReady()=false;IOSTouch::SetEditing(false);assert(IOSTouch::Layout(false).size()==6);
 // The splash/no-belt path must use the same minimal layout, with a crouch cue.
 bool shown=false;for(auto b:IOSTouch::Layout(false)){assert(b.id!=8&&b.id!=9&&b.id!=10);if(b.id==3)shown=true;}assert(shown);
 // Cancellation and movement suppress taps and holds; a new contact starts clean.
 for(int cycle=0;cycle<20;++cycle){
  for(int kind:{1,2,3,4}){
   const double delay=kind>=3?1.0:.5;
   h.Begin(kind,20,delay,.5,.5);assert(!h.Poll(20+delay-.01));assert(h.Tap());
   h.cancelled=true;assert(!h.Poll(22));assert(!h.Tap());h.Reset();assert(!h.Tap());
   h.Begin(kind,30,delay,.5,.5);h.Move(.6,.5,2);assert(!h.Poll(32));assert(!h.Tap());
   h.Begin(kind,40,delay,.5,.5);assert(h.Poll(40+delay));assert(!h.Poll(42));assert(!h.Tap());h.Reset();
  }
 }
}

#include "../../DXWidgets/src/window/sdl3/ios_touch_state.h"
#include <cassert>
#include <cmath>
int main(){
 using namespace IOSTouch;State s;SetEditing(true);auto old=CustomLayout()[0];
 s.Down(1,old.x,old.y,2);s.Move(1,old.x+.05f,old.y+.05f,2,956,440);
 assert(std::abs(CustomLayout()[0].x-old.x-.05f)<.001f);
 const float x=CustomLayout()[0].x,y=CustomLayout()[0].y;
 s.Down(2,x+.05f,y,2);s.Move(2,x+.10f,y,2,956,440);
 assert(CustomLayout()[0].r>old.r);assert(s.dx==0 && s.dy==0 && s.lx==0 && s.ly==0);
 for(bool pressed:s.buttons)assert(!pressed);
 s.Up(2);s.Up(1);SetEditing(false);s.SyncEditor();assert(s.fingers.empty());
 CustomLayout()=DefaultLayout(false);
 SetEditing(true);s.SyncEditor();auto before=CustomLayout();
 auto crouch=CustomLayout()[3];s.Down(11,crouch.x,crouch.y,2);
 s.Move(11,1.0f,1.0f,2,956,440);
 assert(CustomLayout()[3].x+CustomLayout()[3].r/2<=1.0001f);
 assert(CustomLayout()[3].y+CustomLayout()[3].r<=1.0001f);
 for(size_t i=0;i<before.size();++i)if(i!=3){assert(CustomLayout()[i].x==before[i].x);assert(CustomLayout()[i].r==before[i].r);}
 s.Up(11);SetEditing(false);s.SyncEditor();
 CustomLayout()=DefaultLayout(false);
 s.Down(3,.5f,.8f,2);s.Move(3,.6f,.8f,2,956,440);assert(s.dx>0);s.Up(3);
 return 0;
}

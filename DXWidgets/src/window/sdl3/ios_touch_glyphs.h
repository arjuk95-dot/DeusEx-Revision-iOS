#pragma once
#include <vector>
#include <cmath>
#include "ios_touch_state.h"
namespace IOSTouch {
struct Stroke {float x1,y1,x2,y2;};
inline std::vector<Stroke> Glyph(int id,bool menu){
 std::vector<Stroke>s;auto line=[&](float a,float b,float c,float d){s.push_back({a,b,c,d});};
 auto arc=[&](float cx,float cy,float r,float start,float end){for(int i=0;i<24;i++){float a=start+(end-start)*i/24,b=start+(end-start)*(i+1)/24;line(cx+r*std::cos(a),cy+r*std::sin(a),cx+r*std::cos(b),cy+r*std::sin(b));}};
 if(menu){if(id==0){line(-.55f,0,-.15f,.4f);line(-.15f,.4f,.6f,-.45f);}else if(id==1){line(-.5f,-.5f,.5f,.5f);line(-.5f,.5f,.5f,-.5f);}else{float d=id==11?-1.f:1.f;line(-.5f,-.2f*d,0,.4f*d);line(0,.4f*d,.5f,-.2f*d);}return s;}

 // Approved Glyph Study 01, authored on a 64x64 grid. Same geometry as review.
 auto seg=[&](float a,float b,float c,float d){line((a-32)/32,(b-32)/32,(c-32)/32,(d-32)/32);};
 auto circle=[&](float x,float y,float r){arc((x-32)/32,(y-32)/32,r/32,0,6.2831853f);};
 auto poly=[&](std::initializer_list<float> v){auto i=v.begin();float x=*i++,y=*i++;while(i!=v.end()){float nx=*i++,ny=*i++;seg(x,y,nx,ny);x=nx;y=ny;}};
 auto quad=[&](float x,float y,float cx,float cy,float ex,float ey){float px=x,py=y;for(int i=1;i<=12;i++){float t=i/12.f,u=1-t,nx=u*u*x+2*u*t*cx+t*t*ex,ny=u*u*y+2*u*t*cy+t*t*ey;seg(px,py,nx,ny);px=nx;py=ny;}};
 // SVG A r,r 0 0 0: short counterclockwise circular arc (screen coordinates).
 auto shortArc=[&](float x,float y,float ex,float ey,float r){float dx=ex-x,dy=ey-y,d=std::sqrt(dx*dx+dy*dy),h=std::sqrt(r*r-d*d/4);float cx=(x+ex)/2+dy*h/d,cy=(y+ey)/2-dx*h/d;float a=std::atan2(y-cy,x-cx),b=std::atan2(ey-cy,ex-cx);while(b>a)b-=6.2831853f;arc((cx-32)/32,(cy-32)/32,r/32,a,b);};
 switch(id){
 case 0:poly({10,23,10,13,20,13});poly({44,13,54,13,54,23});poly({54,41,54,51,44,51});poly({20,51,10,51,10,41});circle(32,32,8);seg(32,5,32,15);seg(32,49,32,59);seg(5,32,15,32);seg(49,32,59,32);break;
 case 1:seg(32,36,32,9);poly({21,20,32,9,43,20});seg(15,50,49,50);seg(20,42,24,30);seg(40,30,44,42);break;
 case 2:seg(21,35,21,12);quad(21,12,21,7,26,7);quad(26,7,31,7,31,12);seg(31,12,31,30);seg(31,30,31,23);quad(31,23,31,19,35,19);quad(35,19,39,19,39,23);seg(39,23,39,32);seg(39,32,39,26);quad(39,26,39,22,43,22);quad(43,22,47,22,47,26);seg(47,26,47,35);seg(47,35,47,31);quad(47,31,47,27,51,27);quad(51,27,55,27,55,31);seg(55,31,55,41);quad(55,41,55,49,47,56);poly({47,56,27,56,12,41});quad(12,41,8,36,12,33);quad(12,33,16,30,21,35);break;
 case 3:circle(35,17,5);poly({31,27,22,38,39,41,46,54});poly({31,27,41,36,51,36});poly({24,38,15,52,32,52});seg(12,8,52,8);break;
 case 4:poly({14,20,50,20,50,53,14,53,14,20});poly({25,20,25,11,39,11,39,20});seg(14,32,50,32);poly({27,29,27,36,37,36,37,29});break;
 case 6:for(float y:{17.f,32.f,47.f}){poly({10,y-3,16,y-3,16,y+3,10,y+3,10,y-3});seg(24,y,52,y);}break;
 case 8:shortArc(50,22,13,18,21);poly({13,8,13,21,26,21});shortArc(14,42,51,46,21);poly({51,56,51,43,38,43});poly({28,23,36,23,36,42,28,42,28,23});break;
 case 9:poly({35,12,15,32,35,52});poly({48,17,33,32,48,47});break;
 case 10:poly({29,12,49,32,29,52});poly({16,17,31,32,16,47});break;
 }return s;
}
}

namespace IOSTouch {
// Pure geometry shared with the Vulkan overlay, independently testable.
template<class Line> inline void OverlayLines(const State& touch,float width,float height,Line line) {
  auto ring = [&](float x,float y,float radius,float light) {
   for(int i=0;i<48;i++) {float a=i*6.2831853f/48,b=(i+1)*6.2831853f/48;
    line(x+radius*std::cos(a),y+radius*std::sin(a),x+radius*std::cos(b),y+radius*std::sin(b),light);}
  };
  const bool menu=touch.menu && !IOSTouch::IsEditing();
  for(const auto& b:IOSTouch::Layout(menu)) {
   float x=b.x*width,y=b.y*height,r=b.r*height,s=r*.66f;
   float light=touch.buttons[b.id]?1.f:.82f;
   // Visual chrome only: hit regions and saved control positions stay unchanged.
   if(menu) ring(x,y,r,light);
   else {float q=r*.83f,k=q*.32f,c=touch.buttons[b.id]?1.f:.34f;
    for(float sx:{-1.f,1.f})for(float sy:{-1.f,1.f}) {
     line(x+sx*q,y+sy*q,x+sx*(q-k),y+sy*q,c);
     line(x+sx*q,y+sy*q,x+sx*q,y+sy*(q-k),c);
    }
   }
   for(const auto& g:IOSTouch::Glyph(b.id,menu))
    line(x+g.x1*s,y+g.y1*s,x+g.x2*s,y+g.y2*s,light);
  }
  float x=.19f*width,y=.72f*height;
  for(const auto& finger:touch.fingers) if(finger.second.owner==-1){x=finger.second.x*width;y=finger.second.y*height;}
  ring(x,y,.14f*height,.55f);
  ring(x+touch.lx*.14f*height,y+touch.ly*.14f*height,.035f*height,.8f);
}
}

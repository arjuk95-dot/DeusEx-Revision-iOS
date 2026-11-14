#pragma once
#include <cmath>
namespace IOSHUDHold {
struct Hold {
 int kind=0;double began=0,threshold=0;float x=0,y=0;bool fired=false,cancelled=false;
 void Begin(int k,double now,double delay,float px,float py){kind=k;began=now;threshold=delay;x=px;y=py;fired=cancelled=false;}
 void Move(float px,float py,float aspect){if(std::hypot((px-x)*aspect,py-y)>.035f)cancelled=true;}
 bool Poll(double now){if(!kind||cancelled||fired||threshold<=0||now-began<threshold)return false;fired=true;return true;}
 bool Tap()const{return kind&&!fired&&!cancelled;}
 void Reset(){*this=Hold{};}
};
}

#pragma once
#include <array>
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <map>
#include <vector>
#include <fstream>
#include <string>
#include <cstdio>
#include <atomic>
#include <iterator>
namespace IOSTouch {
struct Button { float x,y,r; int id; const char* label; };
inline std::vector<Button> DefaultLayout(bool menu) {
 if(menu) return {{.70f,.44f,.075f,0,"ACCEPT"},{.88f,.30f,.06f,1,"BACK"},{.94f,.70f,.045f,12,"DOWN"},{.94f,.53f,.045f,11,"UP"}};
 return {{.70f,.43f,.075f,0,"FIRE"},{.84f,.25f,.06f,2,"USE"},{.94f,.44f,.06f,1,"JUMP"},{.94f,.25f,.055f,3,"CROUCH"},{.83f,.44f,.055f,8,"RELOAD"},{.53f,.11f,.045f,4,"INV"},{.62f,.11f,.045f,6,"MENU"},{.78f,.11f,.04f,9,"PREV"},{.90f,.11f,.04f,10,"NEXT"}};
}
// The editor owns a separate port layout, never rewrites game INIs or saves.
inline std::vector<Button>& CustomLayout(){static auto value=DefaultLayout(false);return value;}
inline std::string& LayoutFile(){static std::string path;return path;}
inline std::atomic<bool>& Editing(){static std::atomic<bool> enabled{false};return enabled;}
inline bool IsEditing(){return Editing();}
inline void ClampEditedButton(Button& b,float aspect){
 const float horizontal=b.r/std::max(1.0f,aspect);
 b.x=std::clamp(b.x,horizontal,1.0f-horizontal);
 b.y=std::clamp(b.y,b.r,1.0f-b.r);
}
inline std::atomic<bool>& HudBeltReady(){static std::atomic<bool> ready{false};return ready;}
inline bool& CrouchFollowsBelt(){static bool follows=true;return follows;}
inline void SaveLayout();
inline void SetEditing(bool value){if(!value)SaveLayout();Editing()=value;}
inline std::vector<Button> Layout(bool menu){
 if(menu && !IsEditing())return DefaultLayout(true);
 auto result=CustomLayout();
 // These actions belong to the game's hotbar, including during splash/loading.
 // Keep saved records intact so every remaining control retains its placement.
 result.erase(std::remove_if(result.begin(),result.end(),[](const Button& b){return b.id==9||b.id==10||b.id==8;}),result.end());
 return result;
}
inline void ConfigureLayoutFile(const std::string& path){
 LayoutFile()=path;std::ifstream in(path);int id;float x,y,r;
 while(in>>id>>x>>y>>r)if(std::isfinite(x)&&std::isfinite(y)&&std::isfinite(r))
  for(auto& b:CustomLayout())if(b.id==id){if(id==3 && (std::abs(x-.94f)>.001f || std::abs(y-.25f)>.001f))CrouchFollowsBelt()=false;b.x=std::clamp(x,.03f,.97f);b.y=std::clamp(y,.03f,.97f);b.r=std::clamp(r,.025f,.12f);}
}
inline void SaveLayout(){
 if(LayoutFile().empty())return;
 const auto temporary=LayoutFile()+".tmp";
 {std::ofstream out(temporary);for(const auto& b:CustomLayout())out<<b.id<<" "<<b.x<<" "<<b.y<<" "<<b.r<<"\n";if(!out)return;}
 std::rename(temporary.c_str(),LayoutFile().c_str());
}
class State {
public:
 std::array<bool,15> buttons{},pressed{};
 float lx=0,ly=0,dx=0,dy=0; bool menu=false;
 bool wasEditing=false;int selected=-1;float pinchDistance=0,pinchRadius=0;
 struct Contact { int owner; float x,y; };
 std::map<int64_t,Contact> fingers;
 void Reset() { fingers.clear();buttons.fill(false);pressed.fill(false);lx=ly=dx=dy=0; }
 void SetMenu(bool next) {if(menu!=next){Reset();menu=next;}}
 void Down(int64_t id,float x,float y,float aspect) {
  SyncEditor();
  if(IsEditing()){
   if(fingers.size()>=2)return;
   if(fingers.empty()){
    selected=-1;for(size_t i=0;i<CustomLayout().size();++i){const auto& b=CustomLayout()[i];if(b.id==9||b.id==10||b.id==8)continue;float xx=(x-b.x)*aspect,yy=y-b.y;if(xx*xx+yy*yy<=b.r*b.r){selected=(int)i;break;}}
   }
   if(selected<0)return;
   fingers.emplace(id,Contact{-3,x,y});
   if(fingers.size()==2){auto a=fingers.begin(),b=std::next(a);float xx=(a->second.x-b->second.x)*aspect,yy=a->second.y-b->second.y;pinchDistance=std::sqrt(xx*xx+yy*yy);pinchRadius=CustomLayout()[selected].r;}
   return;
  }
  if(fingers.count(id))return;int owner=-2;
  for(const auto& b:Layout(menu)){float xx=(x-b.x)*aspect,yy=y-b.y;if(xx*xx+yy*yy<=b.r*b.r){owner=(!menu&&(b.id==3||b.id==4||b.id==6))?-4:b.id;break;}}
  if(owner==-2 && x<.42f && y>.35f){bool occupied=false;for(auto& f:fingers)if(f.second.owner==-1)occupied=true;if(!occupied)owner=-1;}
  fingers.emplace(id,Contact{owner,x,y});if(owner>=0)pressed[owner]=true;Recompute();
 }
 void Move(int64_t id,float x,float y,float aspect,float width,float height){
  SyncEditor();
  auto it=fingers.find(id);if(it==fingers.end())return;auto& f=it->second;
  if(IsEditing()){
   if(selected<0)return;auto& button=CustomLayout()[selected];if(button.id==3)CrouchFollowsBelt()=false;
   if(fingers.size()==1){button.x=std::clamp(button.x+x-f.x,.03f,.97f);button.y=std::clamp(button.y+y-f.y,.03f,.97f);ClampEditedButton(button,aspect);}
   f.x=x;f.y=y;
   if(fingers.size()==2 && pinchDistance>.005f){auto a=fingers.begin(),b=std::next(a);float xx=(a->second.x-b->second.x)*aspect,yy=a->second.y-b->second.y;button.r=std::clamp(pinchRadius*std::sqrt(xx*xx+yy*yy)/pinchDistance,.025f,.12f);ClampEditedButton(button,aspect);}
   return;
  }
  if(f.owner==-1){lx=std::clamp((x-f.x)*aspect/.14f,-1.0f,1.0f);ly=std::clamp((y-f.y)/.14f,-1.0f,1.0f);float length=std::sqrt(lx*lx+ly*ly);if(length>1){lx/=length;ly/=length;}}
  else if(f.owner==-2){dx+=(x-f.x)*width;dy+=(y-f.y)*height;f.x=x;f.y=y;}
 }
 void Up(int64_t id){SyncEditor();if(IsEditing()){fingers.erase(id);if(fingers.empty()){selected=-1;SaveLayout();}return;}auto it=fingers.find(id);if(it==fingers.end())return;if(it->second.owner==-1)lx=ly=0;fingers.erase(it);Recompute();}
public:
 void SyncEditor(){if(wasEditing!=IsEditing()){Reset();selected=-1;wasEditing=IsEditing();}}
private:
 void Recompute(){buttons.fill(false);for(auto& f:fingers)if(f.second.owner>=0)buttons[f.second.owner]=true;}
};
}

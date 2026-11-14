#include "../../DXEngine/Utils/IOSPersonaNav.h"
#include <cassert>
int main(){
 using namespace IOSPersonaNav;
 Publish({{11,"Inventory",true},{22,"Health",false},{33,"Inventory",true}});
 auto first=Read();Request(first.generation,0);assert(Take()==0);assert(Take()==-1);
 Request(first.generation,1);assert(Take()==-1);
 Request(first.generation,2);assert(Take()==2); // duplicate labels preserve identity/order
 Publish(first.items);assert(Read().generation==first.generation);
 Request(first.generation,0);Publish({{44,"Inventory",true}});assert(Take()==-1);
 Request(first.generation,0);assert(Take()==-1); // old UI cannot activate replacement object
 auto next=Read();Request(next.generation,99);assert(Take()==-1);
 Request(next.generation,0);Publish({});assert(Take()==-1);
 assert(Read().items.empty());
}

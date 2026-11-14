#pragma once
#include <atomic>
#include <cstdint>
#include <mutex>
#include <string>
#include <vector>
namespace IOSPersonaNav {
struct Item { uintptr_t identity=0; std::string label; bool enabled=false;
 bool operator==(const Item& b)const{return identity==b.identity && label==b.label && enabled==b.enabled;}
};
struct Snapshot { uint32_t generation=1; std::vector<Item> items; };
inline std::mutex mutex;
inline Snapshot current;
inline std::atomic<uint64_t> requested{0};
inline void Publish(const std::vector<Item>& items) {
 std::lock_guard<std::mutex> lock(mutex);
 if(current.items==items)return;
 current.items=items; if(++current.generation==0)current.generation=1;
 requested.store(0,std::memory_order_release);
}
inline Snapshot Read(){std::lock_guard<std::mutex> lock(mutex);return current;}
inline void Request(uint32_t generation,size_t index){
 if(index>=UINT32_MAX)return;
 requested.store((uint64_t(generation)<<32)|(uint32_t(index)+1),std::memory_order_release);
}
// Called only on engine thread after publishing live visible buttons. Never
// carries a UObject pointer across threads or activates a stale/disabled tab.
inline int Take() {
 uint64_t request=requested.exchange(0,std::memory_order_acq_rel);
 if(!request)return -1;
 std::lock_guard<std::mutex> lock(mutex);
 uint32_t index=uint32_t(request)-1;
 if(uint32_t(request>>32)!=current.generation || index>=current.items.size() || !current.items[index].enabled)return -1;
 return int(index);
}
}

// Independent offline evaluator. The only game input is the displayed joint
// pose, projected to the vertical plane along the run of each ramp.
// No sampled witnesses or fitter code are linked into this program.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>

namespace {
struct Matrix {float a[4],b[4];};
struct Point {float x,y,z;};
struct Sample {int index;int joints[4];float weights[4];Point point;};
struct Group {int lo,hi,bone;float sphere[4];};
inline float at(const float* m, Point p){
 return p.x*m[0]+p.y*m[1]+p.z*m[2]+m[3];
}
struct Deck {
 float start,h,g,length,top,low,high;
 inline float floor(float t) const{
  return t<=0?low:(t>=length?length*g+high:t*g+top);
 }
};
}
extern "C" void sweep(int count,int nj,int size,const Matrix* rig,const float* conditions,const int* indices,const float* weights,const Point* p,float* answer){
 std::vector<Sample> cloud(size);
 std::vector<Group> packs;
 for(int i=0;i<size;++i){
  auto& w=cloud[i];
  w.index=i;w.point=p[i];
  for(int j=0;j<4;++j){w.joints[j]=indices[4*i+j];w.weights[j]=weights[4*i+j];}
 }
 std::sort(cloud.begin(),cloud.end(),[](const Sample& a,const Sample& b){
  if(a.joints[0]!=b.joints[0])return a.joints[0]<b.joints[0];
  if(a.weights[0]!=b.weights[0])return a.weights[0]>b.weights[0];
  return a.point.y<b.point.y;
 });
 for(int i=0;i<size;){
  int end=i+1;
  bool rigid=cloud[i].weights[0]==1.f;
  while(end<size&&cloud[end].joints[0]==cloud[i].joints[0]&&
       (cloud[end].weights[0]==1.f)==rigid&&end<i+512)++end;
  Group group{i,end,rigid?cloud[i].joints[0]:-1,{}};
  if(rigid){
   auto s=group.sphere;
   for(int k=i;k<end;++k){
    const auto v=cloud[k].point;
    s[0]+=v.x;s[1]+=v.y;s[2]+=v.z;
   }
   for(int k=0;k<3;++k)s[k]/=end-i;
   for(int k=i;k<end;++k){
    const auto v=cloud[k].point;
    float x=s[0]-v.x,y=s[1]-v.y,z=s[2]-v.z;
    s[3]=std::max(s[3],x*x+y*y+z*z);
   }
   s[3]=std::sqrt(s[3])+.00005f;
  }
  packs.push_back(group);i=end;
 }
 for(int pose=0;pose<count;++pose){
  const Matrix* mat=rig+nj*pose;
  const auto row=conditions+pose*10;
  Deck d{row[3],row[4],row[2],row[1],.0955f*std::sqrt(1+row[2]*row[2])-.082f,row[8],row[9]};
  float lowest=100.f,loc=0,ymin=0;
  int worst=-1;
  for(const auto& pack:packs){
   if(pack.bone>=0){
    const auto& m=mat[pack.bone];
    const auto s=pack.sphere;
    Point center{s[0],s[1],s[2]};
    float upper=(d.start+at(m.a,center)+s[3]);
    float limit=std::clamp(upper,0.f,d.length)*d.g+std::max({d.top,d.low,d.high});
    if(at(m.b,center)+d.h-s[3]>limit+lowest)continue;
    for(int i=pack.lo;i<pack.hi;++i){
     auto v=cloud[i].point;
     float x=d.start+at(m.a,v),y=d.h+at(m.b,v),gap=y-d.floor(x);
     if(gap<lowest){lowest=gap;worst=cloud[i].index;loc=x;ymin=y;}
    }
   }else{
    for(int i=pack.lo;i<pack.hi;++i){
     const Sample& w=cloud[i];
     float x=d.start,y=d.h;
     for(int j=0;j<4;++j){
      if(!w.weights[j])continue;
      const auto& m=mat[w.joints[j]];
      x+=w.weights[j]*at(m.a,w.point);y+=w.weights[j]*at(m.b,w.point);
     }
     const float gap=y-d.floor(x);
     if(gap<lowest){lowest=gap;worst=w.index;loc=x;ymin=y;}
    }
   }
  }
  float* r=answer+4*pose;
  r[0]=lowest;r[1]=float(worst);r[2]=loc;r[3]=ymin;
 }
}


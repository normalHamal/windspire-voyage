// Offline index reduction for the clothed figures. Each lower level only
// references vertices from the previous level. Source positions, embroidery,
// skin shading and below-knee boot outlines are never reprojected.
// Build with C++17. No code from this file runs inside the game.
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <map>
#include <queue>
#include <stdexcept>
#include <tuple>
#include <vector>

namespace {
using std::vector;
using Index=std::int32_t;
struct V {
    float x{},y{},z{};
    V operator-(V b)const{return {x-b.x,y-b.y,z-b.z};}
    V operator*(float b)const{return {x*b,y*b,z*b};}
    float dot(V b)const{return x*b.x+y*b.y+z*b.z;}
    float squared()const{return dot(*this);}
    V cross(V b)const{return {y*b.z-z*b.y,z*b.x-x*b.z,x*b.y-y*b.x};}
    V unit()const{return (*this)*(1.f/std::max(1.e-20f,std::sqrt(squared())));}
};
struct Colour {V value;float spec;};
struct Quadric {
    double xx{},xy{},xz{},x{},yy{},yz{},y{},zz{},z{},w{};
    void plane(V n,V anchor,double weight) {
        const double a=n.x,b=n.y,c=n.z,d=-double(n.dot(anchor));
        xx+=weight*a*a;xy+=weight*a*b;xz+=weight*a*c;x+=weight*a*d;
        yy+=weight*b*b;yz+=weight*b*c;y+=weight*b*d;
        zz+=weight*c*c;z+=weight*c*d;w+=weight*d*d;
    }
    void absorb(const Quadric& q) {
        xx+=q.xx;xy+=q.xy;xz+=q.xz;x+=q.x;
        yy+=q.yy;yz+=q.yz;y+=q.y;
        zz+=q.zz;z+=q.z;w+=q.w;
    }
    double error(V v)const{
        const double a=v.x,b=v.y,c=v.z;
        return std::max(0.,a*(xx*a+2.*(xy*b+xz*c+x))+b*(yy*b+2.*(yz*c+y))+c*(zz*c+2.*z)+w);
    }
};
struct Vertex {
    Quadric metric{};
    vector<int> faces;
    bool removed{};
    int generation{};
    int source{};
};
struct Face {
    int v[3];V normal;bool alive=true;
    bool has(int i)const{return v[0]==i||v[1]==i||v[2]==i;}
};
struct Candidate {
    double cost;
    int from,to,generation_a,generation_b;
    bool operator<(const Candidate& b)const{
        if(cost!=b.cost)return cost>b.cost;
        return std::tie(from,to)>std::tie(b.from,b.to);
    }
};
struct Part {
    int remaining{};
    int floor{};
    double area{};
    V lo={99,99,99},hi={-99,-99,-99};
    void include(V v) {
        lo={std::min(lo.x,v.x),std::min(lo.y,v.y),std::min(lo.z,v.z)};
        hi={std::max(hi.x,v.x),std::max(hi.y,v.y),std::max(hi.z,v.z)};
    }
    double size() const {
        auto d=hi-lo;
        return std::max({d.x,d.y,d.z});
    }
};
template<class T> void read(std::istream& stream,T& value) {
    stream.read(reinterpret_cast<char*>(&value),sizeof(T));
    if(!stream)throw std::runtime_error("bad header");
}
template<class T> void read_array(std::istream& stream,vector<T>& a,int n) {
    a.resize(n);
    stream.read(reinterpret_cast<char*>(a.data()),std::streamsize(sizeof(T))*n);
    if(!stream)throw std::runtime_error("short array");
}
template<class T> void write(std::ostream& os,const T& x){
    os.write(reinterpret_cast<const char*>(&x),sizeof(T));
}
// Project every source and simplified garment from eight directions. Reject
// broken ankles or a gap in the trunk even if other material counts pass.
class Coverage {
    static constexpr int W=208,H=208;
    static constexpr int angles=8;
    struct Frame {
        std::array<unsigned char,W*H> mask{};
        void draw(V a,V b,V c){
            V e=b-a,f=c-a;
            float area=e.x*f.y-e.y*f.x;
            if(std::abs(area)<1.e-6f)return;
            int x0=std::max(0,int(std::ceil(std::min({a.x,b.x,c.x}))));
            int x1=std::min(W-1,int(std::floor(std::max({a.x,b.x,c.x}))));
            int y0=std::max(0,int(std::ceil(std::min({a.y,b.y,c.y}))));
            int y1=std::min(H-1,int(std::floor(std::max({a.y,b.y,c.y}))));
            for(int y=y0;y<=y1;++y)for(int x=x0;x<=x1;++x){
                float q=x-a.x,r=y-a.y;
                float u=(q*f.y-r*f.x)/area,v=(e.x*r-e.y*q)/area;
                if(u>=-.0001f&&v>=-.0001f&&u+v<=1.0001f)mask[x+W*y]=1;
            }
        }
        bool gap() const {
            for(int y=6;y<156;++y) {
                int x=0;
                while (x<W && !mask[x+W*y])++x;
                if(x==W)return true;
            }
            return false;
        }
    };
    vector<Frame> data=vector<Frame>(4*angles);
public:
    void add(int band,const vector<Face>& faces,const vector<V>& points){
        vector<V> proj(points.size());
        for(int a=0;a<angles;++a){
            // Eight nonredundant silhouettes around the vertical axis.
            const float theta=3.14159265f*a/angles;
            const float cosine=std::cos(theta),sine=std::sin(theta);
            for(int i=0;i<int(points.size());++i) {
                V p=points[i];
                proj[i]={104.f+96.f*(p.x*cosine-p.z*sine),3.5f+p.y*96.f,0.f};
            }
            auto& img=data[band*angles+a];
            for(auto& f:faces)if(f.alive)img.draw(proj[f.v[0]],proj[f.v[1]],proj[f.v[2]]);
        }
    }
    bool report(std::ostream& os){
        bool ok=true;
        for(int b=1;b<=3;++b){
            double worst=1.;
            for(int a=0;a<angles;++a) {
                auto& source=data[a];
                auto& current=data[b*angles+a];
                int common=0,all=0;
                for(int i=0;i<W*H;++i) {
                    auto q=source.mask[i],p=current.mask[i];
                    common+=q&p;all+=q|p;
                }
                if(!all||(!source.gap()&&current.gap()))ok=false;
                worst=std::min(worst,double(common)/std::max(all,1));
            }
            if(worst<.79)ok=false;
            write(os,float(worst));
        }
        return ok;
    }
};
class Reduction {
    int live=0;
    bool detail=false;
    bool hair=false;
    vector<Vertex> verts;
    vector<Face> triangles;
    vector<V> pos,norm;
    vector<Colour> colour;
    vector<int> roots;
    vector<Part> islands;
    std::priority_queue<Candidate> work;
    int leader(int a) {
        int root=a;
        while(roots[root]!=root)root=roots[root];
        while(a!=root){int p=roots[a];roots[a]=root;a=p;}
        return root;
    }
    void join(int a,int b){
        a=leader(a);b=leader(b);if(a!=b)roots[a]=b;
    }
    void fit(std::istream& is){
        int n,nf,flags;
        read(is,n);read(is,nf);read(is,flags);
        if(n<3||n>200000||nf<1||nf>300000)throw std::runtime_error("input sizes");
        detail=flags&1;
        hair=flags&2;
        read_array(is,pos,n);read_array(is,norm,n);read_array(is,colour,n);
        vector<Index> ids;read_array(is,ids,nf*3);
        verts.resize(n);
        roots.resize(n);
        vector<int> weld(n);
        // UV is already sampled. Join positional seams that have the same
        // outward normal and paint. Keep hard shoe and strap edges separate.
        std::map<std::array<int,3>,vector<int>> grid;
        for(int i=0;i<n;++i) {
            const auto p=pos[i];
            if(!std::isfinite(p.squared())||p.squared()>64.)throw std::runtime_error("position");
            auto &slot=grid[{{int(std::round(p.x*1.e5)),int(std::round(p.y*1.e5)),int(std::round(p.z*1.e5))}}];
            weld[i]=roots[i]=verts[i].source=i;
            for(int j:slot) {
                if(detail)continue;
                if(norm[j].dot(norm[i])<.877f)continue;
                if((colour[i].value-colour[j].value).squared()>.026f)continue;
                weld[i]=j;break;
            }
            if(weld[i]==i)slot.push_back(i);
        }
        for(int i=0;i<nf;++i){
            int id[3];
            for(int k=0;k<3;++k){
                auto ref=ids[i*3+k];
                if(ref<0||ref>=n)throw std::runtime_error("index");
                id[k]=weld[ref];
            }
            int a=id[0],b=id[1],c=id[2];
            V cross=(pos[b]-pos[a]).cross(pos[c]-pos[a]);
            if(a==b||a==c||b==c||cross.squared()<1.e-19f)continue;
            auto unit=cross.unit();
            for(int k:id) {
                verts[k].faces.push_back(int(triangles.size()));
                join(a,k);
            }
            triangles.push_back({{a,b,c},unit,true});
        }
        live=int(triangles.size());
        islands.resize(n);
        for(int i=0;i<n;++i){
            roots[i]=leader(i);
            if(!verts[i].faces.empty())islands[roots[i]].include(pos[i]);
        }
        for(auto& tri:triangles){
            auto &p=islands[roots[tri.v[0]]];
            ++p.remaining;
            auto d=pos[tri.v[1]]-pos[tri.v[0]];
            auto e=pos[tri.v[2]]-pos[tri.v[0]];
            const auto area=std::sqrt(d.cross(e).squared())*.5;
            p.area+=area;
            double weight=std::clamp(std::sqrt(area)*65.,.072,1.25);
            for(int i:tri.v)verts[i].metric.plane(tri.normal,pos[tri.v[0]],weight);
        }
        for(auto& p:islands){
            if(!p.remaining)continue;
            double span=p.size();
            // Tiny beads and rivets can vanish. A cuff, shoe, falcon, skirt,
            // sleeve, trouser leg or scarf must keep its own silhouette.
            if(!hair && p.area>.00047 && span>.042)p.floor=std::min(p.remaining,span>.15?14:5);
            if(span>.126 && p.area>.00012)p.floor=std::max(p.floor,std::min(p.remaining,3));
        }
        for(const auto& f:triangles){
            for(int e=0;e<3;e++){
                const int a=f.v[e],b=f.v[(e+1)%3];
                int count=0;
                for(int j:verts[a].faces)count+=triangles[j].has(b);
                if(count!=1)continue;
                V side=(pos[b]-pos[a]).cross(f.normal).unit();
                double weight=hair?.042:.67;
                verts[a].metric.plane(side,pos[a],weight);
                verts[b].metric.plane(side,pos[b],weight);
            }
        }
    }
    double price(int a,int b)const{
        const auto& src=verts[a];
        const auto& dst=verts[b];
        double n=std::max(0.,1.-norm[a].dot(norm[b]));
        double tone=(colour[a].value-colour[b].value).squared();
        double d=(pos[a]-pos[b]).squared();
        double loss=src.metric.error(pos[b])+dst.metric.error(pos[b]);
        double color_penalty=std::min(d,.00048)*(n*n*.125+tone*.28);
        // Protect broad panels as well as the edge close to its current
        // endpoint. These layers pass within a few millimetres of the coat.
        double bridge=std::max(0.,d-.00072);
        double curve=std::abs(double((pos[b]-pos[a]).dot(norm[a])));
        double contour=detail?.25:(hair?.0:.62);
        return loss+(hair?.00031:.0031)*d+color_penalty
            +contour*(curve*curve+.014*bridge);
    }
    void push(int a,int b){
        work.push({price(a,b),a,b,verts[a].generation,verts[b].generation});
    }
    void edges(){
        for(auto& f:triangles){
            if(!f.alive)continue;
            for(int j=0;j<3;++j){
                int a=f.v[j],b=f.v[(j+1)%3];
                push(a,b);push(b,a);
            }
        }
    }
    bool can_move(int a,int b)const {
        int lost=0;
        for(int index:verts[a].faces){
            auto& f=triangles[index];
            if(!f.alive)continue;
            if(f.has(b)){++lost;continue;}
            V p[3];
            for(int j=0;j<3;++j)p[j]=pos[f.v[j]==a?b:f.v[j]];
            V next=(p[1]-p[0]).cross(p[2]-p[0]);
            if(next.squared()<1.e-19f || next.dot(f.normal)<.06f*std::sqrt(next.squared()))return false;
        }
        const auto& part=islands[roots[a]];
        return lost && part.remaining-lost>=part.floor;
    }
    void collapse(int a,int b) {
        auto &src=verts[a];
        auto &dst=verts[b];
        src.removed=true;
        dst.metric.absorb(src.metric);
        ++dst.generation;
        auto& part=islands[roots[a]];
        for(int index:src.faces){
            auto &f=triangles[index];
            if(!f.alive)continue;
            if(f.has(b)){f.alive=false;--part.remaining;--live;continue;}
            for(auto& j:f.v)if(j==a)j=b;
            dst.faces.push_back(index);
        }
        vector<int> around;
        int kept=0;
        for(int index:dst.faces){
            auto &f=triangles[index];
            if(!f.alive)continue;
            dst.faces[kept++]=index;
            for(int q:f.v)if(q!=b)around.push_back(q);
        }
        dst.faces.resize(kept);
        std::sort(around.begin(),around.end());
        auto last=std::unique(around.begin(),around.end());
        for(auto i=around.begin();i!=last;++i){push(b,*i);push(*i,b);}
    }
    void prune(int target,int level) {
        if(live<=target||detail)return;
        // Discard the smallest disconnected decorative shells first. Never
        // remove narrow outlines just because their triangulation is thin.
        vector<int> parts;
        for(int i=0;i<int(islands.size());++i) {
            const auto &p=islands[i];
            if(!p.remaining||p.floor)continue;
            double cutoff=(hair?.0022:.00011)*(1+level*2);
            if(p.area<cutoff&&p.size()<(hair?.114:.027)*(1+.19*level))parts.push_back(i);
        }
        std::sort(parts.begin(),parts.end(),[&](int a,int b){return islands[a].area<islands[b].area;});
        const int keep=std::max(target,int(live*(level==0?.965:.84)));
        for(int i:parts){
            if(live<=keep)break;
            auto& p=islands[i];
            live-=p.remaining;
            p.remaining=0;
        }
        for(auto& f:triangles)if(f.alive&&!islands[roots[f.v[0]]].remaining)f.alive=false;
    }
    void shrink(int target,int level){
        prune(target,level);
        if(work.empty())edges();
        while(live>target && !work.empty()){
            auto next=work.top();work.pop();
            int a=next.from,b=next.to;
            if(verts[a].removed||verts[b].removed||next.generation_a!=verts[a].generation||next.generation_b!=verts[b].generation)continue;
            if(can_move(a,b))collapse(a,b);
        }
    }
    void emit(std::ostream& os) const {
        Index size=live*3;
        write(os,size);
        for(auto &f:triangles)if(f.alive)for(int q:f.v)write(os,verts[q].source);
    }
public:
    void run(std::istream& in,std::ostream& out,Coverage& coverage){
        Index quota[3];
        for(auto& x:quota)read(in,x);
        fit(in);
        coverage.add(0,triangles,pos);
        for(int i=0;i<3;++i){
            shrink(quota[i],i);
            emit(out);
            coverage.add(i+1,triangles,pos);
        }
    }
};
}
int main(int argc,char** argv){
    static_assert(sizeof(V)==12 && sizeof(Colour)==16);
    if(argc!=3)return 1;
    try{
        std::ifstream in(argv[1],std::ios::binary);
        std::ofstream out(argv[2],std::ios::binary);
        Index count;
        read(in,count);
        if(count<1||count>64)return 2;
        Coverage coverage;
        for(int i=0;i<count;++i)Reduction().run(in,out,coverage);
        if(!coverage.report(out)){
            std::cerr<<"Incomplete silhouette"<<std::endl;
            return 5;
        }
        return out.good()?0:4;
    }catch(const std::exception& e){
        std::cerr<<e.what()<<"\n";
        return 3;
    }
}

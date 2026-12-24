// rumore ed erosione per il generatore di mappe: gcc -O3 -march=native -shared -fPIC -ffast-math -fopenmp
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
static inline uint32_t hs(int x,int y,uint32_t s){uint32_t h=x*374761393u+y*668265263u+s*2246822519u;h=(h^(h>>13))*1274126177u;return h^(h>>16);}
static inline float gr(int ix,int iy,float x,float y,uint32_t s){uint32_t h=hs(ix,iy,s);float a=(h&0xffff)*(6.2831853f/65536.f);return cosf(a)*x+sinf(a)*y;}
static float pn(float x,float y,uint32_t s){int ix=(int)floorf(x),iy=(int)floorf(y);float fx=x-ix,fy=y-iy;float u=fx*fx*fx*(fx*(fx*6-15)+10),v=fy*fy*fy*(fy*(fy*6-15)+10);
 float a=gr(ix,iy,fx,fy,s),b=gr(ix+1,iy,fx-1,fy,s),c=gr(ix,iy+1,fx,fy-1,s),d=gr(ix+1,iy+1,fx-1,fy-1,s);return 1.5f*(a+(b-a)*u+(c-a)*v+(a-b-c+d)*u*v);}
// tipo 0 fbm, 1 creste, 2 billow
void noise(float*o,int n,float cell,float freq,int oct,float gain,uint32_t seed,int type,const float*wx,const float*wy){
#pragma omp parallel for schedule(static)
 for(int j=0;j<n;j++)for(int i=0;i<n;i++){float x=(i-(n-1)/2)*cell,y=(j-(n-1)/2)*cell;if(wx){x+=wx[j*n+i];y+=wy[j*n+i];}
  float f=freq,a=1,s=0,t=0,p=1;for(int k=0;k<oct;k++){float v=pn(x*f+k*17.3f,y*f-k*9.1f,seed+k*101);if(type==1){v=1-fabsf(v)*1.35f;if(v<0)v=0;v*=v;v*=p;p=v*1.6f;if(p>1)p=1;}else if(type==2)v=fabsf(v)*2-1;s+=v*a;t+=a;a*=gain;f*=2.03f;}
  o[j*n+i]=s/t;}
}
static inline float rnd(uint64_t*s){*s^=*s<<13;*s^=*s>>7;*s^=*s<<17;return (*s&0xffffff)/16777216.f;}
// erosione a gocce; m = intensita' per cella
void erode(float*h,const float*m,int n,int drops,uint32_t seed,float cell,float minh){uint64_t s=seed*2654435761ull+88172645463325252ull;const int R=3;float br[49];float sum=0;for(int y=-R;y<=R;y++)for(int x=-R;x<=R;x++){float d=sqrtf(x*x+y*y);float w=d<R?R-d:0;br[(y+R)*7+x+R]=w;sum+=w;}for(int i=0;i<49;i++)br[i]/=sum;
 for(int d=0;d<drops;d++){float x=4+rnd(&s)*(n-9),y=4+rnd(&s)*(n-9),dx=0,dy=0,v=1,w=1,c=0;if(m[(int)y*n+(int)x]<rnd(&s))continue;
  for(int k=0;k<70;k++){int ix=x,iy=y;float fx=x-ix,fy=y-iy;int p=iy*n+ix;float a=h[p],b=h[p+1],e=h[p+n],f=h[p+n+1];float gx=((b-a)*(1-fy)+(f-e)*fy)/cell,gy=((e-a)*(1-fx)+(f-b)*fx)/cell,H=a*(1-fx)*(1-fy)+b*fx*(1-fy)+e*(1-fx)*fy+f*fx*fy;
   dx=dx*.06f-gx*.94f;dy=dy*.06f-gy*.94f;float l=sqrtf(dx*dx+dy*dy);if(l<1e-6f)break;dx/=l;dy/=l;float nx=x+dx,ny=y+dy;if(nx<4||ny<4||nx>n-5||ny>n-5)break;
   int jx=nx,jy=ny;float gx2=nx-jx,gy2=ny-jy;int q=jy*n+jx;float H2=h[q]*(1-gx2)*(1-gy2)+h[q+1]*gx2*(1-gy2)+h[q+n]*(1-gx2)*gy2+h[q+n+1]*gx2*gy2;float dh=H2-H;
   if(H2<minh)break;float cap=fmaxf(-dh/cell,.012f)*v*w*3.2f;
   if(c>cap||dh>0){float dep=dh>0?fminf(dh,c):(c-cap)*.28f;c-=dep;h[p]+=dep*(1-fx)*(1-fy);h[p+1]+=dep*fx*(1-fy);h[p+n]+=dep*(1-fx)*fy;h[p+n+1]+=dep*fx*fy;}
   else{float er=fminf((cap-c)*.26f,-dh)*m[p];for(int yy=-R;yy<=R;yy++)for(int xx=-R;xx<=R;xx++)h[p+yy*n+xx]-=er*br[(yy+R)*7+xx+R];c+=er;}
   v=sqrtf(fmaxf(.05f,v*v-dh*.35f));w*=.985f;x=nx;y=ny;}}
}
// scioglie i pendii oltre l'angolo massimo (tan)
void thermal(float*h,const float*maxt,int n,int it,float cell){for(int k=0;k<it;k++)for(int j=1;j<n-1;j++)for(int i=1;i<n-1;i++){int p=j*n+i;int nb[4]={p-1,p+1,p-n,p+n};for(int q=0;q<4;q++){float d=h[p]-h[nb[q]],t=maxt[p]*cell;if(d>t){float a=(d-t)*.25f;h[p]-=a;h[nb[q]]+=a;}}}}

// Aiuti veloci per cuocere le texture delle creature: triangoli in spazio UV, celle di Voronoi 3D, rumore frattale.
#include <math.h>
#include <stdlib.h>
#include <string.h>
static inline unsigned h3(int x,int y,int z,unsigned s){unsigned h=s+(unsigned)x*374761393u+(unsigned)y*668265263u+(unsigned)z*2147483647u;h=(h^(h>>13))*1274126177u;h^=h>>16;h*=2246822519u;return h^(h>>13);}
static inline float r1(unsigned h){return (h&0xffffff)/16777215.f;}
// per ogni pixel: indice del triangolo e coordinate baricentriche
void raster(const float*uv,int nt,int W,int H,int*id,float*bc){
	for(int i=0;i<W*H;i++)id[i]=-1;
	for(int t=0;t<nt;t++){const float*a=uv+t*6;float ax=a[0]*W-.5f,ay=a[1]*H-.5f,bx=a[2]*W-.5f,by=a[3]*H-.5f,cx=a[4]*W-.5f,cy=a[5]*H-.5f;float d=(bx-ax)*(cy-ay)-(cx-ax)*(by-ay);if(fabsf(d)<1e-9f)continue;
		int x0=(int)floorf(fminf(ax,fminf(bx,cx)))-1,x1=(int)ceilf(fmaxf(ax,fmaxf(bx,cx)))+1,y0=(int)floorf(fminf(ay,fminf(by,cy)))-1,y1=(int)ceilf(fmaxf(ay,fmaxf(by,cy)))+1;if(x0<0)x0=0;if(y0<0)y0=0;if(x1>=W)x1=W-1;if(y1>=H)y1=H-1;
		for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float u=((x-ax)*(cy-ay)-(cx-ax)*(y-ay))/d,v=((bx-ax)*(y-ay)-(x-ax)*(by-ay))/d,w=1-u-v;float m=fminf(u,fminf(v,w));int k=y*W+x;float e=.75f/sqrtf(fabsf(d));if(m<-e)continue;if(id[k]>=0&&m<0)continue;id[k]=t;bc[k*3]=w;bc[k*3+1]=u;bc[k*3+2]=v;}}
}
// F1, F2 e numero casuale della cella piu' vicina
void celle(const float*p,int n,unsigned s,float*o){
	#pragma omp parallel for
	for(int i=0;i<n;i++){float x=p[i*3],y=p[i*3+1],z=p[i*3+2];int X=floorf(x),Y=floorf(y),Z=floorf(z);float f1=9,f2=9;unsigned c=0;
		for(int a=-1;a<=1;a++)for(int b=-1;b<=1;b++)for(int g=-1;g<=1;g++){unsigned h=h3(X+a,Y+b,Z+g,s);float dx=X+a+.12f+.76f*r1(h)-x,dy=Y+b+.12f+.76f*r1(h*31u+7u)-y,dz=Z+g+.12f+.76f*r1(h*131u+3u)-z;float d=sqrtf(dx*dx+dy*dy+dz*dz);if(d<f1){f2=f1;f1=d;c=h;}else if(d<f2)f2=d;}
		o[i*3]=f1;o[i*3+1]=f2;o[i*3+2]=r1(c*2654435761u);}
}
static float no(float x,float y,float z,unsigned s){int X=floorf(x),Y=floorf(y),Z=floorf(z);float a=x-X,b=y-Y,c=z-Z;a=a*a*a*(a*(a*6-15)+10);b=b*b*b*(b*(b*6-15)+10);c=c*c*c*(c*(c*6-15)+10);float r=0;for(int i=0;i<2;i++)for(int j=0;j<2;j++)for(int k=0;k<2;k++)r+=r1(h3(X+i,Y+j,Z+k,s))*(i?a:1-a)*(j?b:1-b)*(k?c:1-c);return r;}
void frattale(const float*p,int n,int ott,unsigned s,float*o){
	#pragma omp parallel for
	for(int i=0;i<n;i++){float a=.5f,t=0,w=0,x=p[i*3],y=p[i*3+1],z=p[i*3+2];for(int k=0;k<ott;k++){t+=a*no(x,y,z,s+k*17);w+=a;a*=.5f;x=x*2.03f+3.1f;y=y*2.03f+1.7f;z=z*2.03f+5.3f;}o[i]=t/w;}
}

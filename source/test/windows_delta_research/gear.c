#include <stdint.h>
#include <stddef.h>
static uint64_t t[256];
void init(void) {uint64_t x=0x8c3c010cb4754c9dULL; for(int i=0;i<256;i++){x+=0x9e3779b97f4a7c15ULL;uint64_t z=x;z=(z^(z>>30))*0xbf58476d1ce4e5b9ULL;z=(z^(z>>27))*0x94d049bb133111ebULL;t[i]=z^(z>>31);}}
size_t cut(const unsigned char *p,size_t n,size_t min,size_t max,uint64_t mask){if(n<=min)return n;if(n>max)n=max;uint64_t h=0;for(size_t i=min;i<n;i++){h=(h<<1)+t[p[i]];if((h&mask)==0)return i+1;}return n;}

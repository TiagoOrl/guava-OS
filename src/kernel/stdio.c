#include "stdio.h"
#include "print.h"


void putc(char c)
{
    _x86_video_writecharteletype(c, 0);
}


void puts(const char* s)
{
    while(*s)
    {
        putc(*s);
        s++;
    }
}
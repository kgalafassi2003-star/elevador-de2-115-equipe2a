/* stub_pc/sys/alt_stdio.h - alt_putstr/alt_putchar/alt_printf sobre stdio do PC */
#ifndef STUB_ALT_STDIO_H_
#define STUB_ALT_STDIO_H_
#include <stdio.h>
#define alt_putstr(s)     fputs((s), stdout)
#define alt_putchar(c)    putchar(c)
#define alt_printf(...)   printf(__VA_ARGS__)
#endif

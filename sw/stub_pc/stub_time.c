/* stub_pc/stub_time.c - alt_nticks()/alt_ticks_per_second() no PC */
#define _POSIX_C_SOURCE 200809L
#include <time.h>
#include "sys/alt_alarm.h"
uint32_t alt_ticks_per_second(void) { return 1000; }
uint32_t alt_nticks(void)
{
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint32_t)(ts.tv_sec * 1000u + ts.tv_nsec / 1000000u);
}

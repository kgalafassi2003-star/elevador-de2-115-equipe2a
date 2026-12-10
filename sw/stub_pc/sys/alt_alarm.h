/* stub_pc/sys/alt_alarm.h - base de tempo de 1 ms sobre o relogio do PC */
#ifndef STUB_ALT_ALARM_H_
#define STUB_ALT_ALARM_H_
#include <stdint.h>
uint32_t alt_nticks(void);
uint32_t alt_ticks_per_second(void);
#endif

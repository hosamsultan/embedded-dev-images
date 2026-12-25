#include <stdint.h>

volatile uint32_t g_counter = 1U;      /* .data */
volatile uint32_t g_zero;              /* .bss */
volatile float g_scale = 1.5f;         /* exercises the hard-float ABI */

int main(void)
{
    for (;;) {
        g_counter = (uint32_t)((float)g_counter * g_scale) + g_zero;
    }
}

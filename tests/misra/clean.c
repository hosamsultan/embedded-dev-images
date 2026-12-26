/* MISRA-clean counterpart of violations.c: tests/base.sh asserts that the addon
 * reports nothing here. */
#include <stdint.h>

static int32_t clamp_percent(int32_t value)
{
    const int32_t percent_min = 0;
    const int32_t percent_max = 100;
    int32_t result = value;

    if (value < percent_min) {
        result = percent_min;
    } else if (value > percent_max) {
        result = percent_max;
    } else {
        /* Already in range. */
    }

    return result;
}

int main(void)
{
    return (int)clamp_percent(42);
}

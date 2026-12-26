/* Deliberate MISRA C:2012 violations: tests/base.sh asserts that each rule named
 * below is reported. Never "fix" this file. */
#include <stdint.h>
#include <stdlib.h>

int32_t violations(int32_t value);

int32_t violations(int32_t value)
{
    int32_t result = 010;            /* 7.1: octal constant */
    void *buffer = malloc(16U);      /* 21.3: dynamic memory */

    if (value > 0)
        result = value;              /* 15.6: body is not a compound statement */

    switch (value) {                 /* 16.4: no default label */
    case 1:
        result = violations(0);      /* 17.2: recursion */
        break;
    case 2:
        result = 2;
        break;
    }

    if (buffer == NULL) {
        goto out;                    /* 15.1: goto */
    }
    free(buffer);

out:
    return result;
}

/* Funciones de soporte que el compilador puede pedir aunque no se llamen a mano (no hay libc).
 * La multiplicacion y la division las aporta libgcc (-lgcc), compilada para RV32I. */
#include <stddef.h>

void *memcpy(void *d, const void *s, size_t n)
{
    unsigned char *dd = d;
    const unsigned char *ss = s;
    if ((((size_t)dd | (size_t)ss) & 3u) == 0)
        while (n >= 4) { *(unsigned *)dd = *(const unsigned *)ss; dd += 4; ss += 4; n -= 4; }
    while (n--) *dd++ = *ss++;
    return d;
}

void *memset(void *d, int c, size_t n)
{
    unsigned char *dd = d;
    while (n--) *dd++ = (unsigned char)c;
    return d;
}

void *memmove(void *d, const void *s, size_t n)
{
    unsigned char *dd = d;
    const unsigned char *ss = s;
    if (dd < ss) while (n--) *dd++ = *ss++;
    else         { dd += n; ss += n; while (n--) *--dd = *--ss; }
    return d;
}

int memcmp(const void *a, const void *b, size_t n)
{
    const unsigned char *x = a, *y = b;
    while (n--) { if (*x != *y) return *x - *y; x++; y++; }
    return 0;
}

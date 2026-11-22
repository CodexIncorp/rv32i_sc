/* Prueba autoverificable de lo que genera el compilador: aritmetica, divisiones, desplazamientos,
 * conversiones de tamano, 64 bits, recursion, switch (tabla de saltos en la RAM), structs grandes (memcpy),
 * constantes en .rodata, variables .data y .bss. Los valores esperados estan calculados aparte (Python).
 * LEDs: 0x1FF = todo bien; 0x100 | (linea & 0xFF) = primera comprobacion que fallo. */
#include "hw.h"

static unsigned fails, first_fail;
#define CHECK(c) do { if (!(c)) { if (!first_fail) first_fail = __LINE__; fails++; } } while (0)

/* volatile: impide que el compilador calcule los resultados en tiempo de compilacion */
volatile int      vi = 7, vj = 6, vneg = -7, vc = 200, vn = 10;
volatile unsigned vu = 0xFFFFFFF0u;

const int table[8]   = {3, 1, 4, 1, 5, 9, 2, 6};      /* .rodata */
int       data_arr[8] = {8, 7, 6, 5, 4, 3, 2, 1};      /* .data   */
int       bss_arr[8];                                  /* .bss    */
const char texto[]   = "RISC-V";

struct Big { int v[32]; };
struct Big big_a, big_b;

static int fib(int n)  { return n < 2 ? n : fib(n - 1) + fib(n - 2); }
static int fact(int n) { return n <= 1 ? 1 : n * fact(n - 1); }

__attribute__((noinline)) static int sw(int x)
{
    switch (x) {
    case 0: return 5;  case 1: return 17; case 2: return 3;  case 3: return 9;  case 4: return 22;
    case 5: return 1;  case 6: return 8;  case 7: return 40; case 8: return 6;  case 9: return 13;
    default: return -1;
    }
}

__attribute__((noinline)) static unsigned slen(const char *s) { unsigned n = 0; while (s[n]) n++; return n; }

int main(void)
{
    /* multiplicacion y division (libgcc) */
    CHECK(vi * vj == 42);
    CHECK(vneg * vneg == 49);
    CHECK(vneg * vj == -42);
    CHECK(vi / 2 == 3);
    CHECK(vneg / 2 == -3);
    CHECK(vneg % 2 == -1);
    CHECK(vu / 3 == 1431655760u);
    CHECK(vu % 7 == 2u);
    CHECK(1000000007u % (unsigned)(vi + 90) == 41u);          /* 97 */

    /* desplazamientos */
    CHECK((1 << vi) == 128);
    CHECK((vneg >> 1) == -4);                                 /* aritmetico */
    CHECK((vu >> 4) == 0x0FFFFFFFu);                          /* logico */
    CHECK(((unsigned)vneg >> 28) == 0xFu);

    /* conversiones de tamano y signo */
    CHECK((signed char)vc == -56);
    CHECK((unsigned char)vneg == 249);
    CHECK((short)(vc * 350) == 4464);                         /* 70000 */
    CHECK((unsigned short)vneg == 65529);

    /* 64 bits (libgcc) */
    CHECK((long long)vi * 1000000000LL == 7000000000LL);
    CHECK((long long)vneg * 3000000000LL == -21000000000LL);
    CHECK((unsigned long long)7000000000ULL / (unsigned)vi == 1000000000ULL);
    CHECK(((1ULL << (vn + 30)) >> 38) == 4ULL);

    /* recursion y pila */
    CHECK(fib(vn) == 55);
    CHECK(fact(vi) == 5040);

    /* .rodata, .data y .bss */
    int s = 0;
    for (int i = 0; i < 8; i++) s += table[i];
    CHECK(s == 31);
    CHECK(table[vi & 7] == 6);
    for (int i = 0; i < 8; i++) s += bss_arr[i];
    CHECK(s == 31);                                           /* .bss en cero aunque la RAM tuviera basura */
    for (int i = 0; i < 7; i++)                               /* ordenar .data (burbuja) */
        for (int j = 0; j < 7 - i; j++)
            if (data_arr[j] > data_arr[j + 1]) { int t = data_arr[j]; data_arr[j] = data_arr[j + 1]; data_arr[j + 1] = t; }
    for (int i = 0; i < 8; i++) CHECK(data_arr[i] == i + 1);
    CHECK((&data_arr[7])[-3] == 5);

    /* switch con tabla de saltos */
    int total = 0;
    for (int i = 0; i < 10; i++) total += sw(i);
    CHECK(total == 124);
    CHECK(sw(vn) == -1);

    /* structs grandes y memcpy/memset/memcmp */
    for (int i = 0; i < 32; i++) big_a.v[i] = i * 3;
    big_b = big_a;
    for (int i = 0; i < 32; i++) CHECK(big_b.v[i] == i * 3);
    CHECK(__builtin_memcmp(&big_a, &big_b, sizeof big_a) == 0);
    __builtin_memset(&big_b, 0, sizeof big_b);
    CHECK(big_b.v[31] == 0 && big_b.v[0] == 0);
    CHECK(__builtin_memcmp(&big_a, &big_b, sizeof big_a) != 0);

    /* cadenas */
    CHECK(slen(texto) == 6);
    CHECK(texto[5] == 'V');

    LEDS = fails ? (0x100u | (first_fail & 0xFFu)) : 0x1FFu;
    HALT();
    return 0;
}

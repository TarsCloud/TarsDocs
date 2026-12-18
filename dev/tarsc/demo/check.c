#include "Hello.h"
#include <stdio.h>
#include <string.h>

static int roundtrip(int no) {
    TestApp_User *src = TestApp_User_new(), *dst = TestApp_User_new();
    TarsOutputStream *out = TarsOutputStream_new();
    TarsInputStream *in = TarsInputStream_new();
    const unsigned char expected[] = {0, (unsigned char)no, 0x16, 4, 'T', 'a', 'r', 's'};
    int result = 1;
    if (!src || !dst || !out || !in) goto cleanup;
    src->no = no;
    if (JString_assign(src->name, "Tars", 4) || src->writeTo(src, out) ||
        TarsOutputStream_getLength(out) != sizeof(expected) ||
        memcmp(TarsOutputStream_getBuffer(out), expected, sizeof(expected)) ||
        TarsInputStream_setBuffer(in, TarsOutputStream_getBuffer(out),
                                  TarsOutputStream_getLength(out)) ||
        dst->readFrom(dst, in)) goto cleanup;
    if (dst->no != no || strcmp(JString_data(dst->name), "Tars")) goto cleanup;
    if (no == 1) printf("%d %s\n", dst->no, JString_data(dst->name));
    result = 0;
cleanup:
    if (in) TarsInputStream_del(&in);
    if (out) TarsOutputStream_del(&out);
    if (src) TestApp_User_del(&src);
    if (dst) TestApp_User_del(&dst);
    return result;
}

int main(void) {
    return roundtrip(-1) || roundtrip(1);
}

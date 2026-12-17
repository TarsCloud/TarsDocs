#include "Hello.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>

int main(void) {
    TestApp_User *src = TestApp_User_new(), *dst = TestApp_User_new();
    TarsOutputStream *out = TarsOutputStream_new();
    TarsInputStream *in = TarsInputStream_new();
    assert(src && dst && out && in);
    src->no = 1;
    if (JString_assign(src->name, "Tars", 4) || src->writeTo(src, out) ||
        TarsInputStream_setBuffer(in, TarsOutputStream_getBuffer(out),
                                  TarsOutputStream_getLength(out)) ||
        dst->readFrom(dst, in)) return 1;
    if (dst->no != 1 || strcmp(JString_data(dst->name), "Tars")) return 1;
    printf("%d %s\n", dst->no, JString_data(dst->name));
    TarsInputStream_del(&in);
    TarsOutputStream_del(&out);
    TestApp_User_del(&src);
    TestApp_User_del(&dst);
    return 0;
}

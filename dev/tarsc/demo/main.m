#import "TestAppHello.h"
int main(void) {
    @autoreleasepool {
        TestAppUser *user = [TestAppUser new];
        user.no = 1;
        user.name = @"Tars";
        if (user.no != 1 || ![user.name isEqualToString:@"Tars"]) return 1;
        printf("%d %s\n", user.no, user.name.UTF8String);
    }
    return 0;
}

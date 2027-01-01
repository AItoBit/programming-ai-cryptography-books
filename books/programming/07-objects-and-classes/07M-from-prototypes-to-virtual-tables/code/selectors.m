#include <objc/runtime.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct { const char *owner; int value; } Receipt;

__attribute__((objc_root_class))
@interface Base { Class isa; }
- (int)adjust:(int)x;
- (Receipt)cost:(int)x;
@end

@implementation Base
- (int)adjust:(int)x { return x; }
- (Receipt)cost:(int)x { return (Receipt){"Base", [self adjust:x] + 1}; }
@end

@interface Child : Base
- (Receipt)parentCost:(int)x;
@end
@implementation Child
- (int)adjust:(int)x { return 2 * x; }
- (Receipt)cost:(int)x { return (Receipt){"Child", [self adjust:x] + 10}; }
- (Receipt)parentCost:(int)x { return [super cost:x]; }
@end

@interface Leaf : Child
@end
@implementation Leaf
@end

@interface Sibling : Base
@end
@implementation Sibling
@end

@interface Patch : Child
@end
@implementation Patch
- (Receipt)cost:(int)x {
    return (Receipt){"PatchedChild", [self adjust:x] + 100};
}
@end

static id make(const char *name) {
    Class cls = objc_getClass(name);
    id instance = cls ? class_createInstance(cls, 0) : nil;
    if (!instance) exit(2);
    return instance;
}

static void emit(const char *phase, const char *label, Receipt receipt) {
    printf("%s,%s,%s,", phase, label, receipt.owner);
    if (receipt.value < 0) puts("-");
    else printf("%d\n", receipt.value);
}

int main(void) {
    Base *base = make("Base");
    Child *child = make("Child");
    Leaf *leaf = make("Leaf");
    Sibling *sibling = make("Sibling");
    emit("virtual", "base", [base cost:3]);
    emit("virtual", "child", [child cost:3]);
    emit("virtual", "leaf", [leaf cost:3]);
    emit("virtual", "sibling", [sibling cost:3]);
    emit("parent", "leaf", [leaf parentCost:3]);
    SEL absent = sel_registerName("unimplemented:");
    if (class_getInstanceMethod(object_getClass(leaf), absent)) return 3;
    emit("lookup", "leaf", (Receipt){"missing", -1});
    Class cls = objc_getClass("Child");
    SEL key = @selector(cost:);
    Method old = class_getInstanceMethod(cls, key);
    Method replacement = class_getInstanceMethod(objc_getClass("Patch"), key);
    if (!old || !replacement) return 4;
    IMP prior = class_replaceMethod(cls, key, method_getImplementation(replacement),
                                    method_getTypeEncoding(replacement));
    if (!prior) return 5;
    emit("replacement", "leaf", [leaf cost:3]);
    emit("replacement", "base", [base cost:3]);
    object_dispose(sibling);
    object_dispose(leaf);
    object_dispose(child);
    object_dispose(base);
    return 0;
}

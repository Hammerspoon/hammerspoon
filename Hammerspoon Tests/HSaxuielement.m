#import "HSTestCase.h"

@interface HSaxuielement : HSTestCase
@end

@implementation HSaxuielement
- (void)setUp {
    [super setUpWithRequire:@"test_axuielement"];
}
- (void)testWindowElementsForPIDArguments {
    RUN_LUA_TEST();
}
- (void)testWindowElementsForPIDBatch {
    RUN_LUA_TEST();
}
@end

#import "HSTestCase.h"
#import "../extensions/spaces/compat.h"

static CGError setupResult, moveResult, cleanupResult;
static int calls;
static CGError setCompat(int connection, uint64_t space, int identifier) {
    NSCAssert(connection == 7 && space == 20, @"unexpected target");
    if (identifier) {
        calls++;
        NSCAssert(calls == 1 && identifier == 0x79616265, @"setup must be first");
        return setupResult;
    }
    calls++;
    NSCAssert(calls == 3, @"cleanup must follow the move");
    return cleanupResult;
}
static CGError setWorkspace(int connection, uint32_t *windows, int count, int identifier) {
    calls++;
    NSCAssert(calls == 2 && connection == 7 && count == 1 && windows[0] == 42 &&
              identifier == 0x79616265, @"unexpected move");
    return moveResult;
}

@interface HSspacesTests : HSTestCase
@end

@implementation HSspacesTests

- (void)setUp {
    [super setUpWithRequire:@"test_spaces"];
    setupResult = moveResult = cleanupResult = kCGErrorSuccess;
    calls = 0;
}

- (void)testCompatibilitySuccess {
    HSSpacesCompatResult result = HSSpacesMoveWithCompatID(7, 42, 20, setCompat, setWorkspace);
    XCTAssertEqual(result.setup, kCGErrorSuccess);
    XCTAssertEqual(result.move, kCGErrorSuccess);
    XCTAssertEqual(result.cleanup, kCGErrorSuccess);
    XCTAssertEqual(calls, 3);
}

- (void)testCompatibilitySetupFailure {
    setupResult = kCGErrorFailure;
    HSSpacesCompatResult result = HSSpacesMoveWithCompatID(7, 42, 20, setCompat, setWorkspace);
    XCTAssertEqual(result.setup, kCGErrorFailure);
    XCTAssertEqual(calls, 1); // No move or reset when installing the ID failed.
}

- (void)testCompatibilityMoveFailureStillCleansUp {
    moveResult = kCGErrorIllegalArgument;
    HSSpacesCompatResult result = HSSpacesMoveWithCompatID(7, 42, 20, setCompat, setWorkspace);
    XCTAssertEqual(result.move, kCGErrorIllegalArgument);
    XCTAssertEqual(result.cleanup, kCGErrorSuccess);
    XCTAssertEqual(calls, 3);
}

- (void)testCompatibilityCleanupFailurePreservesBothErrors {
    moveResult = kCGErrorIllegalArgument;
    cleanupResult = kCGErrorFailure;
    HSSpacesCompatResult result = HSSpacesMoveWithCompatID(7, 42, 20, setCompat, setWorkspace);
    XCTAssertEqual(result.move, kCGErrorIllegalArgument);
    XCTAssertEqual(result.cleanup, kCGErrorFailure);
    XCTAssertEqual(calls, 3);
}

- (void)testCompatibilityCleanupFailureAfterSuccessfulMove {
    cleanupResult = kCGErrorFailure;
    HSSpacesCompatResult result = HSSpacesMoveWithCompatID(7, 42, 20, setCompat, setWorkspace);
    XCTAssertEqual(result.move, kCGErrorSuccess);
    XCTAssertEqual(result.cleanup, kCGErrorFailure);
    XCTAssertEqual(calls, 3);
}

- (void)testApplicationAssignmentArguments {
    RUN_LUA_TEST()
}

- (void)testApplicationAssignmentMissingProcess {
    RUN_LUA_TEST()
}

- (void)testApplicationAssignmentMissingSpace {
    RUN_LUA_TEST()
}

@end

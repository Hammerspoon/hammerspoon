#pragma once

#import <ApplicationServices/ApplicationServices.h>

typedef struct {
    CGError setup;
    CGError move;
    CGError cleanup;
} HSSpacesCompatResult;

// Keep the temporary Space compatibility ID scoped to the request, including
// when moving the window fails. Function arguments allow testing error paths
// without changing real desktops or depending on a particular macOS release.
static inline HSSpacesCompatResult HSSpacesMoveWithCompatID(
    int connection, uint32_t window, uint64_t space,
    CGError (*setCompatID)(int, uint64_t, int),
    CGError (*setWorkspace)(int, uint32_t *, int, int)) {
    HSSpacesCompatResult result = {kCGErrorSuccess, kCGErrorSuccess, kCGErrorSuccess};
    result.setup = setCompatID(connection, space, 0x79616265);
    if (result.setup == kCGErrorSuccess) {
        result.move = setWorkspace(connection, &window, 1, 0x79616265);
        result.cleanup = setCompatID(connection, space, 0);
    }
    return result;
}

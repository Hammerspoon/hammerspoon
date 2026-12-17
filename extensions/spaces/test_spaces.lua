local spaces = require("hs.spaces")

function testApplicationAssignmentArguments()
    for _,args in ipairs({{}, {1}, {"1", 0}, {1, "0"}, {1.5, 0}, {1, 0.5},
                          {0, 0}, {-1, 0}, {2147483648, 0}, {1, -1}, {1, 0, true}}) do
        local ok = pcall(spaces.assignApplicationToSpace, table.unpack(args))
        assertFalse(ok)
    end
    return success()
end

function testApplicationAssignmentMissingProcess()
    -- No running application can have this PID. Do not alter any real assignment.
    local result, message = spaces.assignApplicationToSpace(2147483647, 0)
    assertIsNil(result)
    assertIsEqual("process is not a running application", message)
    return success()
end

function testApplicationAssignmentMissingSpace()
    -- SLSSpaceGetType alone can return user-space type for fabricated IDs.
    -- Inventory validation must reject one before making an assignment request.
    local result, message = spaces.assignApplicationToSpace(hs.processInfo.processID, math.maxinteger)
    assertIsNil(result)
    assertIsString(message)
    assertTrue(message == "target Space is not an existing regular desktop" or
               message == "SLSCopyManagedDisplaySpaces returned NULL" or
               message == "SLSProcessAssignToSpace is unavailable")
    return success()
end

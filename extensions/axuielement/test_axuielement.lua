local ax = require("hs.axuielement")

function testWindowElementsForPIDArguments()
    for _, pid in ipairs({0, -1, 2147483648, 1.5, "not a pid"}) do
        assertFalse(pcall(ax.windowElementsForPID, pid))
    end
    assertFalse(pcall(ax.windowElementsForPID, hs.processInfo.processID, -1))
    assertFalse(pcall(ax.windowElementsForPID, hs.processInfo.processID, 1.5))
    assertFalse(pcall(ax.windowElementsForPID, hs.processInfo.processID, math.maxinteger))
    return success()
end

function testWindowElementsForPIDBatch()
    local pid = hs.processInfo.processID
    local elements, nextID = ax.windowElementsForPID(pid)
    if not elements then
        -- Feature detection is an intentional part of the API contract.
        assertIsString(nextID)
        return success()
    end
    assertIsTable(elements)
    assertIsNumber(nextID)
    assertTrue(nextID >= 0 and nextID <= 4096)
    for _, element in ipairs(elements) do
        assertIsUserdataOfType("hs.axuielement", element)
        assertIsEqual(pid, element:pid())
        assertIsEqual("AXWindow", element:attributeValue("AXRole"))
    end
    local second, after = ax.windowElementsForPID(pid, nextID)
    assertIsTable(second)
    assertTrue(after >= nextID and after <= nextID + 4096)
    return success()
end

hs.task = require("hs.task")

taskObject = nil
taskPID = nil
callbackCalled = false
taskExitcode = nil
taskStdout = nil
taskStderr = nil
streamingTaskStdout = ""
streamingTaskStderr = ""
streamingTaskCounter = 0

function testNewTask()
  taskObject = hs.task.new("/bin/pwd", nil)
  assertIsUserdataOfType("hs.task", taskObject)
  assertTrue(#tostring(taskObject) > 0)
  return success()
end

function simpleTaskCallback(exitCode, stdOut, stdErr)
  callbackCalled = true
  taskExitcode = exitCode
  taskStdout = stdOut
  taskStderr = stdErr
  print("simpleTaskCallback exitCode: "..tostring(exitCode))
  print("simpleTaskCallback stdOut: "..stdOut)
  print("simpleTaskCallback stdErr: "..stdErr)
end

function testSimpleTask()
  taskObject = hs.task.new("/usr/bin/true", simpleTaskCallback)
  taskObject:start()
  -- Ensure we can't start this a second time
  assertFalse(taskObject:start())
  return success()
end

function testSimpleTaskValueCheck()
  if callbackCalled then
    assertIsEqual(0, taskExitcode)
    assertIsEqual("exit", taskObject:terminationReason())
    assertTrue(#taskStdout == 0)
    assertFalse(taskObject:isRunning())
    return success()
  else
    return string.format("Waiting for success...(%s != true)", tostring(callbackCalled))
  end
end

function testSimpleTaskFail()
  taskObject = hs.task.new("/usr/bin/false", nil)
  taskObject:setCallback(simpleTaskCallback)
  taskObject:start()
  return success()
end

function testSimpleTaskFailValueCheck()
  if callbackCalled then
    assertIsEqual(1, taskExitcode)
    assertTrue(#taskStdout == 0)
    assertFalse(taskObject:isRunning())
    return success()
  else
    return string.format("Waiting for success...(%s != true)", tostring(callbackCalled))
  end
end

function testStreamingTaskCallback(exitCode, stdOut, stdErr)
  callbackCalled = true
  taskExitcode = exitCode
  taskStdout = stdOut
  taskStderr = stdErr
end

function testStreamingCallback(task, stdOut, stdErr)
  streamingTaskCounter = streamingTaskCounter + 1
  streamingTaskStdout = streamingTaskStdout..stdOut
  streamingTaskStderr = streamingTaskStderr..stdErr
  taskObject:setInput(tostring(streamingTaskCounter))
  if streamingTaskCounter > 5 then
    taskPID = task:pid()
    task:closeInput()
  end
  return true
end

function testStreamingTask()
  taskObject = hs.task.new("/bin/cat", testStreamingTaskCallback, testStreamingCallback)
  taskObject:start()
  taskObject:setInput(tostring(streamingTaskCounter))
  assertTrue(taskObject:isRunning())
  return success()
end

function testStreamingTaskValueCheck()
  if callbackCalled then
    assertIsEqual(0, taskExitcode)
    assertTrue(taskPID > 0)
    assertTrue(#taskStdout == 0)
    assertTrue(string.find(streamingTaskStdout, "12345"))
    assertFalse(taskObject:isRunning())
    return success()
  else
    return string.format("Waiting for success...(%s != true)", tostring(callbackCalled))
  end
end

function testTaskLifecycle()
  taskObject = hs.task.new("/bin/sleep", nil, {"60"})
  taskObject:start()
  assertIsUserdataOfType("hs.task", taskObject:pause())
  assertIsUserdataOfType("hs.task", taskObject:resume())
  taskObject:terminate()
  hs.timer.usleep(500000)
  assertFalse(taskObject:isRunning())
  assertIsEqual(15, taskObject:terminationStatus())
  assertIsEqual("interrupt", taskObject:terminationReason())
  return success()
end

function testTaskEnvironment()
  taskObject = hs.task.new("/bin/sleep", nil, {"60"})
  assertIsTable(taskObject:environment())
  assertIsUserdataOfType("hs.task", taskObject:setEnvironment({SOMEKEY="SOMEVALUE"}))
  taskObject:start()
  assertIsEqual("SOMEVALUE", taskObject:environment()["SOMEKEY"])
  assertFalse(taskObject:setEnvironment({}))
  taskObject:interrupt()
  hs.timer.usleep(500000)
  assertFalse(taskObject:isRunning())
  return success()
end

function testTaskBlock()
  taskObject = hs.task.new("/bin/sleep", nil, {"2"})
  taskObject:start()
  taskObject:waitUntilExit()
  assertFalse(taskObject:isRunning())
  return success()
end

function testTaskWorkingDirectory()
  taskObject = hs.task.new("/bin/sleep", nil, {"60"})
  taskObject:setWorkingDirectory("/tmp")
  assertIsEqual("/tmp", taskObject:workingDirectory())
  taskObject:setStreamingCallback(function() print("unused") end)
  taskObject:start()
  assertIsEqual("/tmp", taskObject:workingDirectory())
  taskObject:terminate()
  return success()
end

-- A child which outlives the task keeps the task's stdout and stderr open
function testTaskSurvivingChild()
  callbackCalled = false
  taskStartTime = hs.timer.secondsSinceEpoch()
  taskObject = hs.task.new("/bin/sh", simpleTaskCallback, {"-c", "echo out; echo err >&2; sleep 5 & exit 3"})
  taskObject:start()
  return success()
end

function testTaskSurvivingChildValueCheck()
  if callbackCalled then
    assertTrue(hs.timer.secondsSinceEpoch() - taskStartTime < 3)
    assertIsEqual(3, taskExitcode)
    assertIsEqual("out\n", taskStdout)
    assertIsEqual("err\n", taskStderr)
    return success()
  else
    return string.format("Waiting for success...(%s != true)", tostring(callbackCalled))
  end
end

function testStreamingTaskSurvivingChild()
  callbackCalled = false
  streamingTaskStdout = ""
  taskStartTime = hs.timer.secondsSinceEpoch()
  taskObject = hs.task.new("/bin/sh", testStreamingTaskCallback, function(task, stdOut, stdErr)
    assertIsUserdataOfType("hs.task", task)
    streamingTaskStdout = streamingTaskStdout..stdOut
    return true
  end, {"-c", "echo first; (sleep 1; echo late; sleep 4) & exit 0"})
  taskObject:start()
  return success()
end

function testStreamingTaskSurvivingChildValueCheck()
  -- Wait until after the child has written to the pipe of the terminated task
  if callbackCalled and hs.timer.secondsSinceEpoch() - taskStartTime > 2 then
    assertTrue(hs.timer.secondsSinceEpoch() - taskStartTime < 4)
    assertIsEqual("first\n", streamingTaskStdout)
    assertIsEqual("", taskStdout)
    return success()
  else
    return string.format("Waiting for success...(%s != true)", tostring(callbackCalled))
  end
end

-- More than fits in a pipe
function testTaskLargeOutput()
  callbackCalled = false
  taskObject = hs.task.new("/bin/sh", testStreamingTaskCallback, {"-c", "head -c 1000000 /dev/zero | tr '\\0' x; echo done >&2"})
  taskObject:start()
  return success()
end

function testTaskLargeOutputValueCheck()
  if callbackCalled then
    assertIsEqual(0, taskExitcode)
    assertIsEqual(1000000, #taskStdout)
    assertIsEqual("done\n", taskStderr)
    return success()
  else
    return string.format("Waiting for success...(%s != true)", tostring(callbackCalled))
  end
end

---@diagnostic disable: undefined-global

local frames = {}

function frames.save(window)
	local id, app = window:id(), window:application()
	if not id or not app then return end
	return {
		id = id,
		pid = app:pid(),
		frame = window:frame().table,
		minimized = window:isMinimized(),
	}
end

function frames.restore(saved)
	if not saved then return end
	local app = hs.application.applicationForPID(saved.pid)
	local window = app and app:getWindow(saved.id)
	if not window or window:isFullScreen() then return end
	window:setFrame(saved.frame)
	if saved.minimized then window:minimize() end
	return window
end

function frames.place(window, frame)
	window:setFrame(frame)
	local actual = window:frame()
	for edge, value in pairs(frame) do
		if math.abs(actual[edge] - value) > 2 then return false end
	end
	return true
end

return frames

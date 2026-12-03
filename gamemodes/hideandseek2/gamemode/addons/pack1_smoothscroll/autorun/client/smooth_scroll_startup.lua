if SERVER then return end

local length = 0.5
local ease = 0.25
local amount = 30

hook.Add("PreGamemodeLoaded", "Reloaded_DVScrollBar_Control", function()
	local dermaCtrs = vgui.GetControlTable("DVScrollBar")
	if not dermaCtrs then return end

	local function sign(num)
		return num > 0
	end

	local function getBiggerPos(signOld, signNew, old, new)
		if signOld ~= signNew then return new end
		if signNew then return math.max(old, new) end
		return math.min(old, new)
	end

	local tScroll = 0
	local newerT = 0

	function dermaCtrs:AddScroll(delta)
		self.Old_Pos = nil
		self.Old_Sign = nil

		local oldScroll = self:GetScroll()
		delta = delta * amount

		local anim = self:NewAnimation(length, 0, ease)
		anim.StartPos = oldScroll
		anim.TargetPos = oldScroll + delta + tScroll
		tScroll = tScroll + delta

		local createdAt = RealTime()
		local doingScroll = true
		newerT = createdAt

		anim.Think = function(_, _, fraction)
			local nowPos = Lerp(fraction, anim.StartPos, anim.TargetPos)
			if createdAt == newerT then
				self:SetScroll(getBiggerPos(self.Old_Sign, sign(delta), self.Old_Pos, nowPos))
				tScroll = tScroll - tScroll * fraction
			end
			if doingScroll then
				self.Old_Sign = sign(delta)
				self.Old_Pos = nowPos
			end
			if createdAt ~= newerT then doingScroll = false end
		end

		return math.Clamp(self:GetScroll() + tScroll, 0, self.CanvasSize) ~= self:GetScroll()
	end

	derma.DefineControl("DVScrollBar", "Smooth Scrollbar", dermaCtrs, "Panel")
end)

local UITips = class("UITips",UIBase)

function UITips:onInit()
	self.csbPath = "res/ccs/UITips.csb"
	self:createNode()
	self.Image_tips = g_seekWidgetByName(self._root,"Image_tips"):show()
	self.Text_des = g_seekWidgetByName(self._root,"Text_des")
	-- self.Image_tips_tab = {}
end

function UITips:playAction(...)
	local args = {...}

	local str = args[1]
	local strs = string.split(str,"%s")
	local endStr = {}

	if type(args[2]) == "table" then
		for i,v in ipairs(strs) do
			table.insert(endStr,v)
			if args[2][i] then
				table.insert(endStr,args[2][i])
			end
		end
	elseif #args > 1 then
		for i,v in ipairs(strs) do
			table.insert(endStr,v)
			if args[i+1] then
				table.insert(endStr,args[i+1])
			end
		end
	else
		table.insert(endStr,str)
	end

	str = table.concat(endStr)

	self.Text_des:setString(str)

	local delay = cc.DelayTime:create(0.5)
	local scale = cc.ScaleTo:create(0.3,1,0.001)
	local call = cc.CallFunc:create(function ()
		self:close()
	end)
	local seq = cc.Sequence:create(delay,scale,call)

	self.Image_tips:runAction(seq)
end

return UITips
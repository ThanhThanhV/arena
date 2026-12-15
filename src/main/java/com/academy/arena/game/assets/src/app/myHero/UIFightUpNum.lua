local UIFightUpNum = class("UIFightUpNum",UIBase)

function UIFightUpNum:onInit()
	self.csbPath = "res/ccs/UIFightUpNum.csb"
	self:createNode()
	self.lastHeroData = self._args.lastHeroData
	self.newHeroData = self._args.newHeroData
	if self._args.att then
		g_seekWidgetByName(self._root,"Panel_up"):hide()
		local attTypes = {
			18,
			19,
			20,
			21
		}
		for i,v in ipairs(attTypes) do
			g_seekWidgetByName(self._root,"Text_type_"..i):hide()
		end
		for i,v in ipairs(self._args.att) do
			local text = g_seekWidgetByName(self._root,"Text_type_"..i)
			text:show()
			local name = g_tab("TAB_Attribute",v,"s_Describe")
			local str 
			if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
				str =  g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2]/100 .."%"
			else
				str =  g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2]
			end
			text:setString(str)
		end
	elseif self._args.showChangeAtt then
		g_seekWidgetByName(self._root,"Panel_up"):hide()
		local attTypes = {
			18,
			19,
			20,
			21
		}
		for i,v in ipairs(attTypes) do
			g_seekWidgetByName(self._root,"Text_type_"..i):hide()
		end
		local nextdata = {}
		for i,v in ipairs(self._args.nextData.u_Attribute) do
			if next(v) then
				table.insert(nextdata,v)
			end	
		end
		for i,v in ipairs(self._args.nextData.u_RaceAttribute) do
			if next(v) then
				table.insert(nextdata,v)
			end	
		end
		for i,v in ipairs(nextdata) do
			local text = g_seekWidgetByName(self._root,"Text_type_"..i)
			text:show()
			local name = g_tab("TAB_Attribute",v,"s_Describe")
			local str 
			if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
				str =  g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2]/100 .."%"
			else
				str =  g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2]
			end
			text:setString(str)
		end
	else
		if	g_seekWidgetByName(self._root,"Panel_down") then
			g_seekWidgetByName(self._root,"Panel_down"):hide()
		end
		local attTypes = {
			18,
			19,
			20,
			21
		}
	
		for i,v in ipairs(attTypes) do
			local text = g_seekWidgetByName(self._root,"Text_type_"..v)
			local name = g_tab("TAB_Attribute",v,"s_Describe")
			local _now = HeroCache.getHeroAttValue(self.lastHeroData,v)
			local _next = HeroCache.getHeroAttValue(self.newHeroData,v)
			local add = _next - _now
			text:setString(name.."+"..add)
		end
	end
	
end

function UIFightUpNum:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
    if eventName == "window_open" then
    	
    elseif eventName == "window_open_over" then
    	
    elseif eventName == "window_close" then
    	
    elseif eventName == "window_close_over" then

	elseif eventName == "action_over" then
		-- if self.close then
			self:close()
		-- end
    	
    end  
end

return UIFightUpNum
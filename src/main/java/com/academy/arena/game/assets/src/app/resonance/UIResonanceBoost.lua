local UIResonanceBoost = class("UIResonanceBoost",UIBase)

function UIResonanceBoost:onInit()
	self.csbPath = 'res/ccs/UIResonanceBoost.csb'
	self:createNode()
	self.nodes.Text_11:setString("LV "..self._args.lastlv)
	self.nodes.Text_11_0:setString("LV "..self._args.lv)
	local star1 = 0
	local star2 = 0
	for i,v in ipairs(self._args.list) do
		-- local data = HeroCache.getHeroInfo(v.heroid)
		if v.star == 12 then
			star1 = star1 + 1
		elseif v.star == 13 then	
			star2 = star2 + 1
		end	
	end
	self.nodes.Text_12:setString(string.format(g_getStrById(3940),star1))
	self.nodes.Text_13:setString(string.format(g_getStrById(3941),star2))
	self:delayFunc(handler(self,self.close),1.5)
end	

return UIResonanceBoost
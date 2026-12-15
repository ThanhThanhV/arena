--
-- Author: lxx
-- Date: 2019-03-22 14:57:34
-- 对话引导
local UITaskDialogue = class("UITaskDialogue", UIBase)

function UITaskDialogue:ctor(...)
    self.csbPath = "res/ccs/UITaskDialogue.csb"
	self:createNode()
	self._sTime = os.time()
	self._args = {...}
	self.data = self._args[2].data
	self.callBack = self._args[2].callBack
	g_seekWidgetByName(self._root, "Panel_touth", handler(self, self.nextFunc))

	local Panel_effect_body = g_seekWidgetByName(self._root,"Panel_effect_body")
	local ef = g_playUIeffect(1073)
	ef:setPosition(Panel_effect_body:getContentSize().width/2,Panel_effect_body:getContentSize().height/2)
	ef:addTo(Panel_effect_body)
	self.index = 1
	self:nextFunc()
	
end


function UITaskDialogue:nextFunc()
	local des = self.data.u_GuideTips[self.index]
	local effectId = self.data.u_Music[self.index]
	
	if des then
		AudioUtils.stopEffect()
		if effectId then
			AudioUtils.setMusicVolume(0.3)
			AudioUtils.playGuideEffect(effectId)
		end
		self:updateUITaskDialogue(des[1])
		self.index = self.index + 1
	else
		if os.time() - self._sTime > 0.5 then
			AudioUtils.stopEffect()
			self:closeFunc()
		end
	end
end

function UITaskDialogue:updateUITaskDialogue(des)
	self.Text_Name = g_seekWidgetByName(self._root, "Text_Name")
	self.Text_Dialogue = g_seekWidgetByName(self._root, "Text_Dialogue")
	self.Image_left = g_seekWidgetByName(self._root, "Image_left")
	self.Text_Name:setString(self.data.s_NpcName)
	self.Text_Dialogue:setString(des)

    g_loadTextureByCode(self.Image_left,string.format("res/icon/UITaskDialogue/task_tatsuki_%d.png", self.data.CallPicture),self)
end

function UITaskDialogue:closeFunc()
	if self.callBack then
		self.callBack()	
	end

	if self and self.close then
		self:close()
	end
end

return UITaskDialogue
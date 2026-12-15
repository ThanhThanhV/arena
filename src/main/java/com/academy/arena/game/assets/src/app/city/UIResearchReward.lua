local UIResearchReward = class("UIResearchReward",UIBase)

function UIResearchReward:onInit()
	self.csbPath = "res/ccs/UIResearchReward.csb"
	self:createNode()

	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_Sure,handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
	self.nodes.Text_sure:setString(g_getStrById(73))

dump(self._args.reward)
	g_createListViewItem(self,self.nodes.ListView_reward,5,self._args.reward,self.nodes.Panel_item,handler(self,self.drawReward))

end

function UIResearchReward:drawReward( item )
	local nitem = G_ItemAll:icon({configid = item.data.itemId,netData = {count = item.data.itemNum}})
	item:addChild(nitem)
end

return UIResearchReward
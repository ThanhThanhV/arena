local UIMazeGet = class("UIMazeGet",UIBase)

function UIMazeGet:onInit()
	self.csbPath = "res/ccs/UIMazeGet.csb"
	self:createNode()

	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	local Effect = GameEffect.createEffect(self,4,78,nil,nil,false,false)
    Effect:addTo(self.nodes.Panel_win_effect)
    Effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    Effect:setAnimation(0,"animation_1",false)
dump(self._args.reward)
	g_createListViewItem(self,self.nodes.ListView_reward,1,self._args.reward,self.nodes.Panel_reward,handler(self,self.updateReward))

end

function UIMazeGet:updateReward( item )
	local Image_item = g_seekWidgetByName(item,"Image_item")
	local Text_item_name = g_seekWidgetByName(item,"Text_item_name")
	local Text_item_num = g_seekWidgetByName(item,"Text_item_num")
	local data = g_tab("TAB_Item",item.data.item)
	g_loadTextureByCode(Image_item,"res/icon/Item/item_"..data.Icon..".png",self)
	Text_item_name:setString(data.s_Name)
	Text_item_num:setString(item.data.itemnum)
end

return UIMazeGet
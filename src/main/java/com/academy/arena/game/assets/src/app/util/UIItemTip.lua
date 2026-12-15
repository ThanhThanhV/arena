--
-- Author: lxx
-- Date: 2019-03-12 14:45:04
-- 道具通用tips

local UIItemTip = class("UIItemTip", UIBase)
 
function UIItemTip:onInit()
	self.csbPath = "res/ccs/UIItemTip.csb"
	self:createNode()
	self.gray = ccui.Layout:create()
	self.gray:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid) --设置颜色
    self.gray:setBackGroundColor(cc.c3b(0,0,0))
    self.gray:setOpacity(0)
	self.gray:setContentSize(640, 1136)
	self:addTouchEventListenerWithType(self.gray, handler(self, self.close))
	self._root:addChild(self.gray)

	self.goodsId = self._args.goodsId
	self.parent = self._args.parent
	
	print("GOODID:", self.goodsId)
	self.goodsInfo = g_tab("TAB_Item", self.goodsId)
	self:initUI()
	self:updateBoard()
	self:setBoardPosition()

	g_seekWidgetByName(self._root,"Text_Have"):setString(g_getStrById(360))

end

function UIItemTip:initUI()
	self.Image_bg = g_seekWidgetByName(self._root, "Image_bg")

	self.Panel_top = g_seekWidgetByName(self._root, "Panel_top")
	self.Panel_bag_item = g_seekWidgetByName(self.Panel_top, "Panel_bag_item")
	self.Text_ItemName = g_seekWidgetByName(self.Panel_top, "Text_ItemName")
	self.Text_HaveNum = g_seekWidgetByName(self.Panel_top, "Text_HaveNum")

	self.ListViewBoard = g_seekWidgetByName(self._root, "ListViewBoard")
    self.Text_ItemDescribe = g_seekWidgetByName(self._root, "Text_ItemDescribe")
    self.Image_bg_size = self.Image_bg:getContentSize()
    self._root:setLocalZOrder(1)
    self.Image_bg:setLocalZOrder(2)
end

function UIItemTip:updateBoard()
	g_creatItem(nil, self.Panel_bag_item, self.goodsId)
	local Image_icon_type = g_seekWidgetByName(self.Panel_bag_item,"Image_icon_type")
	dump(self.goodsInfo)
	if self.goodsInfo.Category == 0 then
		Image_icon_type:hide()
	else
		Image_icon_type:show()
		Image_icon_type:loadTexture("common_".. self.goodsInfo.Category ..".png",1)
	end
	self.Text_ItemName:setString(self.goodsInfo.s_Name)
	self.Text_ItemName:setColor(g_getColor(self.goodsInfo.Quality))
	g_setString(self.Text_HaveNum, UserDataCache.getItemCount(self.goodsId))

	local text = self.Text_ItemDescribe:clone()
	text:setTextAreaSize(cc.size(360, 0))
	text:setString(self.goodsInfo.s_Describe)
	local size = text:getContentSize()
	self.ListViewBoard:pushBackCustomItem(text)
	self.ListViewBoard:setContentSize( self.ListViewBoard:getContentSize().width, size.height)

	local Panel_top_size = self.Panel_top:getContentSize()
	self.Image_bg_size = cc.size(self.Image_bg_size.width, Panel_top_size.height +10 + size.height + 10)
	self.Image_bg:setContentSize(self.Image_bg_size) 
	self.Panel_top:setPosition(0,Panel_top_size.height+ 10 + size.height + 10)
	self.ListViewBoard:setPosition(10, size.height + 10)

end

function UIItemTip:setBoardPosition()
	self.parentPos = self.parent:convertToWorldSpace(cc.p(0,0))
	local parentSize = self.parent:getContentSize()
	local x,y
	if self.parentPos.y + parentSize.height + self.Image_bg_size.height + 50 < display.height then --显示在上方
		if display.width - self.parentPos.x - 20 > self.Image_bg_size.width  then--item左边对其显示
			x = self.parentPos.x
			y = self.parentPos.y + parentSize.height + 10
		elseif self.parentPos.x + parentSize.width - self.Image_bg_size.width - 20 > 0  then--右边对齐
			x = self.parentPos.x + parentSize.width - self.Image_bg_size.width
			y = self.parentPos.y + parentSize.height + 10
		else--中间
			x = self.parentPos.x + parentSize.width/2 - self.Image_bg_size.width/2
			y = self.parentPos.y + parentSize.height + 10
		end
	else--显示在下方
		if display.width - self.parentPos.x - 20 > self.Image_bg_size.width  then--item左边对其显示
			x = self.parentPos.x
			y = self.parentPos.y - self.Image_bg_size.height - 10
		elseif self.parentPos.x + parentSize.width - self.Image_bg_size.width - 20 > 0  then--右边对齐
			x = self.parentPos.x + parentSize.width - self.Image_bg_size.width
			y = self.parentPos.y - self.Image_bg_size.height - 10
		else
			x = self.parentPos.x + parentSize.width/2 - self.Image_bg_size.width/2
			y = self.parentPos.y - self.Image_bg_size.height - 10
		end

	end
	self._root:setPosition(x, y)

	
end



return UIItemTip
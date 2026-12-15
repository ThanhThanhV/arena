local UITipsTreasureDetail = class("UITipsTreasureDetail",UIBase)

function UITipsTreasureDetail:onInit()
	self.csbPath = "res/ccs/UITipsTreasureDetail.csb"
	self:createNode()
	self.configid = self._args.configid
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
	self.Panel_open_item = g_seekWidgetByName(self._root,"Panel_open_item")
	self.Panel_treasure_btn = g_seekWidgetByName(self._root,"Panel_treasure_btn")
	self.Button_treasure = g_seekWidgetByName(self._root,"Button_treasure",handler(self,self.goTo))
	self.Panel_item_show = g_seekWidgetByName(self._root,"Panel_item_show")
	self.Text_item_name = g_seekWidgetByName(self._root,"Text_item_name")
	self.Text_type_show = g_seekWidgetByName(self._root,"Text_type_show")
	self.Panel_tips_show = g_seekWidgetByName(self._root,"Panel_tips_show")
	self.Image_Sure_Gg = g_seekWidgetByName(self._root,"Image_Sure_Gg")
	self:drawList()

end

function UITipsTreasureDetail:drawList()
	local width = self.Image_Sure_Gg:getContentSize().width
	local height = self.Image_Sure_Gg:getContentSize().height
	self.Image_Sure_Gg:setContentSize(width,height + 50)
	local nitem = G_ItemAll:icon({configid = self.configid})
	self.Panel_item_show:addChild(nitem)
	self.Text_item_name:setString(g_tab("TAB_Item",self.configid,"s_Name"))
	g_setLabelScale(self.Text_item_name)
	self.Text_type_show:setString(g_tab("TAB_Item",self.configid,"s_TypeDesc"))
	local Panel_treasure_btn = self.Panel_treasure_btn:clone()
	local Button_treasure = g_seekWidgetByName(Panel_treasure_btn,"Button_treasure")
	local Panel_open_item = self.Panel_open_item:clone()
	local Text_item_num_have = g_seekWidgetByName(Panel_open_item,"Text_item_num_have")
	local Image_1_0 = g_seekWidgetByName(Panel_open_item,"Image_1_0")
	local posX = Text_item_num_have:getPositionX()
	local posY = Text_item_num_have:getPositionY()
	Text_item_num_have:setAnchorPoint(cc.p(0,1))
	local hei = 0
	for i,v in ipairs(g_tab("TAB_Item",self.configid,"u_DesId")) do
		if i >= 2 then
			if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
				Text_item_num_have:setPosition(posX,posY - (i-1)*60 )
			else
				Text_item_num_have:setPosition(posX,posY - (i)*20)
			end
		else
			if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
				Text_item_num_have:setPosition(posX,posY - (i-1)*40 )
			else
				Text_item_num_have:setPosition(posX,posY - (i-1)*20 )
			end
		end
	    local Text_chat_info_content,calWidth =  g_createRichLabelByCopy(Text_item_num_have,g_getStrById(v))
        local width = math.min(Text_item_num_have:getContentSize().width,calWidth + 10)
        if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
        	Text_chat_info_content:setContentSize(370,0)
        else
        	Text_chat_info_content:setContentSize(width,0)
        end
        Text_chat_info_content:ignoreContentAdaptWithSize(false)
        Text_chat_info_content:formatText() 
        hei = hei + Text_chat_info_content:getContentSize().height
        dump(hei)
	end

	self.ListView_1:pushBackCustomItem(Panel_open_item)   
	-- self.Button_treasure:setScale(0.8)
	self.ListView_1:pushBackCustomItem(Panel_treasure_btn)
	Text_item_num_have:setContentSize(Text_item_num_have:getContentSize().width,hei)
	if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") or FAXINGNAME == 'xmttw' or FAXINGNAME == 'obt' then
		Image_1_0:setPositionY(posY - Text_item_num_have:getContentSize().height - 80)
	else
		Image_1_0:setPositionY(posY - Text_item_num_have:getContentSize().height - 20)
	end
	-- Panel_open_item:setContentSize(Panel_open_item:getContentSize().width, Text_item_num_have:getContentSize().height + 50)
	Button_treasure:setPositionY(Image_1_0:getPositionY() + 37)
	if string.find(FAXINGNAME,"obt") then
		Button_treasure:setPositionY(Image_1_0:getPositionY() + 107)
	end
	self.ListView_1:setContentSize(self.ListView_1:getContentSize().width,Text_item_num_have:getContentSize().height + Panel_treasure_btn:getContentSize().height)
	self.Image_Sure_Gg:setContentSize(width,self.ListView_1:getContentSize().height + 200)


end

function UITipsTreasureDetail:goTo()
	self:close()
	g_openDlgWithName("UITreasureList",DlgManager._border)
end

return UITipsTreasureDetail
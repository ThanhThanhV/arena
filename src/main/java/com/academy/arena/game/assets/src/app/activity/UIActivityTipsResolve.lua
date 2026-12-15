local UIActivityTipsResolve = class("UIActivityTipsResolve",UIBase)

function UIActivityTipsResolve:onInit()

	self.csbPath = "res/ccs/UITipsResolve.csb"
	self:createNode()
	self.time = g_server_time + 3
	self.num = self._args.num or 1
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_Close = g_seekWidgetByName(self._root,"Button_Close",handler(self,self.close))
	self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sureAgain))
	self.Text_des = g_seekWidgetByName(self._root,"Text_des")
	self.Text_sure = g_seekWidgetByName(self._root,"Text_sure")
	self.Text_sure:setString(g_getStrById(73))
	self.Text_cancle = g_seekWidgetByName(self._root,"Text_cancle")
	self.Text_title = g_seekWidgetByName(self._root,"Text_title")
	self.Text_close = g_seekWidgetByName(self._root,"Text_close")
	self.Text_close:setString(g_getStrById(74))
	self.Text_num = g_seekWidgetByName(self._root,"Text_num")
	self.Text_func_des = g_seekWidgetByName(self._root,"Text_func_des")
	self.Image_res_icon = g_seekWidgetByName(self._root,"Image_res_icon")
	self.Text_no_notice = g_seekWidgetByName(self._root,"Text_no_notice")
	self.Text_tips = g_seekWidgetByName(self._root,"Text_tips")
    self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
    self.ListView_3 = g_seekWidgetByName(self._root,"ListView_3"):hide()

	if self.data then
        local layout = nil
        local num = 3
        local boder = 0 
        local margin = self.ListView_1:getItemsMargin()
        local allMargin = (#self.itemData.u_Decompose - 1)*margin
        boder = (self.ListView_1:getContentSize().width - allMargin - self.Panel_item_show:getContentSize().width*#self.itemData.u_Decompose)/2
        if #self.itemData.u_Decompose  <=3 then
            for i,v in ipairs(self.itemData.u_Decompose) do
                
                local goodsInfo = g_tab("TAB_Item",  v[1])
                local item = self.Panel_item_show:clone()
                local data = {}
                data.configid = v[1]
                data.count = v[2]
                -- g_creatItem(nil, item, v.configid)
                local nitem =  G_ItemAll:icon({configid = v[1],netData = {count = data.count * self.num}})
                item:addChild(nitem)
                g_showItemTips(item,{configid = v[1]})
                if not layout then
                    layout = ccui.Layout:create()
                    layout:setContentSize(self.ListView_1:getContentSize().width,self.Panel_item_show:getContentSize().height)
                    self.ListView_1:addChild(layout)
                end
                layout:addChild(item)
                local x = (i-1)*(item:getContentSize().width + margin +20) + boder
                item:setPosition(cc.p(x,0))
            end	
        else
            g_createListViewItemWidth(self,self.ListView_1,1,self.itemData.u_Decompose,self.Panel_item_show,handler(self,self.updateItem),#self.itemData.u_Decompose)
        end
    end
end

function UIActivityTipsResolve:update()
	if self.time then
		if self.time - g_server_time >0 then
			self.Text_sure:setString(g_getStrById(73).."("..(self.time - g_server_time)..")")
		else
			self.Text_sure:setString(g_getStrById(73))
			self.Button_Sure:setBright(true)
			self.Button_Sure:setEnabled(true)
		end

	end
end

function UIActivityTipsResolve:updateItem(item)
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData ={count = item.data.count * self.num , star = item.data.star, skinid = item.data.skinid}})
    
	g_showItemTips(item,{configid = item.data.configid,star = item.data.star, netData = {skinid = item.data.skinid} })
	item:addChild(nitem)
end

function UIActivityTipsResolve:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ITEM_RESOLVE_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            self:close()
        end  
    end
end

return UIActivityTipsResolve	
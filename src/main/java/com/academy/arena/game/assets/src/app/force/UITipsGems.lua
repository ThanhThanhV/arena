local UITipsGems = class("UITipsGems",UIBase)

function UITipsGems:initUI()
    self.csbPath = "UI/Prefabs/UITipsGems.prefab"
	self:createNode()
end

function UITipsGems:onInit()
    self:initUI()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.ListView_show = g_seekWidgetByName(self.nodes.PanelLstInfo,"ListView_show")
    self.nodes.Panel_unloads_btn_2:hide()
    self.grid = self._args.grid
    self.pos = self._args.pos or false
    self.orb = self._args.orb
    self.index = self._args.index
    self:loadIcon(self.nodes.Image_show_pes,"TipsQuality","tipsquality_"..(g_tab("TAB_Item",self.grid.ItemID,"Quality") + 1))
    self.nodes.Text_runes_name:setString(self.grid.s_Name)
    local nitem = G_ItemAll:icon({configid = self.grid.ItemID,netData = {count = 0,configid = self.grid.ItemID}})
    self.nodes.Panel_item:addChild(nitem)
    self:drawUI()
end    

function UITipsGems:drawUI()
    self.height = 0
    local parent = ccui.Layout:create()
    local item1 = self.nodes.Panel_basic:clone()
    item1:setPosition(0,0)
    parent:addChild(item1)
    parent:setPosition(0,0)
    self:drawItem1(item1)
    local item2 = self.nodes.Text_account:clone()
    self.height = self.height + self.nodes.Text_account:getContentSize().height / 2
    item2:setPosition(0,-self.height)
    self:drawItem2(item2)
    parent:addChild(item2)
    self.height = self.height + self.nodes.Text_account:getContentSize().height / 2 
    self.height = self.height + self.nodes.Panel_button_lst:getContentSize().height
    local item3 = self.nodes.Panel_button_lst:clone()
    item3:setPosition(0,-self.height)
    self:drawItem3(item3)
    parent:addChild(item3)
    self.ListView_show:addChild(parent)
    self.nodes.Image_Sure_Gg:setContentSize(self.nodes.Image_Sure_Gg:getContentSize().width,self.height + self.nodes.Image_show_pes:getContentSize().height - self.nodes.Panel_button_lst:getContentSize().height)
end

function UITipsGems:drawItem1(item1)
    local ListView_basic = g_seekWidgetByName(item1,"ListView_basic")
    local Image_1 = g_seekWidgetByName(item1,"Image_1")
    local count = math.ceil((#self.grid.u_Attributes / 2))
    g_createListViewItem(ListView_basic,ListView_basic,2,self.grid.u_Attributes,self.nodes.Panel_basic_att,handler(self,self.updateItem),#self.grid.u_Attributes)
    ListView_basic:setContentSize(ListView_basic:getContentSize().width,count * self.nodes.Panel_basic_att:getContentSize().height)
    ListView_basic:setPositionY(Image_1:getContentSize().height + 20 - (count * self.nodes.Panel_basic_att:getContentSize().height / 2))
    self.height = self.height + Image_1:getContentSize().height + 20 + (count * self.nodes.Panel_basic_att:getContentSize().height)
end

function UITipsGems:drawItem2(item2)
    item2:setString(g_tab("TAB_Item",self.grid.ItemID,"s_Describe"))
end

function UITipsGems:drawItem3(item3)
    local Panel_two_button = g_seekWidgetByName(item3,"Panel_two_button")
    local Panel_unloads_btn_1 = g_seekWidgetByName(item3,"Panel_unloads_btn_1")
    local Panel_unloads_btn_2 = g_seekWidgetByName(item3,"Panel_unloads_btn_2"):hide()
    Panel_two_button:setPosition(0,item3:getContentSize().height)
    Panel_unloads_btn_1:setPosition(0,item3:getContentSize().height)
    Panel_unloads_btn_2:setPosition(0,item3:getContentSize().height)
    Panel_unloads_btn_1:setAnchorPoint(0,1)
    if self.orb then
        Panel_two_button:hide()
        Panel_unloads_btn_1:show()
        self.height = self.height + Panel_unloads_btn_1:getContentSize().height
        self.Button_change = g_seekWidgetByName(Panel_unloads_btn_1,"Button_change",handler(self,self.change))
        self.Button_unloads = g_seekWidgetByName(Panel_unloads_btn_1,"Button_unloads",handler(self,self.unloads))
        self.Button_recast = g_seekWidgetByName(Panel_unloads_btn_1,"Button_recast",handler(self,self.recast))
    else
        if g_manager:find("UIBag") and not self.pos then
            self.Button_compose = g_seekWidgetByName(Panel_two_button,"Button_compose",handler(self,self.compose))
            self.Button_use = g_seekWidgetByName(Panel_two_button,"Button_recast",handler(self,self.use))
            self.height = self.height + Panel_two_button:getContentSize().height
            Panel_two_button:show()
            Panel_unloads_btn_1:hide()  
        else
            Panel_two_button:hide()
            Panel_unloads_btn_1:hide()        
        end
    end
end

function UITipsGems:updateItem(item)
    local v = item.data
    local Image_att_type = g_seekWidgetByName(item,"Image_att_type")
    local Text_basic_name = g_seekWidgetByName(item,"Text_basic_name")
    local Text_basic_num = g_seekWidgetByName(item,"Text_basic_num")
    local att = g_tab("TAB_Attribute",v[1])
    if att.Percent == 1 then
        Text_basic_num:setString(v[2])
    else
        Text_basic_num:setString(v[2]/100 .."%")    
    end
    Text_basic_name:setString(att.s_Describe)
    g_setLabelScale(Text_basic_name)
    self:loadIcon(Image_att_type,"UIAttribute","attribute_"..att.Icon)
end

function UITipsGems:compose()
    -- g_openUIBySouceType(1004)
    g_openDlgWithName('UIForceSynthetic')
    self:close()
end

function UITipsGems:use()
    g_openUIBySouceType(g_tab("TAB_Item",self.grid.ItemID,"UseID"))
end

function UITipsGems:change()
    g_openDlgWithName("UIForceMosaic",nil,{orb = self.orb,pos = self.index,data = self._args.data})
    self:close()
end

function UITipsGems:unloads()
    local reader = orbment_pb.MSG_ORBMENT_GEMDOWN_REQ()
    reader.configid = self._args.data.id
    reader.index = self._args.index
    NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_GEMDOWN_REQ,reader)
end

function UITipsGems:recast()
    g_openDlgWithName("UIForceSynthetic")
    self:close()
end

function UITipsGems:onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_ORBMENT_GEMDOWN_RESP then
        self:close()
    end
end

return UITipsGems
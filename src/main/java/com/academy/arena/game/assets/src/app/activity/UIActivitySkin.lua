local UIActivitySkin = class('UIActivitySkin', ActBase)

function UIActivitySkin:uiInit()
    self.csbPath = 'res/ccs/UIActivitySkin.csb'
	self:createNode()
    self.Panel_skin_get = {}
    self.Image_skin = {}
    self.Image_line = {}
    for i=1,4 do
        local Panel_skin = g_seekWidgetByName(self._root,"Panel_skin_get_"..i,handler(self,self.getAward))
        Panel_skin.Text_skin_have = g_seekWidgetByName(Panel_skin,"Text_skin_have")
        Panel_skin.Text_skin_name = g_seekWidgetByName(Panel_skin,"Text_skin_name")
        Panel_skin.Panel_effect_get =  g_seekWidgetByName(Panel_skin,"Panel_effect_get")
        table.insert(self.Panel_skin_get,Panel_skin  )
        local Image_skin = g_seekWidgetByName(self._root,"Image_skin_"..i)
        table.insert(self.Image_skin,Image_skin  )
        local Image_line = g_seekWidgetByName(self._root,"Image_line_"..i)
        table.insert(self.Image_line,Image_line  )
    end
    self.Text_des2 = g_seekWidgetByName(self._root,"Text_des2")
    self.Text_des1 = g_seekWidgetByName(self._root,"Text_des1")
    self.LoadingBar_shards = g_seekWidgetByName(self._root,"LoadingBar_shards")
    self.Text_shards_num = g_seekWidgetByName(self._root,"Text_shards_num")
    self.Image_title = g_seekWidgetByName(self._root,"Image_title")
    self.Image_skin_mask = g_seekWidgetByName(self._root,"Image_skin_mask")
    self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.showRule))
    self.Button_convert = g_seekWidgetByName(self._root,"Button_convert",handler(self,self.getSkin))
    self.Button_look = g_seekWidgetByName(self._root,"Button_look",handler(self,self.look))
    self.Button_video = g_seekWidgetByName(self._root,"Button_video",handler(self,self.replay))
end
function UIActivitySkin:drawUI()
    -- dump(self.data)
    -- printLog(self.reader)
    dump(self.data)
    local award = {}
    for i,v in ipairs(self.data.rule) do
        local item = self.Panel_skin_get[i]
        if item then
            item.Text_skin_have:setString(v.describe)
            item.Text_skin_name:setString(g_tab("TAB_Item",v.condition[2],"s_Name"))
            item.data = v
            if v.rewardstatus ~= 0 then
                table.insert( award,i )
                item:hide()
                self.Image_skin[i]:show()
                g_loadTextureByCode(self.Image_skin[i],"res/icon/ActivitySkin/activityskin_"..v.condition[2].."_"..i..".png",self)
            else
                self.Image_skin[i]:hide()
            end
            if v.progress >= v.condition[1] and v.rewardstatus == 0 then
                item.Text_skin_have:hide()
                item.Text_skin_name:hide()
                local effect  = GameEffect.createEffect(self,4,133,nil,nil,false,false)
                effect:addTo(item.Panel_effect_get)
                effect:setPosition(item.Panel_effect_get:getContentSize().width/2,item.Panel_effect_get:getContentSize().height/2)
                effect:setAnimation(0,"suipianAct",true)
            end
        end
    end
    if #award >1 then
        if table.indexof(award,1) and table.indexof(award,2) then
            self.Image_line[1]:hide()
        end
        if table.indexof(award,1) and table.indexof(award,3) then
            self.Image_line[4]:hide()
        end
        if table.indexof(award,3) and table.indexof(award,4) then
            self.Image_line[3]:hide()
        end
        if table.indexof(award,4) and table.indexof(award,2) then
            self.Image_line[2]:hide()
        end
    end
    self.Button_convert.data = self.data.rule[5]
    
    local skinData = self.data.rule[4]
    self.LoadingBar_shards:setPercent(skinData.progress/skinData.condition[1]*100)
    -- self.Text_shards_num:setString(string.format( g_getStrById(2198),g_tab("TAB_Item",skinData.condition[2],"s_Name"),skinData.progress,skinData.condition[1] ))
    -- self.LoadingBar_shards:setPercent(ItemCache.getItemCount(skinData.condition[2])/skinData.condition[1]*100)
    self.itemData = g_tab("TAB_Item",skinData.condition[2])
    -- self.Text_des1:setString(string.format(g_getStrById(2195),itemData.s_Name,self.data.describe))
    if self.des then
        self.des:removeFromParent()
        self.des = nil
    end
    self.des = g_createRichLabelByCopy(self.Text_des1,self.data.rule[5].describe)
    dump(self.itemData)
    self.Text_des2:setString(string.format(g_getStrById(2196),skinData.condition[1],self.itemData.s_Name,g_tab("TAB_Item", self.data.rule[5].award[1].configid,"s_Name")))    

    g_loadTextureByCode(self.Image_title,"res/icon/ActivitySkin/activityskin_name_"..skinData.condition[2]..".png",self)
    g_loadTextureByCode(self.Image_skin_mask,"res/icon/ActivitySkin/activityskin_mask_"..skinData.condition[2]..".png",self)
    if skinData.progress >= skinData.condition[1] then
        self.Text_shards_num:setString(g_getStrById(2207))
    else
        self.Text_shards_num:setString(string.format( g_getStrById(2198),g_tab("TAB_Item",skinData.condition[2],"s_Name"),ItemCache.getItemCount(skinData.condition[2]),skinData.condition[1] ))
    end
    if  self.Button_convert.data.rewardstatus ~= 0 then
        g_gray(self.Button_convert)
        self.nodes.Text_convert:setString(g_getStrById(2208))
    else
    end

    g_loadTextureByCode(self.nodes.Image_show,"res/images/UIActivitySkin/activityskin_bg_"..skinData.condition[2] ..".png",self)

end

function UIActivitySkin:getAward(sender)
    if sender.data.progress < sender.data.condition[1] then
        g_showItemNotEnough(sender.data.condition[2])
        return 
    end
    local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
    reader.gmid = self.reader.gmid
    reader.index = sender.data.index
    reader.count = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivitySkin:look()
    local skinid = g_tab("TAB_Item", self.data.rule[5].award[1].configid,"u_SkinID")[1]
    g_openDlgWithName('UIMyHeroSkinMax', DlgManager._border, {Max = true, skinid =skinid,heroid = g_tab("TAB_Skin", skinid, 'HeroId') })
end

function UIActivitySkin:replay()
    g_playLocalReport(self.data.rule[4].condition[2])
end


function UIActivitySkin:getSkin(sender)
    dump(self.data.rule[5])
    if ItemCache.getItemCount(self.data.rule[5].cost[1].configid) <self.data.rule[5].cost[1].count then
        -- g_showTipsById(2201)
        g_openTips(string.format(g_getStrById(2201),self.itemData.s_Name))
        return 
    end
    local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
    reader.gmid = self.reader.gmid
    reader.index = sender.data.index
    reader.count = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivitySkin:showRule( )
    g_openDlgWithName("UIRule",nil,{nil,self.reader.des})
end
function UIActivitySkin:update( )
    local str,senconds = g_getTimeLoadString(self.data.endtime)
	self.nodes.Text_times:setString(str)
end
return UIActivitySkin
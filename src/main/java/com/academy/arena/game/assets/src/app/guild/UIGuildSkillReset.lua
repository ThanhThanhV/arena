local UIGuildSkillReset = class("UIGuildSkillReset",UIBase)

function UIGuildSkillReset:onInit()
    self.csbPath = "res/ccs/UIGuildSkillReset.csb"
	self:createNode()
    self.Button_close = g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))  
    self.type = self._args[1]
    g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_37.png",self)
    self.count = GuildCache.myGuildData.skill[self.type][1].resetcount
    self.skilltype = self._args[2].skilltype
    self.pve = self._args[3]
    dump(self._args)
    self.Text_card_des = g_seekWidgetByName(self._root,"Text_card_des")
    self.locktime = g_now_time() + 3
   
    self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.Button_confirm = g_seekWidgetByName(self._root,"Button_confirm",handler(self,self.confirm))
    local itemNum = 0
    local gold = 0
    local lv = 0
    local lvNum = 0
    -- for a=1,4 do
        dump(GuildCache.myGuildData.skill[self.type])
        for i,v in ipairs(GuildCache.myGuildData.skill[self.type]) do
            -- dump(v.lv)
            if v.lv ~= 0 then
                lvNum = lvNum + v.lv
            end
            lv = lv + v.lv
            for k,p in ipairs(g_tabSrc("TAB_GuildSkill")) do
                if v.profession == p.Profession and p.Sequence == v.pos then
                    if v.lv+1 > p.Lv then
                        gold = gold + p.u_NeedItem[2][2]*p.u_NeedItem[2][3]/100
                        itemNum = itemNum + p.u_NeedItem[1][2]*p.u_NeedItem[1][3]/100    
                    end
                end
            end
        end
    
    
    self.data = {}
    for i=1,2 do
        self.data[i] = {}
        self.data[i].configid = g_tabSrc("TAB_GuildSkill")[1].u_NeedItem[i][1]
        if i == 1 then
            self.data[i].count = itemNum
        else
            self.data[i].count = gold    
        end
    end
    local num = 0
    dump(lvNum)
    if not self.count or  self.count == 0 then
        if self.skilltype == 0  then
            num = g_tab("TAB_GlobleValue",10013,"Value")
        else
            num = g_tab("TAB_GlobleValue",10013,"Value")    
        end
    else
        if self.skilltype == 0  then
            num = math.max( g_tab("TAB_GlobleValue",10014,"Value") , lvNum*15 )
        else
            num = math.max( g_tab("TAB_GlobleValue",10014,"Value") , lvNum*15 )  
        end   
    end
    local str = {502,503,504,505}
    local dddd = g_getStrById(515)
    dump(g_getStrById(str[self.type]))
    self.num = num
    local Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_card_des,string.format(dddd,8002,num,g_getStrById(str[self.type]),"%","%"))
	local width = math.min(self.Text_card_des:getContentSize().width,calWidth + 20)
    Text_chat_info_content:setContentSize(width,0)
	Text_chat_info_content:ignoreContentAdaptWithSize(false)
    Text_chat_info_content:formatText()
    g_createListViewItem(self,self.ListView_goods,4,self.data,self.Panel_goods,handler(self,self.updataItem),#self.data)
end

function UIGuildSkillReset:update()
    if self.locktime and self.locktime > g_now_time() then
        self.nodes.Text_confirm:setString(math.floor(self.locktime - g_now_time())..'s')
        g_gray(self.nodes.Button_confirm)
    else
        self.nodes.Text_confirm:setString(g_getStrById(514))
        g_disGray(self.nodes.Button_confirm)
    end
end

function UIGuildSkillReset:updataItem(item)
    local data = item.data
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    g_showItemTips(item,{configid = data.configid})
    item:addChild(nitem)
end

function UIGuildSkillReset:confirm()
    if ItemCache.getItemCount(8002)< self.num   then
        g_showItemNotEnough(8002)
        return 
    end
    local reader = player_pb.MSG_PLAYER_TRICKRESET_REQ()
    reader.skilltype = self.pve
    reader.profession = self.type
    print(self.pve,self.type)
    g_need_sync_heroinfo = true
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_TRICKRESET_REQ,reader)
end

function UIGuildSkillReset:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_PLAYER_TRICKRESET_RESP	then
        printLog(reader)
        if reader.returncode == 0 then
            -- g_award(reader.award)
            GuildCache.myGuildData.skill[self.type][1].resetcount = GuildCache.myGuildData.skill[self.type][1].resetcount+ 1
            g_openDlgWithName("UIReward",nil,self.data)
            self:close()
		end
	end	
end

return UIGuildSkillReset
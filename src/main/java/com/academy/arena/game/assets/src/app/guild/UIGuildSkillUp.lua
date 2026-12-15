local UIGuildSkillUp = class("UIGuildSkillUp",UIBase)

function UIGuildSkillUp:onInit()
    self.csbPath = "res/ccs/UIGuildSkillUp.csb"
	self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close)) 
    self.data = self._args
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_38.png",self)
    self.Image_skill_icon = g_seekWidgetByName(self._root,"Image_skill_icon")
    self.Text_skill_name = g_seekWidgetByName(self._root,"Text_skill_name")
    self.Text_skill_now_des = g_seekWidgetByName(self._root,"Text_skill_now_des")
    self.Text_skill_next_des = g_seekWidgetByName(self._root,"Text_skill_next_des")
    self.Image_book = g_seekWidgetByName(self._root,"Image_book")
    self.Text_book_num = g_seekWidgetByName(self._root,"Text_book_num")
    self.Text_devotion_num = g_seekWidgetByName(self._root,"Text_devotion_num")
    self.Image_devotion = g_seekWidgetByName(self._root,"Image_devotion")
    self.Button_lvup = g_seekWidgetByName(self._root,"Button_lvup",handler(self,self.levelUp))
    self.Text_des = g_seekWidgetByName(self._root,"Text_des")
    self.Text_des:setString(string.format(g_getStrById(518),1,1))
    self.Text_now_lv = g_seekWidgetByName(self._root,"Text_now_lv")
    self.Text_next_lv = g_seekWidgetByName(self._root,"Text_next_lv")
    self.typeData = {}
    for i,v in ipairs(g_tabSrc("TAB_GuildPvpSkill")) do
        if self.data.profession == v.Profession and self.data.pos == v.Sequence then
            table.insert( self.typeData,v )
        end
    end
    g_loadTextureByCode(self.Image_skill_icon,"res/icon/Skill/skill_"..self.typeData[2].Icon..".png",self)
    self.Text_skill_name:setString(g_tab("TAB_Skill",self.typeData[2].Skillid,"s_Name"))
    self.currData = self.typeData[self.data.lv + 1]

    self.nextData = self.typeData[self.data.lv + 2]
    -- if not self.nextData then
    -- else
        self.Text_now_lv:setString(self.currData.Lv)

        if  self.data.lv == 0 then 
            self.Text_skill_now_des:setString(g_getStrById(517))
        else
            self.Text_skill_now_des:setString(g_tab("TAB_Skill",self.currData.Skillid,"s_Describe"))
        end    
        if not self.nextData then
            self.Text_skill_next_des:setString(g_getStrById(517))
            self.Text_next_lv:setString(g_getStrById(517))
        else
            self.Text_skill_next_des:setString(g_tab("TAB_Skill",self.nextData.Skillid,"s_Describe"))
            self.Text_next_lv:setString(self.nextData.Lv)
        end    
    -- end

    g_loadTextureByCode(self.Image_devotion,"res/icon/Item/item_"..self.currData.u_NeedItem[1][1]..".png",self)
	self.Text_devotion_num:setString(g_getBigNumString(ItemCache.getItemCount(self.currData.u_NeedItem[1][1])).."/"..self.currData.u_NeedItem[1][2])

	g_loadTextureByCode(self.Image_book,"res/icon/Item/item_"..self.currData.u_NeedItem[2][1]..".png",self)
	self.Text_book_num:setString(g_getBigNumString(ItemCache.getItemCount(self.currData.u_NeedItem[2][1])).."/"..self.currData.u_NeedItem[2][2])
end
function UIGuildSkillUp:levelUp()
    local reader = player_pb.MSG_PLAYER_TRICK_REQ()
	reader.profession = self.data.profession
	reader.pos = 5
	reader.skilltype = 1
    g_need_sync_heroinfo = true
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_TRICK_REQ,reader)
end


function UIGuildSkillUp:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLAYER_TRICK_RESP then
		printLog(reader)
		if reader.returncode == 0 then
            g_openDlgWithName("UIGuildSkillLvUp",nil,self.nextData)
            self:close()
		end
	end	
end

return UIGuildSkillUp
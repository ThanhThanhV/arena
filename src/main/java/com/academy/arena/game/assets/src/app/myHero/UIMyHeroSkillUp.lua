local UIMyHeroSkillUp = class("UIMyHeroSkillUp",UIBase)

function UIMyHeroSkillUp:onInit()
    self.csbPath = "res/ccs/UIMyHeroSkillUp.csb"
    self:createNode()
    self.hero = self._args.hero
    g_loadTextureByCode(self.nodes.Image_5,"res/icon/UITitle/title_54.png",self)
    self.heroData = g_tab("TAB_Skill",self.hero)
    self.index = self._args.giftIndex
   
    self.giftSkillId = self.hero.learn_skill[self.index]
    for i,v in ipairs(g_tabSrc("TAB_LearnSkill")) do
        if v.SkillId == self.giftSkillId then
            self.giftData = v
            break
        end
    end
    self.skill = {}
    for i,v in ipairs(g_tabSrc("TAB_LearnSkill")) do
        if v.ItemId == self.giftData.ItemId then
            table.insert( self.skill, v)
        end
    end
    table.sort(self.skill,function ( a,b )
        return a.SkillId < b.SkillId
    end)
    if self.giftData.Lv == #self.skill then
        self.nextData = nil
    else
        self.nextData = self.skill[self.giftData.Lv + 1]
    end
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Panel_now_skill = g_seekWidgetByName(self._root,"Panel_now_skill")
    self.Image_skill_bg_now = g_seekWidgetByName(self.Panel_now_skill,"Image_skill_bg") 
    self.Text_describe_now = g_seekWidgetByName(self.Panel_now_skill,"Text_describe") 
    self.Image_skill_now = g_seekWidgetByName(self.Panel_now_skill,"Image_skill") 
    self.Text_skill_name_select_now = g_seekWidgetByName(self.Panel_now_skill,"Text_skill_name_select") 

    self.Panel_next_skill = g_seekWidgetByName(self._root,"Panel_next_skill")
    self.Image_skill_bg_next = g_seekWidgetByName(self.Panel_next_skill,"Image_skill_bg") 
    self.Text_describe_next = g_seekWidgetByName(self.Panel_next_skill,"Text_describe") 
    self.Image_skill_next = g_seekWidgetByName(self.Panel_next_skill,"Image_skill") 
    self.Text_skill_name_select_next = g_seekWidgetByName(self.Panel_next_skill,"Text_skill_name_select") 

    g_seekWidgetByName(self._root,"Text_cost")
    g_seekWidgetByName(self._root,"Text_cost_0")
    self.ListView_cost = g_seekWidgetByName(self._root,"ListView_cost")
    self.Panel_shards = g_seekWidgetByName(self._root,"Panel_shards")


    self.Button_Close = g_seekWidgetByName(self._root,"Button_Close",handler(self,self.skillForget))
    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.skillUp))

    self.Text_close = g_seekWidgetByName(self._root,"Text_close")
    self.Text_sure = g_seekWidgetByName(self._root,"Text_sure")
    self.Text_no_item = g_seekWidgetByName(self._root,"Text_no_item"):hide()
    self.Panel_full_skill = g_seekWidgetByName(self._root,"Panel_full_skill"):hide()
    g_seekWidgetByName(self._root,'Text_skill_full')
    self:drawUI()
end

function UIMyHeroSkillUp:drawUI()
    local skillData = g_tab("TAB_Skill",self.giftData.SkillId)
    self.Text_skill_name_select_now:setString(skillData.s_Name)
    self.Text_describe_now:setString(skillData.s_Describe)
    g_loadTextureByCode(self.Image_skill_now,"res/icon/Skill/skill_"..skillData.Icon..".png",self)

   
    if self.nextData then
        local skillData = g_tab("TAB_Skill",self.nextData.SkillId)
        self.Text_skill_name_select_next:setString(skillData.s_Name)
        self.Text_describe_next:setString(skillData.s_Describe)
        g_loadTextureByCode(self.Image_skill_next,"res/icon/Skill/skill_"..skillData.Icon..".png",self)
    else
        g_seekWidgetByName(self._root,"Panel_next_skill"):hide()   
        self.ListView_cost:hide()
        self.Text_no_item:show()
        self.Panel_full_skill:show()
        self.Button_Sure:setBright(false)
        self.Button_Sure:setEnabled(false)
        self.Button_Sure:hide()
        self.Button_Close:setPositionX(self.Button_Close:getPositionX() + 180)
        -- self.Text_sure:setString(g_getStrById(206))
        g_createRichLabelByCopy(self.Text_sure,string.format(g_getStrById(206)))
        return 
    end

    self.ListView_cost:removeAllChildren()
    for i,v in ipairs(self.nextData.u_NeedItem) do
        local item = self.Panel_shards:clone()
        local nitem = G_ItemAll:icon({configid = v[1],netData = v})
        local count = g_seekWidgetByName(item,"Text_item_num")
         count:setString(ItemCache.getItemCount(v[1]).."/"..v[2])
        local Panel_item = g_seekWidgetByName(item,"Panel_item")
        Panel_item:addChild(nitem)
        if ItemCache.getItemCount(v[1]) < v[2] then
            count:setColor(cc.c3b(255,0,0))
        end
        local name = g_seekWidgetByName(item,"Text_item_name"):setString(g_tab("TAB_Item",v[1],"s_Name"))
        g_setLabelScale(name)
        self.ListView_cost:pushBackCustomItem(item)
    end
end

function UIMyHeroSkillUp:skillForget()

    g_openDlgWithName("UISureAgain"):setData(string.format( g_getStrById(802),self.giftData.u_Cost[1][1],self.giftData.u_Cost[1][2],self.giftData.u_Forget[1][1],self.giftData.u_Forget[1][2],0 ),function ()
        if ItemCache.getItemCount(self.giftData.u_Cost[1][1]) < self.giftData.u_Cost[1][2] then
            g_showItemNotEnough(self.giftData.u_Cost[1][1])
        else
            local reader = hero_pb.MSG_HERO_LEARN_FORGET_REQ()
            reader.heroid = self._args.hero.id
            reader.index = self._args.giftIndex
            NetWorkManager.sendMsg(msg_pb.MSGID_HERO_LEARN_FORGET_REQ,reader)
        end
    end,nil,1)
end
function UIMyHeroSkillUp:skillUp()
    dump(self.nextData.u_NeedItem)
    for i,v in ipairs(self.nextData.u_NeedItem) do
        if ItemCache.getItemCount(v[1]) < v[2] then
                g_showItemNotEnough(v[1])
            return 
        end
    end
    dump(self._args.giftIndex)
    local reader = hero_pb.MSG_HERO_LEARN_UP_REQ  ()
    reader.heroid = self._args.hero.id
    reader.index = self._args.giftIndex
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_LEARN_UP_REQ  ,reader)
end


function UIMyHeroSkillUp:onMessage(msgId,reader )
    if msgId == msg_pb.MSGID_HERO_LEARN_FORGET_RESP then
        if reader.returncode == 0 then
            self:close()
            printLog(reader)
            local award = {}
            for i,v in ipairs(reader.award) do
                local data = {}
                data.configid = v.configid
                data.count = v.count
                table.insert( award,data )
            end
            g_openDlgWithName("UIReward",nil,award)
        end	
    elseif msgId == msg_pb.MSGID_HERO_LEARN_UP_RESP then
        if reader.returncode == 0 then
            local skillData = g_tab("TAB_Skill",self.nextData.SkillId)
            self:close()
            
            g_openDlgWithName("UISkillActivate",nil,{skillInfo = skillData})
        end	
   	
    end
end

return UIMyHeroSkillUp